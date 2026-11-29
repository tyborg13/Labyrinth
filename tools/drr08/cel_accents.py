#!/usr/bin/env python3
"""Measure the retained production cel bake at the approved front's accents."""
import argparse
from pathlib import Path
import sys

import numpy as np
from PIL import Image

from build_case import UNIT
from process_source import ROOT, read, write

sys.path.insert(0, str(ROOT / "tools"))
from art_identity_gate import to_lab
from cel_look import apply, entry_model, entry_touch, settings, variant_relative, write_variant
from cel_look_inventory import inventory

SEARCH_RADIUS = 2
SHIFT_LIMIT = 12.0


def strongest(image, center, accent):
    x, y = center
    samples = []
    for py in range(max(0, y - SEARCH_RADIUS), min(image.height, y + SEARCH_RADIUS + 1)):
        for px in range(max(0, x - SEARCH_RADIUS), min(image.width, x + SEARCH_RADIUS + 1)):
            red, green, blue, alpha = image.getpixel((px, py))
            if not alpha:
                continue
            score = green + blue - 2 * red if accent == "eye" else red * .2126 + green * .7152 + blue * .0722
            samples.append((score, -(x - px)**2 - (y - py)**2, px, py))
    if not samples:
        raise ValueError(f"No opaque pixels for {accent} near {center}")
    _, _, x, y = max(samples)
    return x, y


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    layout = read(UNIT / "front.json")
    head = next(part for part in layout["parts"] if part["name"] == "head")
    entries, _ = inventory(ROOT)
    entries = {row["path"]: row for row in entries}
    cfg = settings()
    models, receipt = {}, {}
    for part, path, offset, accents in (
        ("rest", UNIT / "front/rest.png", [0, 0], ["eye", "horn_tip", "wing_hole_rim"]),
        ("head", UNIT / head["file"], head["offset"], ["eye", "horn_tip"]),
    ):
        rel = path.relative_to(ROOT).as_posix()
        entry = entries[rel]
        model = entry_model(entry, ROOT, cfg, models)
        source = Image.open(path).convert("RGBA")
        touch, mismatch = entry_touch(entry, cfg, source, model)
        if mismatch:
            raise ValueError(f"Cel touch dimensions changed for {rel}")
        variant = apply(source, model, touch)
        target = args.output / "cel_look_variants" / variant_relative(rel)
        write_variant(source, variant, target)
        baked = Image.open(target).convert("RGBA")
        for accent in accents:
            center = [value - delta for value, delta in zip(layout["landmarks"][accent], offset)]
            pixel = strongest(source, center, accent)
            before = source.getpixel(pixel)[:3]
            after = baked.getpixel(pixel)[:3]
            shift = float(np.linalg.norm(to_lab(np.asarray(before)) - to_lab(np.asarray(after))))
            name = f"{part}_{accent}"
            receipt[name] = {"xy": list(pixel), "orig": before, "cel": after, "deltaE76": shift,
                             "flag": shift > SHIFT_LIMIT, "bake": str(target)}
            print(f"DRR08 CEL accent={name} orig={before} cel={after} shift={shift:.3f}"
                  + (" FLAG>12" if shift > SHIFT_LIMIT else ""))
    write(args.output / "cel_accents.json", receipt)


if __name__ == "__main__":
    main()
