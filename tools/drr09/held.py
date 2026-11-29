#!/usr/bin/env python3
"""Compare fixed held poses and their paint, or native held crops."""
import argparse
import json
import math
from pathlib import Path
import sys

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/drr01"))
from finalize_fight import images


def witness(path):
    return json.loads((path / "take.json").read_text())


def read_paint(project, dragon, view):
    folder = project / f"assets/units/{dragon}_cutout"
    for path in sorted((folder / view).glob("*.png")):
        with Image.open(path) as image:
            yield path.name, np.asarray(image.convert("RGBA"), dtype=np.int16)


def delta(pairs):
    count, total, max_abs = 0, 0, 0
    for a, b in pairs:
        diff = np.abs(a - b)
        count += diff.size
        total += diff.sum()
        max_abs = max(max_abs, int(diff.max()))
    return float(total / count), max_abs


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dragon")
    parser.add_argument("left", type=Path)
    parser.add_argument("right", type=Path)
    parser.add_argument("source", type=Path)
    parser.add_argument("--native", action="store_true")
    args = parser.parse_args()
    a, b = witness(args.left), witness(args.right)
    for key in ("dragon", "held", "initial_run_sha256", "combat_state_sha256"):
        if a[key] != b[key]:
            raise ValueError(f"{args.dragon}: held takes differ in {key}")
    if a["dragon"] != args.dragon:
        raise ValueError(f"Missing {args.dragon} in held take")
    if args.native:
        x, y, width, height = a["poses"]["preparation"]["rect"]
        box = (math.floor(x), math.floor(y), math.ceil(x + width), math.ceil(y + height))
        with Image.open(images(args.left)["held.png"]) as left, Image.open(images(args.right)["held.png"]) as right:
            pixels = [(np.asarray(frame.crop(box).convert("RGB"), dtype=np.int16))
                      for frame in (left, right)]
        mean, maximum = delta([pixels])
    else:
        view = a["held"]["view"]
        left, right = [dict(read_paint(project, args.dragon, view)) for project in (args.source, ROOT)]
        if not left or left.keys() != right.keys():
            raise ValueError(f"{args.dragon}: held paint inventory differs")
        # Exact inputs and submitted bone matrices are the headless witness.
        mean, maximum = delta((data, right[name]) for name, data in left.items())
    print(f"DRR09 HELD {args.dragon} mean_abs={mean:.6f} max_abs={maximum} "
          f"mode={'native_crop' if args.native else 'paint_and_pose'}")
    return int(maximum != 0)


if __name__ == "__main__":
    raise SystemExit(main())
