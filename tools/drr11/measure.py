"""Project Iskaldra's raw paint through the registered production rig."""
import sys
from pathlib import Path
from typing import NamedTuple

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
TOOLS = ROOT / "tools"
sys.path[:0] = [str(TOOLS), str(TOOLS / "drr01"), str(TOOLS / "drr05")]
import art_identity_gate as gate
import footprint
from build_case import CASE, JOB, register

VIEWS = ("front", "rear")
DEFAULT_GEOMETRY = ROOT / "output/drr11/geometry.json"
PATH_DATA = ROOT / "tools/drr11/tail_path.json"
VIEW_SCALE = 1.78
EXEMPT = {"walk", "death"}


class Contact(NamedTuple):
    floor: int
    outside: int
    margin: float
    air: int
    worst: str


def approved_raw(kit_path):
    kit = gate.read_json(kit_path)
    if "raw_steps" in kit:
        return gate.raw_steps_image(kit, kit_path)
    return gate.rgba(gate.adoption_raw(kit_path, kit))


def inset_vertices(polygon):
    edges = np.roll(polygon, -1, axis=0) - polygon
    normals = np.column_stack((-edges[:, 1], edges[:, 0]))
    normals /= np.linalg.norm(normals, axis=1)[:, None]
    offsets = (polygon * normals).sum(1) + footprint.INSET
    return np.array([np.linalg.solve(normals[[i - 1, i]], offsets[[i - 1, i]])
                     for i in range(len(polygon))])


def owned_canvas(view, names):
    layout = gate.read_json(CASE / "layouts" / f"{view}.json")
    canvas = Image.new("L", (255, 255))
    for part in layout["parts"]:
        if part["name"] in names and part["z_index"] >= 0:
            alpha = gate.rgba(CASE / part["file"]).getchannel("A")
            x, y = part["offset"]
            canvas.paste(255, (x, y, x + alpha.width, y + alpha.height), alpha)
    return canvas


class Registration:
    def __init__(self, view):
        self.view = view
        kit_path = JOB / view / "kit.json"
        kit = gate.read_json(kit_path)
        self.raw = approved_raw(kit_path)
        base = self.raw
        fixed = False
        for i, step in enumerate(kit.get("raw_steps", [])):
            if step["parameters"].get("preserve_processing_frame"):
                fixed = True
                base = (gate.raw_steps_image({**kit, "raw_steps": kit["raw_steps"][:i]}, kit_path)
                        if i else gate.rgba(kit_path.parent / step["inputs"]["raw"]["path"]))
                break
        k_eff = gate.read_json(kit_path.with_name("processed.json"))["k_eff"]
        self.frame, sprite = gate.reduction_frame(base, k_eff)
        self.placement = np.array(gate.read_json(kit_path.with_name("processed.json"))["placement"])
        self.base_processed = Image.new("RGBA", (255, 255))
        self.base_processed.alpha_composite(sprite, tuple(self.placement))
        self.crop = self.base_processed.getbbox()
        approved = gate.rgba(CASE / "source" / f"{view}_registered.png")
        if view == "rear":
            height = self.crop[3] - approved.getbbox()[1]
            # The production rear uses a rounded width, and nearest sampling
            # uses that actual integer width rather than the landmark scale.
            reference, _ = register(view, self.base_processed, height)
            self.registered_size = np.array(reference.getbbox()[2:]) - reference.getbbox()[:2]
            self.registered_origin = np.array(reference.getbbox()[:2])
        else:
            reference = self.base_processed
            self.registered_size = np.array(sprite.size)
            self.registered_origin = self.placement
        repaint = self.register(gate.rgba(kit_path.with_name("processed.png")))
        registered = np.array(repaint)
        self.overrides = gate.read_json(CASE / "source/anatomy.json")[view].get("tail_registration_overrides")
        if self.overrides is not None:
            if not fixed or gate.pixel_digest(repaint) != self.overrides["input_pixel_sha256"]:
                raise ValueError(f"{view}: registered repaint differs from the recorded seam input")
            self.previous_repaint = np.asarray(repaint)
            for x, y, *rgba in self.overrides["pixels"]:
                registered[y, x] = rgba
        elif fixed:
            parts = gate.read_json(CASE / "layouts" / f"{view}.json")["parts"]
            protected = np.asarray(owned_canvas(view, {p["name"] for p in parts} - set(footprint.TAILS))) > 0
            registered[protected] = np.asarray(approved)[protected]
        if not np.array_equal(registered, approved):
            raise ValueError(f"{view}: fixed registration does not reproduce the editable rest")
        reduced_to_fit = np.array(self.frame["fit_size"]) / (
            np.array(self.frame["reduced_crop"][2:]) - self.frame["reduced_crop"][:2])
        box = np.array(self.frame["raw_box"])
        raw_to_reduced = np.array(self.frame["reduced_size"]) / (box[2:] - box[:2])
        processed_to_registered = self.registered_size / np.array(sprite.size)
        self.scale = raw_to_reduced * reduced_to_fit * processed_to_registered
        self.offset = self.registered_origin - self.scale * box[:2] - processed_to_registered * (
            np.array(self.frame["reduced_crop"][:2]) * reduced_to_fit + self.frame["fit_crop"][:2])

    def carry_seam_overrides(self, pixels):
        """Keep prior seam decisions when a later repaint leaves the texel alone."""
        if self.overrides is not None:
            for x, y, *rgba in self.overrides["pixels"]:
                if np.array_equal(pixels[y, x], self.previous_repaint[y, x]):
                    pixels[y, x] = rgba

    def register(self, processed):
        if self.view == "front":
            return processed
        canvas = Image.new(processed.mode, (255, 255))
        canvas.paste(processed.crop(self.crop).resize(tuple(self.registered_size), Image.Resampling.NEAREST),
                     tuple(self.registered_origin))
        return canvas

    def raw_points(self, registered):
        return (registered - self.offset) / self.scale

    def registered_mask(self, mask):
        """Use the same BOX bins, crops and nearest registration as the paint."""
        alpha = np.asarray(mask, dtype=float) / 255
        rgb = np.zeros((*alpha.shape, 3))
        silhouette = gate.reduce_in_frame(rgb, alpha, self.frame)
        processed = Image.new("L", (255, 255))
        processed.paste(silhouette.getchannel("A"), tuple(self.placement))
        return self.register(processed)


class Board:
    def __init__(self, geometry, view, project=ROOT, *, registration=None):
        self.geometry = geometry
        self.view = view
        self.scale = geometry["scale"]
        if abs(geometry["art_scale"] - VIEW_SCALE) > 1e-6:
            raise ValueError("geometry must be captured at the approved 1.78 art scale")
        self.polygon = np.array(geometry["diamond"])
        self.origin = np.array(geometry["center"]) - np.array(geometry["anchor"][view]) * self.scale
        self.layout, self.parts = footprint.load_parts(project, "iskaldra", view)
        self.clips = geometry["poses"][view]
        self.rest = self.clips["rest"][0]
        self.raw_scale = (registration if registration is not None else Registration(view)).scale
        self.root_radius_raw = gate.read_json(PATH_DATA)[view]["root_radius_raw"]
        if (type(self.root_radius_raw) not in (int, float) or not np.isfinite(self.root_radius_raw)
                or self.root_radius_raw <= 0):
            raise ValueError(f"{view}: root_radius_raw needs a positive finite radius")

    def raw_to_screen(self, registration):
        tail_bone = self.parts["tail"][0]
        basis, origin = footprint.matrix(self.rest[tail_bone])
        bind = self.layout["joints"][tail_bone]["position"]
        linear = registration.scale[:, None] * basis * self.scale
        offset = ((registration.offset - bind) @ basis + origin) * self.scale + self.origin
        return linear, offset

    def _root_mask(self, pixels, tail, pose, screen_origin):
        bone, part_offset, _ = tail
        basis, origin = footprint.matrix(pose[bone])
        socket = np.asarray(self.layout["joints"][bone]["position"])
        local = footprint.apply((pixels - screen_origin) / self.scale - origin, np.linalg.inv(basis))
        # Match the texel sampled by footprint.raster, then measure its centre
        # from the socket in raw units on the same bone in every pose.
        texel = np.floor(local + socket - part_offset) + part_offset + 0.5
        raw_delta = (texel - socket) / self.raw_scale
        return np.sum(raw_delta ** 2, axis=1) <= self.root_radius_raw ** 2

    def root_at_rest(self):
        tail = self.parts["tail"]
        pixels = footprint.raster(tail, self.rest, self.layout, self.origin, self.scale)
        return int(self._root_mask(pixels, tail, self.rest, self.origin).sum())

    def contact(self, pose, meta, clip, parts=None):
        if parts is None:
            parts = self.parts
        shift = np.zeros(2)
        if clip == "walk":
            shift = np.array(self.geometry["step"]) * meta["phase"] * (1 if self.view == "front" else -1)
        planted = set(footprint.floor_parts(parts, self.layout, pose, self.rest, meta, self.scale, clip))
        floor, air, outside = {}, {}, {}
        margin = np.inf
        screen_origin = self.origin + shift
        for name in footprint.TAILS:
            pixels = footprint.raster(parts[name], pose, self.layout, screen_origin, self.scale)
            if name in planted:
                if name == "tail":
                    airborne_root = self._root_mask(pixels, parts[name], pose, screen_origin)
                    air[name] = pixels[airborne_root]
                    pixels = pixels[~airborne_root]
                distance = footprint.signed_distances(pixels, self.polygon + shift).min(1) - footprint.INSET
                floor[name] = pixels
                outside[name] = pixels[distance < 0]
                margin = min(margin, float(distance.min(initial=np.inf)))
            else:
                air[name] = pixels
        return Contact(union_count(floor), union_count(outside), margin, union_count(air),
                       max(outside, key=lambda name: len(outside[name]), default="-"))

    def paw_pixels(self, pose, meta, clip):
        planted = set(footprint.floor_parts(self.parts, self.layout, pose, self.rest, meta, self.scale, clip,
                                           with_tail=False))
        outside = {}
        for name in footprint.PAWS:
            if name in planted:
                pixels = footprint.raster(self.parts[name], pose, self.layout, self.origin, self.scale)
                outside[name] = pixels[footprint.signed_distances(pixels, self.polygon).min(1) < footprint.INSET]
        return union_count(outside)

    def report_clips(self, parts=None, prefix="FOOTPRINT"):
        passed = True
        paws = 0
        for clip, frames in self.clips.items():
            samples = [self.contact(pose, meta, clip, parts) for pose, meta in
                       zip(frames, self.geometry["contacts"][self.view][clip])]
            index = max(range(len(samples)), key=lambda i: samples[i].outside)
            peak, part = samples[index].outside, samples[index].worst
            verdict = "EXEMPT" if clip in EXEMPT else "FAIL" if peak else "PASS"
            passed &= verdict != "FAIL"
            print(f"DRR11 {prefix} {self.view} {clip} frames={len(samples)} "
                  f"tail_floor_px={sum(row.floor for row in samples)} outside_px={sum(row.outside for row in samples)} "
                  f"max_outside_px={peak} worst={part if peak else '-'}@{index} {verdict} "
                  f"air_px={sum(row.air for row in samples)}")
            if clip not in EXEMPT:
                paws += sum(self.paw_pixels(pose, meta, clip) for pose, meta in
                            zip(frames, self.geometry["contacts"][self.view][clip]))
        print(f"DRR11 PAWS {self.view} outside_px={paws}")
        return passed and paws == 0


def union_count(parts):
    masks = [pixels for pixels in parts.values() if len(pixels)]
    if len(masks) <= 1:
        return len(masks[0]) if masks else 0
    return len(np.unique(np.concatenate(masks), axis=0))
