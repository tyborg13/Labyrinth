#!/usr/bin/env python3
"""Check shearing, signed knee bends, seams and bounds on every sampled pose."""
import argparse
import math
import importlib.util
from pathlib import Path
import sys

import numpy as np
from PIL import Image

from build_case import CASE, LAYOUT, LEGS, PROOF_DIR, ROOT, UNIT
from process_source import SHOWCASE, read, write

sys.path.insert(0, str(ROOT / "tools/drr01"))
spec = importlib.util.spec_from_file_location("drr01_pose_geometry", ROOT / "tools/drr01/audit_poses.py")
previous = importlib.util.module_from_spec(spec)
spec.loader.exec_module(previous)
previous.CASE = CASE

JOINS = {
    "jaw": ("head", "cap_jaw"), "head": ("neck", "cap_head"),
    "neck": ("torso",),
    "wing_near": ("torso", "cap_wing_near"),
    "wing_far": ("neck", "head", "cap_wing_far"),
    "tail": ("torso", "hindleg_near", "cap_tail_base"), "tail_tip": ("tail", "cap_tail_tip"),
}
for part, (_, _, foot, collar) in LEGS.items():
    JOINS[part] = ("torso", collar)
    JOINS[foot] = (part,)

# Inherited rigid extremes including the arrival roar. The leg chains use
# the preceding adoptions' right-angle limit and independent winding checks.
RIGID = {"root": 0.0, "torso": 0.0, "neck": 0.32, "head": 0.12,
         "jaw": 0.28, "wing_near": 0.24, "wing_far": 0.23, "tail_base": 0.0,
         "tail_mid": 0.035, "tail_tip": 0.035}
SIZE_TOLERANCE = 0.03
SHEET_DRAWN_HEIGHT = 312


def bend(positions, leg):
    upper, lower, foot = (positions[name] for name in LEGS[leg][:3])
    return previous.cross(lower - upper, foot - lower)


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
            relative = points - bind["torso"]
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
    print(f"DRR07 {clip} front frames={len(samples)} budget={'PASS' if budget else 'FAIL'} tears={len(tears)}")
    return {"angles": angles, "tears": tears, "ok": budget and not tears, "bounds": extent}


def image_height(path):
    with Image.open(path) as image:
        _, top, _, bottom = image.getbbox()
        return bottom - top


def rear_assets_match(baseline):
    files = [UNIT / "rear.json", *sorted((UNIT / "rear").glob("*.png"))]
    return len(files) == len(list((baseline / UNIT.relative_to(ROOT) / "rear").glob("*.png"))) + 1 and all(
        path.read_bytes() == (baseline / path.relative_to(ROOT)).read_bytes() for path in files)


def on_part(parts, part_name, point):
    part = next(part for part in parts if part["name"] == part_name)
    with Image.open(CASE / part["file"]) as paint:
        local = tuple(int(value - start) for value, start in zip(point, part["offset"]))
        return all(0 <= value < limit for value, limit in zip(local, paint.size)) and paint.getpixel(local)[3] > 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, default=PROOF_DIR, nargs="?")
    parser.add_argument("--baseline", required=True, type=Path)
    parser.add_argument("--board-take", type=Path)
    parser.add_argument("--clip")
    args = parser.parse_args()
    out = args.output
    layout = read(LAYOUT)
    meshes = {row["replaces_part"]: row for row in layout["joint_meshes"]}
    parts = sorted(layout["parts"], key=lambda part: part["z_index"])
    paint = [previous.Paint(part, meshes.get(part["name"])) for part in parts]
    receipt = read(out / "poses.json")
    clips = {clip: audit_clip(samples, layout, paint, clip, out)
             for clip, samples in receipt["frames"]["front"].items() if not args.clip or clip == args.clip}
    front = image_height(CASE / "assets/front/rest.png")
    rear = image_height(UNIT / "rear/rest.png")
    sheet_height = SHEET_DRAWN_HEIGHT / read(SHOWCASE)["screen_px_per_art_px"]
    normalized_ratio = front / sheet_height
    take = read(args.board_take) if args.board_take else None
    ratio = None
    size = False
    if take is not None:
        drawn_height = front * take["poses"]["preparation"]["body_rect"][3] / 255
        ratio = drawn_height / SHEET_DRAWN_HEIGHT
        size = abs(ratio - 1) <= SIZE_TOLERANCE
        print(f"DRR07 REGISTRATION sheet_ratio={normalized_ratio:.6f} projected_height={drawn_height:.3f}px sheet_height={SHEET_DRAWN_HEIGHT}px")
    differences = receipt["rear_differences"]
    rear_same = not differences and rear_assets_match(args.baseline)
    anchors = receipt["anchors"]
    on_body = on_part(parts, "head", anchors["maw_rest"]) and on_part(parts, "claw_near", anchors["strike_rest"])
    coordinates = " ".join(clip + "=" + ",".join(f"{v:.3f}" for v in anchors[clip])
                           for clip in ("breath", "claw"))
    print(f"DRR07 ANCHORS {coordinates} on_body={str(on_body).lower()}")
    if ratio is not None:
        print(f"DRR07 SIZE front_height_ratio={ratio:.6f} rear_vs_front={rear/front:.6f} {'PASS' if size else 'FAIL'}")
    print(f"DRR07 REAR unchanged={str(rear_same).lower()} differing_frames={differences}")
    write(out / "pose_audit.json", clips)
    ok = abs(normalized_ratio - 1) <= SIZE_TOLERANCE and rear_same and on_body and all(row["ok"] for row in clips.values())
    if take is not None:
        print(f"DRR07 {'PASS' if ok else 'FAIL'} clips={len(clips)}")
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
