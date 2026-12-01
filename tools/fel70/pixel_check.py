#!/usr/bin/env python3
"""Compare FEL70 captures, allowing changes only in the recorded bar/plate union."""

import argparse
import json
import math
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from visual_probe_runner import ProbeError, decode_png

SIZE = (1920, 1080)
CASES = {"tharokh_idle": 0, "tharokh_card": 2, "craghide_card": 1}


def receipt(path, minimum):
    record = json.loads(path.read_text())
    if minimum == 0:
        if record["card"] or record["attack_bars"] or record["rects"]:
            raise ValueError(f"{path} contains an idle selection or plates")
    else:
        bars = {item["id"] for item in record["rects"] if item["kind"] == "bar"}
        attack_bars = set(record["attack_bars"])
        if not record["card"] or len(attack_bars) < minimum or not attack_bars <= bars:
            raise ValueError(f"{path} has insufficient selected-card coverage")
    return record


def pixel_rect(bounds):
    left, top, right, bottom = bounds
    if not left < right or not top < bottom:
        raise ValueError(f"Invalid paint rectangle {bounds}")
    return (max(0, math.floor(left)), max(0, math.floor(top)),
            min(SIZE[0], math.ceil(right)), min(SIZE[1], math.ceil(bottom)))


def compare(label, minimum, output):
    old_path = output / "release" / label
    new_path = output / "branch" / label
    old = receipt(old_path.with_suffix(".json"), minimum)
    new = receipt(new_path.with_suffix(".json"), minimum)
    if old["card"] != new["card"] or old["attack_bars"] != new["attack_bars"]:
        raise ValueError(f"{label} did not capture the same selection")
    if minimum:
        old_frames = {item["id"]: item["rect"] for item in old["rects"] if item["kind"] == "bar"}
        new_frames = {item["id"]: item["rect"] for item in new["rects"] if item["kind"] == "bar"}
        if old_frames.keys() != new_frames.keys():
            raise ValueError(f"{label} disagrees on visible bar IDs")
        for terrain_id, before in old_frames.items():
            after = new_frames[terrain_id]
            if before[::2] != after[::2] or after[1] <= before[1] or not math.isclose(
                before[3] - before[1], after[3] - after[1], abs_tol=0.001
            ):
                raise ValueError(f"{label} bar {terrain_id} did not move straight down at the same size")
    union = sorted({pixel_rect(item["rect"]) for item in old["rects"] + new["rects"]})
    print(f"{label} union (left, top, right exclusive, bottom exclusive) = {union}")
    before = decode_png(old_path.with_suffix(".png"))
    after = decode_png(new_path.with_suffix(".png"))
    for frame in (before, after):
        if (frame["width"], frame["height"]) != SIZE or frame["color_type"] not in (2, 6):
            raise ValueError(f"{frame['path']} needs a 1920x1080 RGB or RGBA PNG")
    if before["channels"] != after["channels"]:
        raise ValueError(f"{label} changed channel count")

    changed = outside = 0
    first_outside = None
    channels = before["channels"]
    for y, (old_row, new_row) in enumerate(zip(before["rows"], after["rows"])):
        if old_row == new_row:
            continue
        spans = [(left, right) for left, top, right, bottom in union if top <= y < bottom]
        for offset in range(0, len(old_row), channels):
            if old_row[offset:offset + channels] == new_row[offset:offset + channels]:
                continue
            changed += 1
            x = offset // channels
            if not any(left <= x < right for left, right in spans):
                outside += 1
                if first_outside is None:
                    first_outside = (x, y)

    passed = outside == 0 and (changed > 0 if minimum else changed == 0)
    print(f"{label}: {'PASS' if passed else 'FAIL'} changed={changed} outside={outside}"
          f" first_outside={first_outside}")
    return passed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="The directory written by capture.sh")
    args = parser.parse_args()
    passed = True
    for label, minimum in CASES.items():
        try:
            passed = compare(label, minimum, args.output) and passed
        except (KeyError, OSError, ValueError, ProbeError) as error:
            print(f"{label}: FAIL {error}", file=sys.stderr)
            passed = False
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
