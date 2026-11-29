#!/usr/bin/env python3
"""Extract one fixed-crop nearest-neighbor pose strip per authored front clip."""
import argparse
import math
from pathlib import Path

from PIL import Image

from process_source import read, write

PROOF_PHASES = {"idle": 0.5, "walk": 0.34, "maw": 0.55, "kindle": 0.55, "crownfire": 0.55,
                "cinderfall": 0.55, "roar": 0.27, "hit": 0.15, "death": 0.65}
CROP_PADDING = 8
CROP_SCALE = 3


def bend(pose):
    return sum(abs(math.atan2(transform[1], transform[0]))
               for transform in pose["bones"].values())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("render", type=Path)
    render = parser.parse_args().render
    manifest = read(render / "render_manifest.json")
    if manifest["errors"]:
        raise ValueError("Cannot extract strips from a failed native render")
    output = render / "contact-sheets"
    output.mkdir(exist_ok=True)
    index = {}
    for clip in manifest["clips"]:
        if clip["facing"] != "front":
            continue
        poses = clip["poses"]
        contact = min(poses, key=lambda pose: abs(pose["phase"] - PROOF_PHASES[clip["clip"]]))
        selected = {"preparation": poses[0], "contact": contact, "recovery": poses[-1],
                    "deepest": max(poses, key=bend)}
        cells = [Image.open(render / clip["folder"] / f"pose_{pose['frame']:04d}.png").convert("RGBA")
                 for pose in selected.values()]
        boxes = [cell.getbbox() for cell in cells]
        bounds = tuple((min(box[i] for box in boxes) - CROP_PADDING if i < 2
                        else max(box[i] for box in boxes) + CROP_PADDING) for i in range(4))
        width = (bounds[2] - bounds[0]) * CROP_SCALE
        height = (bounds[3] - bounds[1]) * CROP_SCALE
        sheet = Image.new("RGBA", (width * len(cells), height))
        for column, cell in enumerate(cells):
            enlarged = cell.crop(bounds).resize((width, height), Image.Resampling.NEAREST)
            sheet.paste(enlarged, (column * width, 0))
        sheet.save(output / f"{clip['clip']}_3x.png")
        index[clip["clip"]] = {label: {"frame": pose["frame"], "phase": pose["phase"]}
                               for label, pose in selected.items()}
    write(output / "index.json", index)
    print(f"DRR06 CONTACT SHEETS clips={len(index)} path={output}")


if __name__ == "__main__":
    main()
