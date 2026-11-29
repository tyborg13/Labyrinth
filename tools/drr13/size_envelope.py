#!/usr/bin/env python3
"""Measure the scaled action bounds from the cutout frame sampler."""
import argparse
from pathlib import Path
import re

import numpy as np

from audit import CASE, ROOT, geometry, matrix, read


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("poses", type=Path)
    args = parser.parse_args()
    sampled = read(args.poses)["frames"]
    actor = (ROOT / "scripts/actor_presentation.gd").read_text()
    renderer = (ROOT / "scripts/tharokh_cutout/renderer.gd").read_text()
    scale = float(re.search(r"const REAR_BOARD_SCALE: float = ([\d.]+)", renderer)[1])
    bounds = re.search(r'"tharokh": Rect2\(([^)]*)\)', actor)[1]
    left, top, width, height = map(float, bounds.split(","))
    registered = re.search(r'"tharokh": \{"front": Vector2\(([^)]*)\), "rear": Vector2\(([^)]*)\)', actor)
    passed = True
    for view in ("front", "rear"):
        anchor = np.array([float(value) for value in registered[1 if view == "front" else 2].split(",")])
        layout = read(CASE / f"layouts/{view}_v04.json")
        bind = {name: np.array(row["position"]) for name, row in layout["joints"].items()}
        meshes = {row["replaces_part"]: row for row in layout["joint_meshes"]}
        paint = [geometry.Paint(part, meshes.get(part["name"]), CASE)
                 for part in layout["parts"]]
        count = 0
        extent_min, extent_max = np.full(2, np.inf), np.full(2, -np.inf)
        for clip, samples in sampled[view].items():
            # During a turn the outgoing front idle can reach full rear scale.
            factor = scale if view == "rear" or clip in ("rest", "idle") else 1.0
            for sample in samples:
                count += 1
                transforms = {name: matrix(value) for name, value in sample.items()}
                points = np.concatenate([part.project(transforms, bind)[0] for part in paint])
                offsets = (points - anchor) * factor
                extent_min = np.minimum(extent_min, offsets.min(axis=0))
                extent_max = np.maximum(extent_max, offsets.max(axis=0))
        radius = max(-extent_min[0], extent_max[0])
        fits = (left <= -radius and radius <= left + width
                and top <= extent_min[1] and extent_max[1] <= top + height)
        passed &= fits
        print(f"DRR13 ENVELOPE {view} frames={count} mirrored_radius={radius:.3f} "
              f"top={extent_min[1]:.3f} bottom={extent_max[1]:.3f} {'PASS' if fits else 'FAIL'}")
    return int(not passed)


if __name__ == "__main__":
    raise SystemExit(main())
