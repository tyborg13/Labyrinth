"""Verify native front parity and assemble matched rest witnesses."""
import argparse
import math
from pathlib import Path

from PIL import Image

from adopt import BASE, read

SIDES = ("release", "branch")
VIEWS = ("front", "reflected")
FPS = 60


def parity(root):
    original, candidate = (read(root / side / "front-parity/pixels.json") for side in SIDES)
    clips = read(BASE / "cutout.json")["clips"]
    samples = {"rest": 1, **{clip: max(row["frames"], math.ceil(row["duration"] * FPS)) + 1
                            for clip, row in clips.items()}}
    expected = {f"{view}/{clip}/{index}" for view in VIEWS
                for clip, count in samples.items() for index in range(count)}
    different = sum(original.get(key) != candidate.get(key) for key in original.keys() | candidate.keys())
    valid = (original.keys() == candidate.keys() == expected and
             all(len(value) == 64 for value in (*original.values(), *candidate.values())))
    ok = valid and different == 0
    print(f"DRR19 FRONT NATIVE unchanged={str(ok).lower()} differing_frames={different} "
          f"samples={len(candidate)}/{len(expected)}")
    return int(not ok)


def rests(root):
    for scale in ("1x", "3x"):
        images = [[Image.open(root / side / view / f"{view}_{scale}.png").convert("RGB") for side in SIDES]
                  for view in ("rest_front", "rest_back")]
        widths = [max(cells[column].width for cells in images) for column in range(len(SIDES))]
        heights = [max(cell.height for cell in cells) for cells in images]
        sheet = Image.new("RGB", (sum(widths), sum(heights)))
        for row, cells in enumerate(images):
            for column, cell in enumerate(cells):
                sheet.paste(cell, (sum(widths[:column]), sum(heights[:row])))
        dest = root / f"rests_{scale}_release_left_branch_right.png"
        sheet.save(dest)
        print(f"DRR19 NATIVE REST SHEET {dest}")
        front, rear = (row[1] for row in images)
        pair = Image.new("RGB", (front.width + rear.width, max(front.height, rear.height)))
        pair.paste(front)
        pair.paste(rear, (front.width, 0))
        dest = root / "branch" / f"rests_{scale}_front_left_rear_right.png"
        pair.save(dest)
        print(f"DRR19 NATIVE REST SHEET {dest}")
    return 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", choices=("parity", "rests"))
    parser.add_argument("root", type=Path)
    args = parser.parse_args()
    raise SystemExit({"parity": parity, "rests": rests}[args.step](args.root))
