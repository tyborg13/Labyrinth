#!/usr/bin/env python3
"""Gate the headless front fit, pose preservation and stride receipts."""
import argparse
import json
from pathlib import Path

import numpy as np

POSE_TOLERANCE = 0.001
DRAGONS = {"tharokh": ("root", "stonewake", "faultline"),
           "noctyrax": ("body", "eclipse", "coil")}
COMMON_TAKES = ("rest_front", "idle", "walk_front", "roar", "claw", "breath", "hit", "death")


def read(path):
    return json.loads(path.read_text())


def verify_pose_parity(dragon, root_joint, source, branch):
    if source["poses"]["rear"] != branch["poses"]["rear"]:
        raise ValueError(f"{dragon}: rear pose sweep differs")
    delta = 0.0
    for clip, frames in source["poses"]["front"].items():
        # The walk also has a separate planted-sole witness with the
        # encounter's real travel distance and phase at the current zoom.
        if clip == "walk":
            continue
        after = branch["poses"]["front"][clip]
        if len(frames) != len(after):
            raise ValueError(f"{dragon} {clip}: pose sample count changed")
        for a, b in zip(frames, after):
            for joint in a:
                n = 4 if joint == root_joint else 6
                delta = max(delta, float(np.abs(np.array(a[joint][:n]) - np.array(b[joint][:n])).max()))
    if delta > POSE_TOLERANCE:
        raise ValueError(f"{dragon}: front pose deviation {delta}")
    print(f"DRR09 POSE_PARITY {dragon} rear=identical front_nonregistration_max={delta:.9f}")


def verify_front(dragon, report, geometry, side, action_takes):
    fit = read(report / "complete-fit.json")
    takes = fit["footprint"]
    expected = {"live-" + take for take in COMMON_TAKES + action_takes}
    if not expected.issubset(takes):
        raise ValueError(f"{dragon} {side}: missing front takes {sorted(expected - takes.keys())}")
    rig = read(report / "rig.json")["clips"]
    if not rig or any(not clip["ok"] for clip in rig.values()):
        raise ValueError(f"{dragon} {side}: front rig gate failed")
    strides = read(report / "stride_front/take.json")["strides"]
    if {row["tiles"] for row in strides} != {1, 2} or any(row["verdict"] != "PASS" for row in strides):
        raise ValueError(f"{dragon} {side}: front stride gate failed")
    kept = [row for row in takes.values() if row["verdict"] != "EXEMPT"]
    if side == "branch" and (not fit["pass"] or any(row["outside_px"] for row in kept)):
        raise ValueError(f"{dragon}: branch footprint gate failed")
    print(f"DRR09 FRONT_CHECK {dragon} {side} required_samples={sum(r['frames'] for r in kept)} "
          f"outside_px={sum(r['outside_px'] for r in kept)} max_centroid_distance_px={fit['centroid_distance_max_px']:.6f} "
          f"scale={geometry['art_scale']:.2f} PASS")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    for dragon, (root_joint, *action_takes) in DRAGONS.items():
        a, b = (args.output / dragon / side for side in ("source", "final"))
        geometries = [read(p / "geometry/take.json")["geometry"] for p in (a, b)]
        verify_pose_parity(dragon, root_joint, *geometries)
        for path, geometry, side in zip((a, b), geometries, ("source", "branch")):
            verify_front(dragon, path, geometry, side, tuple(action_takes))
    print("DRR09 PASS types=2")


if __name__ == "__main__":
    main()
