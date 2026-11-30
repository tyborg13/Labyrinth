"""Assemble the four requested witnesses at the renderer's native scale times three."""
from pathlib import Path
import argparse

from PIL import Image

from adopt import read

SIDES = ("release", "branch")
# Front renderer sweep at 60 Hz, including first and last samples.
FRONT_CLIP_SAMPLES = {"rest": 1, "idle": 145, "walk": 52, "claw": 67,
                      "breath": 73, "coil": 73, "eclipse": 97, "roar": 115,
                      "hit": 23, "death": 40}

def parity(out):
    left, right = (read(out / side / "front-parity/pixels.json") for side in SIDES)
    if not front_parity(left, right):
        raise ValueError("Every direct and reflected front frame must match the exact base")


def front_parity(left, right):
    expected = {f"{view}/{clip}/{index}" for view in ("front", "reflected")
                for clip, count in FRONT_CLIP_SAMPLES.items() for index in range(count)}
    count = sum(left.get(key) != right.get(key) for key in left.keys() | right.keys())
    complete = (left.keys() == right.keys() == expected
                and all(len(digest) == 64 and all(c in "0123456789abcdef" for c in digest)
                        for digest in (*left.values(), *right.values())))
    ok = complete and count == 0
    print(f"DRR18 FRONT NATIVE unchanged={str(ok).lower()} "
          f"differing_frames={count} samples={len(right)}/{len(expected)}")
    return ok


def rests(out):
    for scale in ("1x", "3x"):
        rows = []
        for take in ("rest_front", "rest_back"):
            row = []
            for side in SIDES:
                with Image.open(out / side / take / f"{take}_{scale}.png") as source:
                    row.append(source.convert("RGB"))
            rows.append(row)
        widths = [max(image.width for image in column) for column in zip(*rows)]
        heights = [max(image.height for image in row) for row in rows]
        sheet = Image.new("RGB", (sum(widths), sum(heights)))
        for y, row in zip((0, heights[0]), rows):
            for x, image in zip((0, widths[0]), row):
                sheet.paste(image, (x, y))
        target = out / f"rests_{scale}_front_top_rear_bottom.png"
        sheet.save(target)
        print(f"DRR18 REST SHEET {target}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", choices=("parity", "rests"))
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    {"parity": parity, "rests": rests}[args.step](args.output)
