#!/usr/bin/env python3
"""Build the lineup paintings and their production FX source texels."""
import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageColor


HERE = Path(__file__).resolve().parent
REFERENCE = Path("/Users/borgerding/workspace/Labyrinth/output/drg09/nofang_fight_size.png")
REFERENCE_ORDER = ("iskaldra", "zekarion", "vyraketh", "tharokh", "noctyrax")
REFERENCE_ORIGIN = (16, 484)
REFERENCE_STEP_X = 434
BODY_ALPHA = 0.8


def keyed_painting(root, spec, raw_side):
    with Image.open(root / spec["approved_raw"]) as raw:
        canvas = raw.convert("RGB")
    if canvas.size != (raw_side, raw_side):
        raise ValueError(f"Unexpected raw dimensions for {spec['approved_raw']}: {canvas.size}")
    if spec["edit"]:
        with Image.open(root / spec["edit"]) as edit:
            if edit.size != canvas.size:
                raise ValueError(f"Edit does not match raw dimensions: {spec['edit']}")
            box = spec["box"]
            canvas.paste(edit.convert("RGB").crop(box), tuple(box[:2]))
    # mock3_reference.py key(): subtract green excess, with the same despill.
    rgb = np.array(canvas, dtype=float)
    red, green, blue = rgb.transpose(2, 0, 1)
    rb_max = np.maximum(red, blue)
    alpha = np.clip(1 - (green - rb_max - 30) / 90, 0, 1)
    rgb[..., 1] = np.where(alpha < 1, np.minimum(green, rb_max), green)
    return np.dstack((rgb * alpha[..., None], alpha))


def box_filter(premultiplied, side):
    return np.stack(
        [
            np.asarray(Image.fromarray(channel.astype(np.float32)).resize((side, side), Image.Resampling.BOX))
            for channel in premultiplied.transpose(2, 0, 1)
        ],
        axis=-1,
    )


def save_rgba(premultiplied, path):
    alpha = premultiplied[..., 3:]
    color = np.zeros_like(premultiplied[..., :3])
    np.divide(premultiplied[..., :3], alpha, out=color, where=alpha > 0)
    rgba = np.rint(np.clip(np.concatenate((color, alpha * 255), axis=-1), 0, 255)).astype(np.uint8)
    Image.fromarray(rgba).save(path)
    return rgba


def compare(dragon, cell, reference, background, side):
    if dragon not in REFERENCE_ORDER:
        return None
    x = REFERENCE_ORIGIN[0] + REFERENCE_ORDER.index(dragon) * REFERENCE_STEP_X
    y = REFERENCE_ORIGIN[1]
    alpha = cell[..., 3:4].astype(float) / 255
    composed = np.rint(cell[..., :3] * alpha + background * (1 - alpha))
    approved = reference[y : y + side, x : x + side]
    body = alpha[..., 0] > BODY_ALPHA
    return {
        "after_rect": [x, y, side, side],
        "compared_body_pixels": int(body.sum()),
        "mean_absolute_rgb": float(np.abs(composed[body] - approved[body]).mean()),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    config = json.loads((HERE / "fronts.json").read_text())
    root = Path(config["imagegen_root"])
    side = config["cell"]
    scale = config["screen_px_per_art_px"]
    if side % scale:
        raise ValueError("The painted cell must contain an integer number of art pixels.")
    art_side = side // scale
    raw_side = art_side * config["raw_px_per_art_px"]
    background = np.asarray(ImageColor.getrgb(config["background"]))
    with Image.open(REFERENCE) as sheet:
        reference = np.asarray(sheet.convert("RGB"))
    output = args.output.resolve()
    if not output.is_relative_to(HERE / "captures"):
        parser.error("output must be inside showcase/captures")
    cells = output / "cells"
    cells.mkdir(parents=True, exist_ok=True)
    report = {}
    for dragon in config["order"]:
        paint = keyed_painting(root, config["dragons"][dragon], raw_side)
        cell = save_rgba(box_filter(paint, side), cells / f"{dragon}.png")
        save_rgba(box_filter(paint, art_side), cells / f"{dragon}-art.png")
        entry = compare(dragon, cell, reference, background, side)
        report[dragon] = entry
        result = f"{entry['mean_absolute_rgb']:.6f} mean absolute RGB" if entry else "raw only"
        print(f"DFX-03 SHOWCASE PAINT {dragon}: {result}")
    path = output / "painting_comparison.json"
    path.write_text(json.dumps(report, indent=2) + "\n")
    print(path)


if __name__ == "__main__":
    main()
