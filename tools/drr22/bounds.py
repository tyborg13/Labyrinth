#!/usr/bin/env python3
"""Reconstruct painted action bounds in neutral-front source coordinates."""
import argparse
import json
from pathlib import Path
import sys

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
UNIT = ROOT / "assets/units/vaeloryx_cutout"
sys.path.insert(0, str(ROOT / "tools/drr01"))
from audit_poses import Paint, matrix

REAR_RATIO = 1.65 / 1.82
# Include the area of the projected texels around the sampled centers.
TEXEL_EDGE = 0.5


def read(path):
    return json.loads(path.read_text())


def sweep(facing, clips):
    layout = read(UNIT / f"{facing}.json")
    joints = {name: np.array(row["position"]) for name, row in layout["joints"].items()}
    meshes = {mesh["replaces_part"]: mesh for mesh in layout["joint_meshes"]}
    parts = [Paint(part, meshes.get(part["name"]), UNIT) for part in layout["parts"]]
    anchor = np.array(layout["floor_anchor"])
    lo, hi = np.full(2, np.inf), np.full(2, -np.inf)
    for rows in clips.values():
        for row in rows:
            transforms = {name: matrix(value) for name, value in row.items()}
            for part in parts:
                points, _ = part.project(transforms, joints)
                if len(points):
                    lo = np.minimum(lo, points.min(axis=0) - anchor)
                    hi = np.maximum(hi, points.max(axis=0) - anchor)
    lo = np.floor(lo - TEXEL_EDGE)
    hi = np.ceil(hi + TEXEL_EDGE)
    return [*lo.tolist(), *(hi - lo).tolist()]


def reflected(rect):
    x, y, w, h = rect
    half_width = max(-x, x + w)
    return [-half_width, y, 2 * half_width, h]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("poses", type=Path)
    parser.add_argument("receipt", type=Path)
    args = parser.parse_args()
    samples = read(args.poses)
    expected = {"rest", *read(ROOT / "experiments/cutouts/vaeloryx/v04/cutout.json")["clips"]}
    if set(samples) != {"front", "rear"} or any(
            set(clips) != expected or not all(clips.values()) for clips in samples.values()):
        raise ValueError("Incomplete production action samples")
    rects = {facing: reflected(sweep(facing, clips)) for facing, clips in samples.items()}
    front, rear = rects["front"], np.array(rects["rear"]) * REAR_RATIO
    half = np.ceil(max(front[2], rear[2])) / 2
    top = np.floor(min(front[1], rear[1]))
    bottom = np.ceil(max(front[1] + front[3], rear[1] + rear[3]))
    rects["neutral_union"] = [-half, top, 2 * half, bottom - top]
    args.receipt.write_text(json.dumps(rects, indent=2) + "\n")
    print("DRR22 ACTION ENVELOPE " + json.dumps(rects))


if __name__ == "__main__":
    main()
