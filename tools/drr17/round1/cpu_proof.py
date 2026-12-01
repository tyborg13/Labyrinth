"""Rasterize the actual production pose samples and audit both neck joins."""
import argparse
import importlib.util
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw

from repaint import HERE, ROOT, UNIT
from adopt import read

sys.path.insert(0, str(ROOT / "tools/drr01"))
SPEC = importlib.util.spec_from_file_location("audit_poses", ROOT / "tools/drr01/audit_poses.py")
geometry = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(geometry)
CELL = (360, 300)
FLOOR = np.array([180, 208])
COLS = 4
JOIN_CROP_SCALE = 4
NECK_BUDGET = 0.32
HEAD_BUDGET = 0.12
CLIPS = ("rest", "idle", "walk", "turn", "dive", "gale", "guard", "pull", "hit", "death", "roar")
WITNESSES = HERE / "witnesses"


class Raster:
    def __init__(self, part, mesh, joints):
        self.name = part["name"]
        self.bone = part["bone"]
        self.pixels = np.asarray(Image.open(UNIT / part["file"]).convert("RGBA"))
        self.mesh = mesh
        self.offset = np.array(part["offset"])
        h, w = self.pixels.shape[:2]
        if mesh:
            self.verts = np.asarray(mesh["vertices"])
            self.tris = np.asarray(mesh["triangles"])
            self.uvs = np.asarray(mesh["uvs"])
            self.weights = {bone: np.asarray(weight)[:, None] for bone, weight in mesh["weights"].items()}
            self.posed = geometry.Paint(part, mesh, UNIT)
        else:
            self.uvs = np.array([[0, 0], [w, 0], [0, h], [w, h]])
            self.verts = self.uvs + self.offset
            self.tris = np.array([[0, 1, 2], [2, 1, 3]])
        self.bind = {name: np.asarray(row["position"]) for name, row in joints.items()}

    def posed_vertices(self, bones):
        def posed(bone):
            basis, origin = bones[bone]
            return (self.verts - self.bind[bone]) @ basis + origin

        if self.mesh:
            return sum(posed(bone) * weights for bone, weights in self.weights.items())
        return posed(self.bone)

    def layer(self, bones, anchor, scale):
        shown = (self.posed_vertices(bones) - anchor) * scale + FLOOR
        a, b, c = shown[self.tris].transpose(1, 0, 2)
        lo = np.floor(np.minimum(np.minimum(a, b), c)).astype(int)
        hi = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int)
        size = hi - lo
        dx, dy = np.meshgrid(*(np.arange(n) for n in size.max(axis=0)))
        offsets = np.stack((dx.ravel(), dy.ravel()), axis=-1)
        row, col = np.nonzero(np.all(offsets[None, :, :] < size[:, None, :], axis=2))
        pixels = lo[row] + offsets[col]
        u, v = b[row] - a[row], c[row] - a[row]
        sample = pixels + 0.5 - a[row]
        den = geometry.cross(u, v)
        keep = np.abs(den) > 1e-8
        den = np.where(keep, den, 1)
        p = geometry.cross(sample, v) / den
        q = geometry.cross(u, sample) / den
        keep &= (p >= -1e-8) & (q >= -1e-8) & (p + q <= 1 + 1e-8)
        row, pixels, p, q = row[keep], pixels[keep], p[keep, None], q[keep, None]
        ta, tb, tc = self.uvs[self.tris[row]].transpose(1, 0, 2)
        uv = np.floor(ta + (tb - ta) * p + (tc - ta) * q + 1e-8).astype(int)
        u, v = np.clip(uv, 0, np.array(self.pixels.shape[:2][::-1]) - 1).T
        colors = self.pixels[v, u]
        visible = colors[:, 3] > 0
        return pixels[visible], colors[visible]


def compose(paints, bones, anchor, scale):
    image = Image.new("RGBA", CELL)
    layers = {}
    for paint in paints:
        pixels, colors = paint.layer(bones, anchor, scale)
        if not len(pixels):
            layers[paint.name] = pixels
            continue
        low, high = pixels.min(axis=0), pixels.max(axis=0) + 1
        if np.any(low < 0) or np.any(high > CELL):
            raise ValueError(f"Proof camera clipped {paint.name}")
        crop = np.zeros((*((high - low)[::-1]), 4), dtype=np.uint8)
        x, y = (pixels - low).T
        crop[y, x] = colors
        image.alpha_composite(Image.fromarray(crop), tuple(low))
        layers[paint.name] = pixels[colors[:, 3] >= 128]
    return image, layers


def touches(first, second):
    if not len(first) or not len(second):
        return False
    occupied = np.zeros(CELL[::-1], dtype=bool)
    x, y = first.T
    occupied[y, x] = True
    x, y = second.T
    return any(occupied[y + dy, x + dx].any() for dy, dx in
               ((0, 0), (-1, 0), (1, 0), (0, -1), (0, 1)))


def joined(layers):
    head_join = np.concatenate([layers["neck"], layers["socket_head"]])
    root_join = np.concatenate([layers["neck"], layers["socket_neck"]])
    shoulder = np.concatenate([layers[name] for name in ("torso", "wing_near", "wing_far")])
    return touches(layers["head"], head_join) and touches(layers["neck"], layers["socket_neck"]) and touches(root_join, shoulder)


def validate_samples(receipt, config):
    poses = receipt["rear_poses"]
    if set(poses) != set(CLIPS) or receipt["observed"] != ["idle:front", "idle:rear", "idle:front"]:
        raise ValueError("Incomplete authored and live rear samples")
    for clip, timing in config["clips"].items():
        if len(poses[clip]) != timing["frames"] + 1:
            raise ValueError(f"Incomplete {clip} clock")
    if len(poses["rest"]) != 1 or not poses["turn"]:
        raise ValueError("Incomplete rest or turn samples")
    return poses


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("poses", type=Path)
    parser.add_argument("geometry", type=Path)
    parser.add_argument("death", type=Path)
    args = parser.parse_args()
    layout = read(UNIT / "rear.json")
    config = read(ROOT / "experiments/cutouts/vaeloryx/v04/cutout.json")
    frames = validate_samples(read(args.poses), config)
    death = read(args.death)
    if death["frames"] != len(death["rear_death_poses"]) or not death["rear_death_poses"]:
        raise ValueError("Incomplete live death freeze")
    frames["death"].extend(death["rear_death_poses"])
    scale = read(args.geometry)["fight"]["rear_l"]["placement"]["rect"][2] / 255
    anchor = np.asarray(layout["floor_anchor"])
    meshes = {mesh["replaces_part"]: mesh for mesh in layout["joint_meshes"]}
    paints = [Raster(part, meshes.get(part["name"]), layout["joints"]) for part in layout["parts"]]
    bind = {bone: np.asarray(row["position"]) for bone, row in layout["joints"].items()}
    sheet = Image.new("RGB", (CELL[0] * COLS, CELL[1] * ((len(CLIPS) + COLS - 1) // COLS)), "#24201c")
    pen = ImageDraw.Draw(sheet)
    audit = {}
    for number, clip in enumerate(CLIPS):
        worst = (-1.0, -1.0)
        witness = None
        failures = []
        for index, frame in enumerate(frames[clip]):
            bones = {name: geometry.matrix(row) for name, row in frame["bones"].items()}
            image, layers = compose(paints, bones, anchor, scale)
            neck_rotation = abs(frame["neck_rotation"])
            head_rotation = abs(frame["head_rotation"])
            folds = [paint.name for paint in paints if paint.mesh and paint.name in ("neck", "socket_head", "socket_neck")
                     and paint.posed.project(bones, bind)[1]]
            if (folds or not joined(layers) or neck_rotation > NECK_BUDGET + geometry.EPSILON
                    or head_rotation > HEAD_BUDGET + geometry.EPSILON):
                failures.append({"frame": index, "join": joined(layers), "folds": folds,
                                 "neck": neck_rotation, "head": head_rotation})
            # Measure total head orientation so neck-only motion selects its
            # most demanding frame too.
            rotation = abs(frame["neck_rotation"] + frame["head_rotation"])
            displacement = float(np.linalg.norm(bones["head"][1] - bind["head"]))
            rank = rotation, displacement
            if rank > worst:
                worst, witness = rank, (index, image, layers)
        index, image, layers = witness
        x, y = (number % COLS) * CELL[0], (number // COLS) * CELL[1]
        sheet.paste(image, (x, y), image)
        pen.text((x + 10, y + 10), f"{clip}  frame {index}/{len(frames[clip]) - 1}", fill="#eee3cd")
        crop_points = np.concatenate([layers[name] for name in ("neck", "head", "socket_neck", "socket_head")])
        left, top = crop_points.min(axis=0) - 6
        right, bottom = crop_points.max(axis=0) + 7
        crop = image.crop((left, top, right, bottom))
        crop.resize(tuple(x * JOIN_CROP_SCALE for x in crop.size), Image.Resampling.NEAREST).save(
            WITNESSES / f"neck_{clip}_4x.png")
        audit[clip] = dict(frames=len(frames[clip]), witness=index, head_rotation=worst[0], failures=failures)
        print(f"DRR17 R1 CPU {clip} frames={len(frames[clip])} joins={'FAIL' if failures else 'PASS'} "
              f"failed_frames={len(failures)} max_head_radians={worst[0]:.6f}", flush=True)
    sheet.save(WITNESSES / "rear_cpu_contact.png")
    args.poses.with_name("cpu-audit.json").write_text(json.dumps(audit, indent=2) + "\n")
    return int(any(row["failures"] for row in audit.values()))


if __name__ == "__main__":
    sys.exit(main())
