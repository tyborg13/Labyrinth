"""Assemble the four requested witnesses at the renderer's native scale times three."""
from pathlib import Path
import argparse
import sys

from PIL import Image

from adopt import ROOT, read, write

sys.path.insert(0, str(ROOT / "tools/drr13"))
from finalize import bend, combine

CONTACT = {"idle": 0.5, "walk": 0.34, "dive": 0.42, "gale": 0.50, "pull": 0.50,
           "guard": 0.30, "roar": 0.27, "hit": 0.15, "death": 0.65}
SIDES = ("release", "branch")
CROP_PADDING = 8
CROP_SCALE = 3
# Front renderer sweep at 60 Hz, including first and last samples.
FRONT_CLIP_SAMPLES = {"rest": 1, "idle": 121, "walk": 43, "dive": 49,
                      "gale": 61, "pull": 61, "guard": 30, "roar": 115,
                      "hit": 23, "death": 40}


def clips(render):
    manifest = read(render / "render_manifest.json")
    if manifest["errors"]:
        raise ValueError("Editable render failed")
    output = render / "rear-contact-sheets"
    output.mkdir(exist_ok=True)
    index = {}
    for clip in manifest["clips"]:
        if clip["facing"] != "rear":
            continue
        poses = clip["poses"]
        action = clip["clip"]
        targets = {"preparation": poses[0], "contact": min(poses, key=lambda row: abs(row["phase"] - CONTACT[action])),
                   "recovery": poses[-1], "deepest": max(poses, key=bend)}
        cells = [Image.open(render / clip["folder"] / f"pose_{row['frame']:04d}.png").convert("RGBA")
                 for row in targets.values()]
        boxes = [cell.getbbox() for cell in cells]
        bounds = tuple(min(box[i] for box in boxes) - CROP_PADDING if i < 2
                       else max(box[i] for box in boxes) + CROP_PADDING for i in range(4))
        size = ((bounds[2] - bounds[0]) * CROP_SCALE, (bounds[3] - bounds[1]) * CROP_SCALE)
        combine([cell.crop(bounds).resize(size, Image.Resampling.NEAREST) for cell in cells], 4).save(output / f"{action}_3x.png")
        index[action] = {label: {"frame": row["frame"], "phase": row["phase"]} for label, row in targets.items()}
    write(output / "index.json", index)
    print(f"DRR16 REAR CONTACT SHEETS clips={len(index)} path={output}")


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
    print(f"DRR16 FRONT NATIVE unchanged={str(ok).lower()} "
          f"differing_frames={count} samples={len(right)}/{len(expected)}")
    return ok


def rests(out):
    for scale in ("1x", "3x"):
        cells = []
        for take in ("rest_front", "rest_back"):
            for side in SIDES:
                with Image.open(out / side / take / f"{take}_{scale}.png") as source:
                    cells.append(source.convert("RGBA"))
        target = out / f"rests_{scale}_front_top_rear_bottom.png"
        combine(cells, 2).save(target)
        print(f"DRR16 REST SHEET {target}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", choices=("parity", "rests", "clips"))
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    {"parity": parity, "rests": rests, "clips": clips}[args.step](args.output)
