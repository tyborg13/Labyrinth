#!/usr/bin/env python3
"""Replay the drr-09 contact recipe and fit Zekarion's complete planted envelope."""
import argparse
from copy import copy
import json
from pathlib import Path
import sys

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/drr09"))
from fit import PAWS, input_view
from fit_options import EXEMPT_CLIPS, Frame, View, fit_view, footprint
from footprint import FLOOR_TOLERANCE, capsule, contact, fmt, load_parts, points, read, signed_distances

ZEKARION_PAWS = ("claw_near", "claw_far", "foot_near", "foot_far")
CONTACT_ALPHA = 0.62
SCALE_STEPS = 100
CAPSULE_FOLLOWUP = "TODO_DESIGN_zekarion_contact_capsule_spill"


def zekarion_view(geometry):
    layout, masks = load_parts(ROOT, "zekarion", "front")
    polygon = np.asarray(geometry["diamond"])
    scale = geometry["scale"]
    ratio = scale / geometry["art_scale"]
    clips = geometry["poses"]["front"]
    frames = [Frame(clip, index, clip, polygon, ratio, pose, {}, False, np.zeros(2))
              for clip, rows in clips.items() if clip not in EXEMPT_CLIPS
              for index, pose in enumerate(rows)]
    tails = tuple(name for name in masks if name.startswith("tail"))
    floor = max(contact(masks[paw])[1] for paw in ZEKARION_PAWS)
    tail_floor = {}
    for name in tails:
        bottom = float(points(masks[name])[:, 1].max())
        tail_floor[name] = bottom if abs(bottom - floor) * scale <= FLOOR_TOLERANCE else floor
    return View(layout, masks, frames, paws=ZEKARION_PAWS, tails=tails,
                action_clips=set(clips) - {"rest", "idle", "walk"}, fore_prefix="claw_",
                tail_floor=tail_floor)


def largest_scale(view, reference):
    # At rest the same four paws remain planted at every scale. Use this
    # monotone upper bound before searching the active animation contacts.
    rest = copy(view)
    rest.frames = [frame for frame in view.frames if frame.clip == "rest"]
    lo, hi = 1, round(reference * SCALE_STEPS)
    while fit_view(rest, hi / SCALE_STEPS, reference, False)["pass"]:
        lo, hi = hi, hi * 2
    while hi - lo > 1:
        trial = (hi + lo) // 2
        if fit_view(rest, trial / SCALE_STEPS, reference, False)["pass"]:
            lo = trial
        else:
            hi = trial
    for value in range(lo, 0, -1):
        scale = value / SCALE_STEPS
        fit = fit_view(view, scale, reference, True)
        if fit["pass"]:
            return scale, fit, fit_view(view, (value + 1) / SCALE_STEPS, reference, True)
    raise ValueError("No positive scale fits the planted contact envelope")


def contact_proof(geometry, dragon, view, art_scale, anchor):
    soles = np.asarray([contact(view.parts[paw].mask) for paw in view.paws])
    start, end, width = capsule(soles)
    polygon = np.asarray(geometry["diamond"])
    center = np.asarray(geometry["center"])
    scale = geometry["scale"] / geometry["art_scale"] * art_scale
    shifted = (np.asarray([start, end, *soles]) - anchor) * scale + center
    segment = end - start
    fractions = np.clip((soles - start) @ segment / (segment @ segment), 0, 1)
    band_margin = float(width - np.linalg.norm(soles - start - fractions[:, None] * segment, axis=1).max()) * scale
    # The unconstrained capsule's edge is a full radius beyond whichever
    # endpoint is closest to each polygon edge.
    radii_margin = float(signed_distances(shifted[:2], polygon).min() - width * scale)
    sole_margin = float(signed_distances(shifted[2:], polygon).min())
    print(f"DRR12 CONTACT {dragon} from={fmt(start)} to={fmt(end)} half_width={width:.6f}")
    print(f"DRR12 BAND {dragon} alpha={CONTACT_ALPHA:.2f} paw_coverage_px={band_margin:.6f} "
          f"sole_margin_px={sole_margin:.6f} "
          f"capsule_margin_px={radii_margin:.6f}")
    result = {"from": start.tolist(), "to": end.tolist(), "half_width": width, "alpha": CONTACT_ALPHA,
              "paw_coverage_px": band_margin, "sole_margin_px": sole_margin, "capsule_margin_px": radii_margin}
    if dragon == "zekarion" and radii_margin < 0:
        result["design_followup"] = CAPSULE_FOLLOWUP
    return result


def witness(geometry, fit):
    clip = fit["take"]
    part, frame = fit["worst"].rsplit("@", 1)
    phase = geometry["contacts"]["front"][clip][int(frame)]["phase"]
    return f"{clip}:{part}@{frame} phase={phase:.6f} margin_px={fit['min_margin_px']:.6f}"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("captures", type=Path)
    parser.add_argument("report", type=Path)
    parser.add_argument("--zekarion-baseline", type=Path, help="Zekarion geometry before the profile change")
    args = parser.parse_args()
    result = {}
    for dragon in ("zekarion", "vyraketh", "vaeloryx"):
        geometry = read(args.captures / dragon / "geometry.json")["geometry"]
        current = geometry["art_scale"]
        anchor = np.asarray(geometry["anchor"]["front"])
        scale = current
        if dragon == "zekarion":
            view = zekarion_view(geometry)
            scale, fit, next_fit = largest_scale(view, current)
            baseline = read(args.zekarion_baseline)["geometry"] if args.zekarion_baseline else geometry
            previous = baseline["art_scale"]
            if scale < previous:
                print(f"DRR12 ZEKARION retained={previous:.2f} largest_zero_spill={scale:.2f}")
                scale = previous
                anchor = np.asarray(baseline["anchor"]["front"])
            else:
                anchor = np.asarray(fit["anchor"])
            result["zekarion_fit"] = {"chosen_scale": scale, "chosen_anchor": anchor.tolist(),
                                      "fit": fit, "next_hundredth": next_fit}
        else:
            view = input_view(geometry, ROOT, dragon, [])
        result[dragon] = contact_proof(geometry, dragon, view, scale, anchor)
        if dragon == "zekarion":
            rows = footprint(view, scale, current, anchor, True, "drr12", "front")
            spill = sum(row["outside_px"] for row in rows.values())
            tail_samples = {}
            for frame in view.frames:
                for name, *_ in view.planted_parts(frame, frame.ratio * scale, scale / current, True):
                    if name in view.tails:
                        tail_samples[name] = tail_samples.get(name, 0) + 1
            print("DRR12 ZEKARION RESTING TAIL " + " ".join(f"{name}={n}" for name, n in tail_samples.items()))
            print(f"DRR12 ZEKARION scale from={previous:.2f} to={scale:.2f} spill={spill} "
                  f"limiting={witness(geometry, fit)}")
            print(f"DRR12 ZEKARION NEXT limiting={witness(geometry, next_fit)}")
            result["zekarion_fit"]["footprint"] = rows
            result["zekarion_fit"]["tail_samples"] = tail_samples
    args.report.write_text(json.dumps(result, indent=2) + "\n")


if __name__ == "__main__":
    main()
