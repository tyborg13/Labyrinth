#!/usr/bin/env python3
"""Check shearing, signed knee bends, seams and bounds on every sampled pose."""
import argparse
import math
import importlib.util
from pathlib import Path
import sys

import numpy as np
from PIL import Image

from build_case import CASE, DEFINITION, LAYOUT, LEGS, PROOF_DIR, ROOT
from process_source import SHOWCASE, read, write

sys.path.insert(0, str(ROOT / "tools/drr01"))
spec = importlib.util.spec_from_file_location("drr01_pose_geometry", ROOT / "tools/drr01/audit_poses.py")
previous = importlib.util.module_from_spec(spec)
spec.loader.exec_module(previous)
previous.CASE = CASE

JOINS = {"head": ("neck",), "neck": ("torso",), "wing_near": ("torso", "hind_near", "fore_near"),
         "wing_far": ("torso",), "tail": ("torso", "hind_near"), "tail_tip": ("tail",)}
for leg in LEGS:
    JOINS[leg] = ("torso", "neck", "body_under_" + leg)
    JOINS["claw_" + leg] = (leg,)

# The rigid channel limits cover the inherited authored extrema, including the
# roar tremble. The projected leg limit is the existing drr-01 right-angle gate.
RIGID = {"root": 0.0, "torso": 0.0, "wing_near": 0.0, "wing_far": 0.0,
         "neck": 0.32, "head": 0.12, "tail_base": 0.0, "tail_tip": 0.0}
SIZE_TOLERANCE = 0.03


def bend(positions, leg):
    upper, lower, claw = (positions[f"{bone}_{leg}"] for bone in ("upper", "lower", "claw"))
    return previous.cross(lower - upper, claw - lower)


def audit_clip(samples, layout, painted, clip, out):
    bind = {name: np.asarray(row["position"]) for name, row in layout["joints"].items()}
    maxima = dict.fromkeys(bind, 0.0)
    tears = []
    extent = [math.inf, math.inf, -math.inf, -math.inf]
    for index, sample in enumerate(samples):
        transforms = {name: previous.matrix(value) for name, value in sample.items()}
        failed = set()
        details = {}
        pixels = {}
        for name, data in layout["joints"].items():
            basis, _ = transforms[name]
            if data["parent"]:
                basis = basis @ np.linalg.inv(transforms[data["parent"]][0])
            maxima[name] = max(maxima[name], abs(math.atan2(basis[0, 1], basis[0, 0])))
        for paint in painted:
            points, inversion = paint.project(transforms, bind)
            relative = points - bind["root"]
            lo, hi = relative.min(axis=0), relative.max(axis=0)
            extent = [min(extent[0], lo[0]), min(extent[1], lo[1]),
                      max(extent[2], hi[0]), max(extent[3], hi[1])]
            snapped = np.floor(points + previous.PADDING).astype(int)
            if inversion or snapped.min() < 3 or snapped.max() > previous.CANVAS - 4:
                failed.add(paint.name)
                details[paint.name] = "inverted mesh" if inversion else "bounds"
            pixels[paint.name] = snapped.clip(2, previous.CANVAS - 3)
        for child, parents in JOINS.items():
            if not any(previous.near(pixels[child], pixels[parent]) for parent in parents):
                failed.add(child)
                details.setdefault(child, "join gap")
        positions = {name: value[1] for name, value in transforms.items()}
        for leg in LEGS:
            if bend(positions, leg) * bend(bind, leg) <= 0:
                failed.add(leg)
                details.setdefault(leg, "inverted bend")
        if failed:
            if not tears:
                previous.witness(out / f"TODO_DESIGN_paint_{clip}.png", pixels, painted, sorted(failed))
            tears.append({"frame": index, "parts": sorted(failed), "details": details})
    angles = {name: {"used_deg": math.degrees(value), "budget_deg": math.degrees(RIGID.get(name, math.pi / 2))}
              for name, value in maxima.items()}
    budget = all(row["used_deg"] <= row["budget_deg"] + math.degrees(previous.EPSILON) for row in angles.values())
    print(f"DRR02 {clip} front frames={len(samples)} budget={'PASS' if budget else 'FAIL'} tears={len(tears)}")
    return {"angles": angles, "tears": tears, "ok": budget and not tears, "bounds": extent}


def image_height(path):
    with Image.open(path) as image:
        _, top, _, bottom = image.getbbox()
        return bottom - top


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, default=PROOF_DIR, nargs="?")
    out = parser.parse_args().output
    layout = read(LAYOUT)
    meshes = {row["replaces_part"]: row for row in layout["joint_meshes"]}
    parts = sorted(layout["parts"], key=lambda part: part["z_index"])
    paint = [previous.Paint(part, meshes.get(part["name"])) for part in parts]
    receipt = read(out / "poses.json")
    clips = {clip: audit_clip(samples, layout, paint, clip, out)
             for clip, samples in receipt["frames"]["front"].items()}
    front = image_height(CASE / "assets/front/rest.png")
    rear = image_height(CASE / "assets/rear/rest.png")
    sheet_height = read(DEFINITION)["sheet_height_screen_px"] / read(SHOWCASE)["screen_px_per_art_px"]
    ratio = front / sheet_height
    size = abs(ratio - 1) <= SIZE_TOLERANCE
    differences = receipt["rear_differences"]
    print(f"DRR02 SIZE front_height_ratio={ratio:.6f} rear_vs_front={rear/front:.6f} {'PASS' if size else 'FAIL'}")
    print(f"DRR02 REAR unchanged={str(differences == 0).lower()} differing_frames={differences}")
    write(out / "pose_audit.json", clips)
    ok = size and not differences and all(row["ok"] for row in clips.values())
    print(f"DRR02 {'PASS' if ok else 'FAIL'} clips={len(clips)}")
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
