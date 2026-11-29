#!/usr/bin/env python3
"""Compose the six validated standing frames without resampling."""
from pathlib import Path
import sys

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "drr01"))
from finalize_fight import images

DRAGONS = ("iskaldra", "tharokh", "noctyrax", "vyraketh", "zekarion", "vaeloryx")
FRAME_SIZE = (1920, 1080)
COLUMNS = 3
ROWS = 2


def main(out):
    width, height = FRAME_SIZE
    sheet = Image.new("RGB", (COLUMNS * width, ROWS * height))
    for index, dragon in enumerate(DRAGONS):
        path = images(out / dragon)["standing.png"]
        with Image.open(path) as shot:
            if shot.size != FRAME_SIZE:
                raise ValueError(f"{path} has unexpected size {shot.size}")
            sheet.paste(shot, (index % COLUMNS * width, index // COLUMNS * height))
    path = out / "standing-contact-sheet.png"
    sheet.save(path)
    print(f"DRR12 NATIVE SHEET {path}")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
