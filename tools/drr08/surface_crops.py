#!/usr/bin/env python3
"""Crop the observed turn-order, pre-battle and Grimoire surfaces at 3×."""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "drr01"))
from finalize_fight import crop, images, read


def main(root):
    for side in ("release", "branch"):
        directory = root / side / "surfaces"
        sources = images(directory)
        bounds = read(sources["fight.png"].with_name("crop_bounds.json"))
        for capture, label in (("fight", "turn_order"), ("pre_battle", "pre_battle"), ("grimoire", "grimoire")):
            source = sources[capture + ".png"]
            (directory / f"{label}_1x.png").write_bytes(source.read_bytes())
            crop(source, bounds[capture]).save(directory / f"{label}_3x.png")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
