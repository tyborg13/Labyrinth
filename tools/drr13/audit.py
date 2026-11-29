#!/usr/bin/env python3
"""Audit the sampled Godot bone transforms, painted seams and board contact."""
import argparse
import importlib.util
import math
import subprocess
import sys

import numpy as np

from build import ART_SCALE, CASE, HERE, LAYOUT, LEGS, OUT, ROOT, SOURCE, read, rgba, write

sys.path.insert(0, str(ROOT / "tools/drr01"))
spec = importlib.util.spec_from_file_location("drr01_pose_geometry", ROOT / "tools/drr01/audit_poses.py")
geometry = importlib.util.module_from_spec(spec)
spec.loader.exec_module(geometry)
sys.path.insert(0, str(ROOT / "tools/drr05"))
from fit_options import Frame, View, fit_view
from footprint import FLOOR_TOLERANCE, INSET, capsule, matrix, raster, rest_contact_y, signed_distances

BASELINE = "82eaf1b89"
PAWS = tuple(f"claw_{leg}" for leg in LEGS)
EXEMPT = {"walk", "death"}
RIGID = {"root": 0.0, "torso": 0.0, "wing_near": 0.0, "wing_far": 0.0,
         "neck": 0.32, "head": 0.12, "tail_base": 0.0, "tail_tip": 0.0}
JOINS = {"head": ("neck", "neck_under_head"), "neck": ("torso", "wing_near", "neck_under_head"),
         "neck_under_head": ("neck", "wing_near"), "wing_near": ("torso", "neck"),
         "wing_far": ("torso",), "tail": ("torso",), "tail_tip": ("tail",)}
for leg in LEGS:
    JOINS[leg] = ("torso", "wing_near", "body_under_" + leg)
    JOINS["claw_" + leg] = (leg,)


def bend(positions, leg):
    hip, knee, claw = (positions[f"{bone}_{leg}"] for bone in ("upper", "lower", "claw"))
    return geometry.cross(knee-hip, claw-knee)


def audit_clip(samples, layout, paint, clip, out):
    bind = {name: np.asarray(row["position"]) for name, row in layout["joints"].items()}
    maxima = dict.fromkeys(bind, 0.0)
    tears = []
    for index, sample in enumerate(samples):
        transforms = {name: matrix(value) for name, value in sample.items()}
        failures = {}
        pixels = {}
        for name, data in layout["joints"].items():
            basis, _ = transforms[name]
            if data["parent"]:
                basis = basis @ np.linalg.inv(transforms[data["parent"]][0])
            maxima[name] = max(maxima[name], abs(math.atan2(basis[0, 1], basis[0, 0])))
        for part in paint:
            positions, inversion = part.project(transforms, bind)
            snapped = np.floor(positions + geometry.PADDING).astype(int)
            if inversion or snapped.min() < 3 or snapped.max() > geometry.CANVAS - 4:
                failures[part.name] = "inverted mesh" if inversion else "out of bounds"
            pixels[part.name] = snapped.clip(2, geometry.CANVAS - 3)
        for child, attachments in JOINS.items():
            if not any(geometry.near(pixels[child], pixels[parent]) for parent in attachments):
                failures.setdefault(child, "join gap")
        positions = {name: value[1] for name, value in transforms.items()}
        for leg in LEGS:
            if bend(positions, leg) * bend(bind, leg) <= 0:
                failures.setdefault(leg, "inverted bend")
        if failures:
            if not tears:
                geometry.witness(out / f"TODO_DESIGN_paint_{clip}.png", pixels, paint, sorted(failures))
            tears.append(dict(frame=index, failures=failures))
    angles = {name: {"used_deg": math.degrees(value), "budget_deg": math.degrees(RIGID.get(name, math.pi / 2))}
              for name, value in maxima.items()}
    budget = all(row["used_deg"] <= row["budget_deg"] + math.degrees(geometry.EPSILON) for row in angles.values())
    print(f"DRR13 {clip} rear frames={len(samples)} budget={'PASS' if budget else 'FAIL'} tears={len(tears)}")
    return dict(angles=angles, tears=tears, ok=budget and not tears)


def footprint(layout, samples, board, fit_only):
    masks = {p["name"]: (p["bone"], np.array(p["offset"]), np.asarray(rgba(CASE / p["file"]))[..., 3] > 0)
             for p in layout["parts"] if p["name"] in (*PAWS, "tail_tip")}
    polygon = np.array(board["diamond"])
    scale = board["scale"]
    rest = samples["rest"][0]
    frames = []
    for clip, rows in samples.items():
        for index, sample in enumerate(rows):
            shift = np.zeros(2)
            if clip == "walk":
                # Measure the exempt walk against its moving diamond.
                shift = (np.array([1, -0.5]) / np.sqrt(1.25) *
                         (36 * layout["rear_height_ratio"] / 0.76) * scale * index / (len(rows)-1))
            planted = {name: (rest_contact_y(mask, layout, rest) -
                              rest_contact_y(mask, layout, sample))*scale <= FLOOR_TOLERANCE
                       for name, mask in masks.items() if name in PAWS}
            frames.append(Frame(clip, index, clip, polygon + shift, scale / ART_SCALE,
                                sample, planted, False, np.zeros(2)))
    view = View(layout, masks, frames, paws=PAWS, tails=("tail_tip",),
                action_clips=(), finite_paw_prefix="claw_")
    fit = fit_view(view, ART_SCALE, ART_SCALE, False)
    start, end, radius = capsule([np.array(layout["landmarks"][f"sole_{leg}"]) for leg in LEGS])
    fit["capsule"] = {"from": list(start), "to": list(end), "half_width": float(radius), "alpha": 0.62}
    if fit_only:
        return fit, {}
    anchor = np.asarray(layout["joints"]["root"]["position"])
    fit["applied_centroid_distance_px"] = float(np.linalg.norm(view.centroid-anchor)*scale)
    result = {}
    for frame in frames:
        clip = frame.clip
        row = result.setdefault(clip, dict(frames=0, outside_px=0, tail_outside_px=0,
                                           peak=0, worst="-@0"))
        row["frames"] += 1
        origin = frame.center - anchor*scale
        spilled = []
        for name, part in masks.items():
            if name in PAWS and not frame.planted[name]:
                continue
            pixels = raster(part, frame.pose, layout, origin, scale)
            outside = pixels[signed_distances(pixels, frame.polygon).min(axis=1) < INSET]
            if name == "tail_tip":
                row["tail_outside_px"] += len(outside)
            elif len(outside):
                spilled.append(outside)
                if len(outside) > row["peak"]:
                    row.update(peak=len(outside), worst=f"{name}@{frame.index}")
        if spilled:
            row["outside_px"] += len(np.unique(np.concatenate(spilled), axis=0))
    for clip, row in result.items():
        verdict = "EXEMPT" if clip in EXEMPT else "FAIL" if row["outside_px"] else "PASS"
        print(f"DRR13 FOOTPRINT rear {clip} frames={row['frames']} outside_px={row['outside_px']} worst={row['worst']} {verdict}")
        print(f"DRR13 TAIL rear {clip} outside_px={row['tail_outside_px']}")
        row["verdict"] = verdict
    return fit, result


def changed(paths):
    return subprocess.check_output(["git", "diff", "--name-only", BASELINE, "--", *paths],
                                   cwd=ROOT, text=True).splitlines()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fit-only", action="store_true")
    parser.add_argument("--output", type=type(OUT), default=OUT)
    args = parser.parse_args()
    out = args.output
    layout = read(LAYOUT)
    receipt = read(out / "poses.json")
    samples = receipt["frames"]["rear"]
    # The depth-8 encounter measures the real board projection and 2x2 polygon.
    fit, feet = footprint(layout, samples, read(out / "geometry/take.json")["geometry"], args.fit_only)
    write(out / "fit.json", fit)
    if args.fit_only:
        print(fit)
        return 0
    meshes = {row["replaces_part"]: row for row in layout["joint_meshes"]}
    paint = [geometry.Paint(part, meshes.get(part["name"]), CASE)
             for part in sorted(layout["parts"], key=lambda p: p["z_index"])]
    clips = {clip: audit_clip(rows, layout, paint, clip, out) for clip, rows in samples.items()}
    bbox = lambda path: rgba(path).getbbox()
    front, rear = bbox(ROOT / "assets/units/tharokh_cutout/front/rest.png"), bbox(SOURCE)
    ratio = (rear[3]-rear[1])/(front[3]-front[1])
    size_ok = abs(1-ratio) <= 0.03
    print(f"DRR13 SIZE rear_vs_front={ratio:.6f} {'PASS' if size_ok else 'FAIL'}")
    front_paths = ["assets/units/tharokh_cutout/front", "assets/units/tharokh_cutout/front.json",
                   str((CASE / "assets/front").relative_to(ROOT)), str((CASE / "layouts/front_v04.json").relative_to(ROOT))]
    differences = receipt["front_differences"]
    front_ok = not changed(front_paths) and differences == 0
    print(f"DRR13 FRONT unchanged={str(front_ok).lower()} differing_frames={differences}")
    other_paths = ["data/enemies.json", "assets/art/enemies", "assets/art/portraits",
                   "assets/art/icons/map", "scripts/dragon_body_fx", "scripts/enemy_cutout_facing.gd",
                   ":(glob)assets/units/*_cutout/**", ":(glob)scripts/*_cutout/**",
                   ":(exclude)assets/units/tharokh_cutout/**", ":(exclude)scripts/tharokh_cutout/**"]
    others_ok = not changed(other_paths)
    print(f"DRR13 OTHERS unchanged={str(others_ok).lower()}")
    write(out / "audit.json", dict(clips=clips, footprint=feet, fit=fit, height_ratio=ratio))
    passed = (fit["applied_centroid_distance_px"] <= 10 and all(row["ok"] for row in clips.values())
              and all(row["verdict"] != "FAIL" for row in feet.values()) and size_ok and front_ok and others_ok)
    print(f"DRR13 {'PASS' if passed else 'FAIL'} clips={len(clips)-1}")
    return int(not passed)


if __name__ == "__main__":
    raise SystemExit(main())
