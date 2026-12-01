#!/usr/bin/env python3
"""Compare the round-0 and fixed rest/aim HUD plans or native board pixels."""

import argparse
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from visual_probe_runner import decode_png


def compare_plans(before, after):
    return (
        before["plans"] == after["plans"]
        and before["aiming"] == after["aiming"]
        and before["scheduled"] > 0
        and before["routed"] > 0
        and after["scheduled"] == after["routed"] == 0
    )


def compare_pixels(before, after):
    keys = ("width", "height", "color_type", "rows")
    return all(before[key] == after[key] for key in keys) and (after["width"], after["height"]) == (1920, 1080)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("round0", type=Path)
    parser.add_argument("branch", type=Path)
    parser.add_argument("--pixels", action="store_true")
    args = parser.parse_args()
    passed = True
    for name in ("rest", "aim"):
        if args.pixels:
            baseline, current = (decode_png(directory / f"{name}.png") for directory in (args.round0, args.branch))
            same = compare_pixels(baseline, current)
            print(f"FEL55 BOARD PIXELS mode={name} identical={'PASS' if same else 'FAIL'}")
        else:
            baseline, current = (
                json.loads((directory / f"{name}.json").read_text()) for directory in (args.round0, args.branch)
            )
            same = compare_plans(baseline, current)
            print(f"FEL55 BOARD PLAN mode={name} identical={'PASS' if same else 'FAIL'} "
                  f"scheduled={baseline['scheduled']}->{current['scheduled']} routed={baseline['routed']}->{current['routed']}")
        passed &= same
    return 0 if passed else 1


if __name__ == "__main__":
    raise SystemExit(main())
