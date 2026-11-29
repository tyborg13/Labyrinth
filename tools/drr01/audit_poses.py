#!/usr/bin/env python3
"""Measure posed rig geometry and retain software socket witnesses for every sampled frame."""
import argparse
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

from process_sources import CASE, ROOT

CANVAS = 512
PADDING = 128
# Bind-space joins checked on the owners of the paint, including the reusable caps.
JOINS = {
    "head": ("torso", "neck_socket"),
    "wing_near": ("torso", "wing_socket_near"),
    "wing_far": ("torso", "wing_socket_far"),
    "arm_near": ("torso", "arm_socket_near"),
    "arm_far": ("torso", "arm_socket_far"),
    "talon_near": ("arm_near",),
    "talon_far": ("arm_far",),
    "leg_near": ("torso", "hip_fill_near"),
    "leg_far": ("torso", "hip_fill_far"),
    "foot_near": ("leg_near",),
    "foot_far": ("leg_far",),
    "tail": ("torso", "tail_socket"),
}
# Max inherited rigid-channel amplitudes, including the authored roar tremble.
RIGID_BUDGETS_RAD = {
    "root": 0.0, "pelvis": 0.0, "torso": 0.0, "tail": 0.0,
    "head": 0.35, "wing_near": 0.24, "wing_far": 0.23,
    "arm_near": 0.68, "arm_far": 0.68, "talon_near": 0.16, "talon_far": 0.16,
}
# Right-angle rotation is the outer proof limit for projected chains. Painted
# triangles must independently retain orientation and the chain its bind bend.
CHAIN_BUDGET_RAD = math.pi / 2
EPSILON = 1e-4
JOINT_SEAM_TOLERANCE = 1


def matrix(raw):
    values = np.array(raw)
    return values[:4].reshape(2, 2), values[4:]


def cross(a, b):
    return a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0]


class Paint:
    def __init__(self, part, mesh, project=CASE):
        self.name = part["name"]
        self.bone = part["bone"]
        self.layer = part["z_index"]
        self.offset = np.array(part["offset"])
        rgba = np.asarray(Image.open(project / part["file"]).convert("RGBA"))
        y, x = np.nonzero(rgba[..., 3])
        self.rgba = rgba[y, x]
        px = np.column_stack((x, y))
        self.points = px + self.offset + 0.5
        self.mesh = mesh
        if not mesh:
            return
        self.vertices = np.array(mesh["vertices"], dtype=float)
        self.weights = {name: np.array(w)[:, None] for name, w in mesh["weights"].items()}
        triangles = np.asarray(mesh["triangles"])
        tri = np.full(len(px), -1)
        self.bary = np.zeros((len(px), 3))
        uv = np.array(mesh["uvs"], dtype=float)
        # A one-pixel cell can straddle two faces. Test every face overlapping
        # source paint for winding and use its texel centre for the join audit.
        painted = []
        for index, (a, b, c) in enumerate(uv[triangles]):
            lo = np.minimum(np.minimum(a, b), c)
            hi = np.maximum(np.maximum(a, b), c)
            x0, y0 = lo.astype(int)
            x1, y1 = hi.astype(int)
            if not rgba[y0:y1, x0:x1, 3].any():
                continue
            painted.append(index)
            local = np.flatnonzero(np.all((px >= lo) & (px < hi), axis=1))
            q = px[local] + 0.5 - a
            area = cross(b-a, c-a)
            v, w = cross(q, c-a) / area, cross(b-a, q) / area
            keep = (v >= -EPSILON) & (w >= -EPSILON) & (v+w <= 1+EPSILON)
            tri[local[keep]] = index
            self.bary[local[keep]] = np.column_stack((1-v[keep]-w[keep], v[keep], w[keep]))
        if (tri < 0).any():
            raise ValueError(f"{self.name}: visible texels outside mesh")
        self.paint_triangles = triangles[painted]
        self.pixel_triangles = triangles[tri]
        a, b, c = self.vertices[self.paint_triangles].transpose((1, 0, 2))
        self.winding = np.sign(cross(b-a, c-a))

    def project(self, transforms, bind):
        if not self.mesh:
            basis, origin = transforms[self.bone]
            return np.einsum("ij,jk->ik", self.points - bind[self.bone], basis) + origin, False
        posed = np.zeros_like(self.vertices)
        for joint, weights in self.weights.items():
            basis, origin = transforms[joint]
            posed += (np.einsum("ij,jk->ik", self.vertices - bind[joint], basis) + origin) * weights
        a, b, c = posed[self.paint_triangles].transpose((1, 0, 2))
        inverted = bool(np.any(cross(b-a, c-a) * self.winding <= EPSILON))
        pixels = np.sum(posed[self.pixel_triangles] * self.bary[..., None], axis=1)
        return pixels, inverted


def near(left, right):
    # A texel-centre audit admits one pixel of raster quantization at a seam.
    if not len(left) or not len(right):
        return False
    base = np.zeros((CANVAS, CANVAS), dtype=bool)
    x, y = left.T
    base[y, x] = True
    rx, ry = right.T
    n = JOINT_SEAM_TOLERANCE
    return any(base[ry + dy, rx + dx].any() for dx in range(-n, n+1) for dy in range(-n, n+1))


def witness(path, coords, paint, names):
    rgba = np.zeros((CANVAS, CANVAS, 4), dtype=np.uint8)
    for part in paint:
        x, y = coords[part.name].T
        rgba[y, x] = part.rgba
    marked = np.concatenate([coords[name] for name in names if name in coords])
    x0, y0 = (marked.min(axis=0) - 8).clip(0, CANVAS)
    x1, y1 = (marked.max(axis=0) + 9).clip(0, CANVAS)
    image = Image.fromarray(rgba).crop((x0, y0, x1, y1))
    image.resize((image.width * 3, image.height * 3), Image.Resampling.NEAREST).save(path)


def leg_bend(positions, side):
    hip, knee, foot = (positions[f"{name}_{side}"] for name in ("hip", "knee", "foot"))
    return cross(knee-hip, foot-knee)


def audit_clip(layout, paint, frames, out, view, clip):
    joints = layout["joints"]
    bind = {name: np.array(joint["position"]) for name, joint in joints.items()}
    maxima = dict.fromkeys(bind, 0.0)
    tear_frames = []
    extent = [math.inf, math.inf, -math.inf, -math.inf]
    for frame, sample in enumerate(frames):
        transform = {name: matrix(raw) for name, raw in sample.items()}
        local = {}
        for name, joint in joints.items():
            basis, _ = transform[name]
            if joint["parent"]:
                basis = basis @ np.linalg.inv(transform[joint["parent"]][0])
            local[name] = basis
            maxima[name] = max(maxima[name], abs(math.atan2(basis[0, 1], basis[0, 0])))
        tears = set()
        coords = {}
        for part in paint:
            points, inverted = part.project(transform, bind)
            relative = points - bind["root"]
            lo, hi = relative.min(axis=0), relative.max(axis=0)
            extent = [min(extent[0], lo[0]), min(extent[1], lo[1]),
                      max(extent[2], hi[0]), max(extent[3], hi[1])]
            snapped = np.floor(points + PADDING).astype(int)
            if snapped.min() < 3 or snapped.max() > CANVAS - 4 or inverted:
                tears.add(part.name)
            coords[part.name] = snapped.clip(2, CANVAS - 3)
        for child, attachments in JOINS.items():
            if not any(near(coords[child], coords[parent]) for parent in attachments):
                tears.add(child)
        positions = {name: transform[name][1] for name in joints}
        for side in ("near", "far"):
            if leg_bend(positions, side) * leg_bend(bind, side) <= 0:
                tears.add("leg_" + side)
        if tears:
            if not tear_frames:
                witness(out / f"TODO_DESIGN_paint_{view}_{clip}.png", coords, paint, sorted(tears))
            tear_frames.append({"frame": frame, "parts": sorted(tears)})
    angles = {name: {"used_deg": math.degrees(used), "budget_deg": math.degrees(RIGID_BUDGETS_RAD.get(name, CHAIN_BUDGET_RAD))}
              for name, used in maxima.items()}
    angles_ok = all(values["used_deg"] <= values["budget_deg"] + math.degrees(EPSILON) for values in angles.values())
    ok = angles_ok and not tear_frames
    print(f"DRR01 {clip} {view} frames={len(frames)} budget={'PASS' if angles_ok else 'FAIL'} tears={len(tear_frames)}")
    return {"passed": ok, "frames": len(frames), "angles": angles, "tear_frames": tear_frames, "bounds_from_root": extent}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--production", action="store_true", help="audit live source instead of the drr-01 case")
    args = parser.parse_args()
    out = args.output
    samples = json.loads((out / "poses.json").read_text())
    report = {}
    project = ROOT / "assets/units/iskaldra_cutout" if args.production else CASE
    layouts = project if args.production else project / "layouts"
    rests = project if args.production else project / "assets"
    for view, clips in samples.items():
        layout = json.loads((layouts / f"{view}.json").read_text())
        meshes = {mesh["replaces_part"]: mesh for mesh in layout["joint_meshes"]}
        paint = [Paint(part, meshes.get(part["name"]), project) for part in sorted(layout["parts"], key=lambda p: p["z_index"])]
        report[view] = {clip: audit_clip(layout, paint, frames, out, view, clip) for clip, frames in clips.items()}
    heights = {}
    for view in report:
        _, top, _, bottom = Image.open(rests / view / "rest.png").getbbox()
        heights[view] = bottom - top
    above_floor = {}
    for view in report:
        layout = json.loads((layouts / f"{view}.json").read_text())
        floor_y = layout["joints"]["root"]["position"][1]
        top = Image.open(rests / view / "rest.png").getbbox()[1]
        above_floor[view] = floor_y - top
    ratio = heights["rear"] / heights["front"]
    floor_ratio = above_floor["rear"] / above_floor["front"]
    limits = np.array([entry["bounds_from_root"] for clips in report.values() for entry in clips.values()])
    margin_x = math.ceil(abs(limits[:, (0, 2)]).max())
    top, bottom = math.floor(limits[:, 1].min()), math.ceil(limits[:, 3].max())
    print(f"DRR01 BOUNDS mirrored_from_floor={-margin_x},{top},{margin_x},{bottom}")
    print(f"DRR01 FLOOR rear_vs_front={floor_ratio:.6f} {'PASS' if abs(floor_ratio-1) <= 0.03 else 'FAIL'}")
    # The director accepted the front at 1.78 from the native comparison.
    # No numeric hero-relative measurement was supplied.
    size_ok = abs(ratio - 1) <= 0.03
    print(f"DRR01 SIZE front_height_ratio=DIRECTOR_CONFIRMED rear_vs_front={ratio:.6f} "
          f"{'PASS' if size_ok else 'FAIL'}")
    (out / "pose_audit.json").write_text(json.dumps(report, indent=2) + "\n")
    failed = sum(not entry["passed"] for clips in report.values() for entry in clips.values())
    name = "PASS" if failed == 0 else "FAIL"
    print(f"DRR01 {name} clips={len(next(iter(report.values())))} failed_clip_views={failed}")
    return bool(failed)


if __name__ == "__main__":
    raise SystemExit(main())
