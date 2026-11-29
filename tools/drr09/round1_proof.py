#!/usr/bin/env python3
"""Verify the default adoption repins and the same-scale intent layout receipts."""
import argparse
import json
import math
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from actor_profile import front_registration

DRAGONS = ("noctyrax", "tharokh")
RECT_TOLERANCE = 0.001


def read(path):
    return json.loads(path.read_text())


def pair(position):
    return ",".join(f"{value:.6f}" for value in position)


def check_repins(project):
    pins = read(project / "tests/approved_asset_pins.json")["registration"]
    for dragon in DRAGONS:
        anchor, height = front_registration(project, dragon)
        pinned = pins[dragon]
        match = pinned["front"] == anchor and pinned["height"][0] == height
        print(f"DRR09 REPIN {dragon} anchor=<{pair(anchor)}> height={height:.6f} "
              f"matches_profile={str(match).lower()}")
        if not match:
            raise ValueError(f"Repinned registration differs from production for {dragon}")


def check_hud(folder):
    base, round_zero, branch = [read(folder / f"hud-{label}.json")
                                for label in ("44cef897c", "86b5286cd", "branch")]
    for dragon in DRAGONS:
        for view in ("rear", "rear_mirrored"):
            before, after = base[dragon][view], branch[dragon][view]
            delta = math.dist(before["title_pos"], after["title_pos"])
            if before["tile_width"] != after["tile_width"] or delta or before["lines"] != after["lines"]:
                raise ValueError(f"{dragon} {view} HUD moved {delta} px: {before} -> {after}")
            if math.dist(after["clear_rect"], after["expected_rear_rect"]) > RECT_TOLERANCE:
                raise ValueError(f"{dragon} {view} clearance does not match the rear paint")
            suffix = "" if view == "rear" else " mirrored=true"
            print(f"DRR09 REAR_HUD {dragon} title_pos before=<{pair(before['title_pos'])}> "
                  f"after=<{pair(after['title_pos'])}> delta_px=0{suffix}")
        unchanged = round_zero[dragon]["front"] == branch[dragon]["front"]
        print(f"DRR09 FRONT_HUD {dragon} unchanged={str(unchanged).lower()}")
        if not unchanged:
            raise ValueError(f"{dragon} front HUD differs from 86b5286cd")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("repin", "hud"))
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    if args.mode == "repin":
        check_repins(args.directory)
    else:
        check_hud(args.directory)


if __name__ == "__main__":
    main()
