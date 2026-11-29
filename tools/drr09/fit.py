#!/usr/bin/env python3
"""Apply the drr-05 Option A fit to each front, with a separate tail count."""
import argparse
from collections import defaultdict
import json
from pathlib import Path
import sys

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/drr05"))
from fit_options import CENTROID_LIMIT, EXEMPT_CLIPS, NORMALS, Frame, View, envelope, fit_view
from footprint import FLOOR_TOLERANCE, INSET, capsule, contact, fmt, load_parts, matrix, points, raster, read, signed_distances
from native_metrics import mask_at, mask_image, rect, sprite_mask

PAWS = ("claw_fore_near", "claw_fore_far", "claw_hind_near", "claw_hind_far")


def input_view(geometry, project, dragon, live_paths):
    layout, masks = load_parts(project, dragon, "front")
    polygon = np.asarray(geometry["diamond"])
    art_scale = geometry["art_scale"]
    scale = geometry["scale"]
    frames = []
    for clip, poses in geometry["poses"]["front"].items():
        samples = geometry["contacts"]["front"][clip]
        if len(poses) != len(samples):
            raise ValueError(f"{clip}: mismatched pose and support samples")
        for index, (pose, sample) in enumerate(zip(poses, samples)):
            shift = np.array(geometry["step"]) * sample.get("root_phase", 0)
            frames.append(Frame(clip, index, clip, polygon + shift, scale / art_scale, pose,
                                {paw: sample.get(paw, True) for paw in PAWS}, False, np.zeros(2)))
    for path in sorted(live_paths):
        take = read(path)
        label = path.parent.name if path.name == "take.json" else path.stem
        samples = {label: take["live_frames"]} if "live_frames" in take else {
            f"{label}-{row['tiles']}-tiles": row["live_frames"] for row in take["strides"]
        }
        for name, rows in samples.items():
            for index, row in enumerate(rows):
                if row["view"] != "front":
                    raise ValueError(f"{path}: front take contains {row['view']} at frame {index}")
                diamond = np.asarray(row["diamond"])
                frames.append(Frame("live-" + name, index, row["clip"], diamond, row["scale"] / art_scale,
                                    row["normalized_pose"], row["planted"], row["mirrored"],
                                    np.asarray(row["anchor_origin"]) - diamond.mean(axis=0)))
    tails = tuple(name for name in masks if name.startswith("tail"))
    floor_y = max(contact(masks[paw])[1] for paw in PAWS)
    tail_bottom = {name: float(points(masks[name])[:, 1].max()) for name in tails}
    # A resting underside follows its own floor-plane registration, as in
    # drr-05. Keep the high tail segments in a separate whole-tail count.
    floor_reference = {name: bottom if abs(bottom - floor_y) * scale <= FLOOR_TOLERANCE else floor_y
                       for name, bottom in tail_bottom.items()}
    return View(layout, masks, frames, paws=PAWS, tails=tails,
                action_clips=set(geometry["poses"]["front"]) - {"idle", "walk", "rest"},
                fore_prefix="claw_fore_", finite_paw_prefix="claw_",
                tail_floor=floor_reference)


def spill(paint, polygon):
    return paint[signed_distances(paint, polygon).min(axis=1) < INSET]


def counts(parts):
    outside = [paint for _, paint in parts if len(paint)]
    return len(np.unique(np.concatenate(outside), axis=0)) if outside else 0


def measure(view, dragon, side, art_scale, anchor):
    takes = defaultdict(list)
    active_tail_parts = set()
    for frame in view.frames:
        scale = frame.ratio * art_scale
        flip = np.array((-1 if frame.mirrored else 1, 1))
        origin = frame.center + frame.body_offset - anchor * flip * scale
        paws, tails = [], []
        for name, part, basis, position in view.planted_parts(frame, scale, 1.0, True):
            pose = {part.bone: [*(basis * flip).ravel(), *(position * flip)]}
            pixels = raster(part.mask, pose, view.layout, origin, scale)
            (paws if name in PAWS else tails).append((name, spill(pixels, frame.polygon)))
        all_tail = []
        for name in view.tails:
            part = view.parts[name]
            basis, position = matrix(frame.pose[part.bone])
            pose = {part.bone: [*(basis * flip).ravel(), *(position * flip)]}
            pixels = raster(part.mask, pose, view.layout, origin, scale)
            all_tail.append((name, spill(pixels, frame.polygon)))
        if frame.clip == "rest":
            active_tail_parts.update(name for name, _ in tails)
        worst = max(((len(paint), name) for name, paint in paws if len(paint)), default=(0, "-"))
        takes[frame.take].append((counts(paws), counts(tails), worst, frame.index, frame.clip, counts(all_tail)))
    result = {}
    for take, rows in takes.items():
        total = sum(row[0] for row in rows)
        peak = max(row[0] for row in rows)
        (_, part), index = max((row[2], -row[3]) for row in rows)
        worst = f"{part}@{-index}"
        tail = sum(row[1] for row in rows)
        whole_tail = sum(row[5] for row in rows)
        verdict = "EXEMPT" if rows[0][4] in EXEMPT_CLIPS else "FAIL" if peak else "PASS"
        print(f"DRR09 FOOTPRINT {dragon} {side} front {take} frames={len(rows)} outside_px={total} "
              f"max_outside_px={peak} worst={worst} {verdict}")
        print(f"DRR09 TAIL {dragon} {take} outside_px={tail} all_outside_px={whole_tail} side={side}")
        result[take] = dict(frames=len(rows), outside_px=total, max_outside_px=peak,
                            worst=worst, tail_outside_px=tail, all_tail_outside_px=whole_tail, verdict=verdict)
    return result, sorted(active_tail_parts)


def shadow_projection(geometry, project, dragon, view, anchor, side):
    scale = geometry["scale"]
    world = np.asarray(geometry["center"]) - anchor * scale
    pose = geometry["poses"]["front"]["rest"][0]
    paws = np.concatenate([raster(view.parts[name].mask, pose, view.layout, world, scale) for name in PAWS])
    source = project / f"assets/units/{dragon}_cutout/front/rest.png"
    body = sprite_mask(source, world, scale)
    shadow = mask_image(geometry["shadow_polygons"])
    print(f"DRR09 FLOAT {dragon} {side} front texture_shadow_rect={rect(shadow)} "
          f"paws_rect={rect(mask_at(paws))} shadow_unoccluded_px={(shadow & ~body).sum()} geometry_only=true")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dragon", required=True, choices=("tharokh", "noctyrax"))
    parser.add_argument("--project", type=Path, default=ROOT)
    parser.add_argument("--geometry", type=Path, required=True)
    parser.add_argument("--live", type=Path, nargs="*", default=[])
    parser.add_argument("--side", required=True)
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--fit", action="store_true")
    args = parser.parse_args()
    geometry = read(args.geometry)["geometry"]
    view = input_view(geometry, args.project, args.dragon, args.live)
    art_scale = geometry["art_scale"]
    home = np.asarray(geometry["anchor"]["front"])
    fit = fit_view(view, art_scale, art_scale, False)
    anchor = np.asarray(fit["anchor"]) if args.fit else home
    offset = (view.centroid - anchor) * geometry["scale"]
    print(f"DRR09 CENTRE {args.dragon} front support_centroid_offset_px={fmt(offset)} side={args.side}")
    start, end, width = capsule(np.asarray([contact(view.parts[paw].mask) for paw in PAWS]))
    print(f"DRR09 CAPSULE {args.dragon} front from={fmt(start)} to={fmt(end)} half_width={width:.6f} alpha=0.62")
    if not args.fit:
        shadow_projection(geometry, args.project, args.dragon, view, anchor, args.side)
    rows, tails = measure(view, args.dragon, args.side, art_scale, anchor)
    scale_max = max(frame.ratio * art_scale for frame in view.frames)
    distance = float(np.linalg.norm(view.centroid - anchor) * scale_max)
    envelope_at_scale = envelope(view, art_scale, art_scale, False)
    inward_shift = (view.centroid - anchor) @ NORMALS.T
    margins = envelope_at_scale.offsets + inward_shift * envelope_at_scale.weights[:, None]
    margin = float(margins.min())
    print(f"DRR09 INSET_MARGIN {args.dragon} {args.side} front min_texel_margin_px={margin:.6f}")
    passed = fit["pass"] and distance <= CENTROID_LIMIT and all(row["verdict"] != "FAIL" for row in rows.values())
    if args.fit and not passed:
        total = sum(row["outside_px"] for row in rows.values() if row["verdict"] != "EXEMPT")
        print(f"BLOCKER_footprint_{args.dragon} anchor={fmt(anchor)} outside_px={total} "
              f"binding={fit['worst']} take={fit['take']} margin_px={fit['min_margin_px']:.6f} "
              f"centroid_distance_px={fit['centroid_distance_px']:.6f} art_scale={art_scale:.6f}")
    output = {"fit": fit, "anchor": anchor.tolist(), "footprint": rows, "rest_tail_parts": tails,
              "capsule": {"from": start.tolist(), "to": end.tolist(), "half_width": width, "alpha": 0.62},
              "centroid_distance_max_px": distance, "min_texel_margin_px": margin, "pass": passed}
    args.report.write_text(json.dumps(output, indent=2) + "\n")
    return int(not passed and (args.fit or args.side == "branch"))


if __name__ == "__main__":
    raise SystemExit(main())
