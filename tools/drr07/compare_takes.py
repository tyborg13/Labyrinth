#!/usr/bin/env python3
"""Check that both capture sides started from the same verified fight state."""

import argparse
from pathlib import Path

from process_source import read

MATCHED_FIELDS = ("initial_run_sha256", "combat_state_sha256", "size", "fps", "ui_scale")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("takes", nargs="+")
    args = parser.parse_args()
    for name in args.takes:
        left, right = (read(args.output / side / name / "take.json") for side in ("release", "branch"))
        for field in MATCHED_FIELDS:
            if not left[field] or left[field] != right[field]:
                raise ValueError(f"{name}: matched capture {field} differs")
        if (left["size"], left["fps"], left["ui_scale"]) != ([1920, 1080], 60, 1.0):
            raise ValueError(f"{name}: viewport or playback clock does not match the proof contract")
    print(f"DRR07 MATCHED FIGHT RECEIPTS PASS takes={len(args.takes)}")


if __name__ == "__main__":
    main()
