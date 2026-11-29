#!/usr/bin/env python3
"""Write matching 3×3 neighbourhood crops with a PNG-only footprint line."""
import argparse
import json
from math import ceil, floor
from pathlib import Path
import shutil

from PIL import Image, ImageDraw

OUTLINE = "#e8c84a"
SCALE_FACTORS = (1, 3)
SIZE = (1920, 1080)


def pack(output):
    take = json.loads((output / "take.json").read_text())
    manifest = json.loads((output / "manifest.json").read_text())
    if not manifest["ok"]:
        raise ValueError("native rest contract failed")
    images = {Path(row["path"]).name: Path(row["path"]) for row in manifest["images"]}
    corners = take["neighbourhood"]
    xs, ys = zip(*corners)
    bounds = [row["paint"] for row in take["stills"].values()]
    left = max(0, floor(min(min(xs), *(b[0] for b in bounds))))
    top = max(0, floor(min(min(ys), *(b[1] for b in bounds))))
    right = min(SIZE[0], ceil(max(max(xs), *(b[2] for b in bounds))) + 1)
    bottom = min(SIZE[1], ceil(max(max(ys), *(b[3] for b in bounds))) + 1)
    trial_label = "B" if take["option_b_pass"] else "B_FAIL"
    for key, row in take["stills"].items():
        label = key.replace("B_", f"{trial_label}_", 1) if key.startswith("B_") else key
        path = images[row["name"]]
        with Image.open(path) as original:
            if original.size != SIZE:
                raise ValueError(f"{path}: expected a full 1920×1080 frame")
            shutil.copyfile(path, output / f"{label}_1920x1080.png")
            crop = original.crop((left, top, right, bottom)).convert("RGB")
        for factor in SCALE_FACTORS:
            image = crop.resize((crop.width * factor, crop.height * factor), Image.Resampling.NEAREST)
            line = [(round((x - left) * factor), round((y - top) * factor)) for x, y in take["diamond"]]
            ImageDraw.Draw(image).line(line + line[:1], fill=OUTLINE, width=1)
            image.save(output / f"{label}_{factor}x.png")
    for view in ("front", "rear"):
        for factor in SCALE_FACTORS:
            production_path = output / f"A_{view}_{factor}x.png"
            trial_path = output / f"{trial_label}_{view}_{factor}x.png"
            with Image.open(production_path) as production, Image.open(trial_path) as trial:
                comparison = Image.new("RGB", (production.width + trial.width, production.height))
                comparison.paste(production, (0, 0))
                comparison.paste(trial, (production.width, 0))
                comparison.save(output / f"{view}_A_left_{trial_label}_right_{factor}x.png")
    verdict = "PASS" if take["option_b_pass"] else "FAIL"
    print(f"DRR05 STILL PACK rows=4 crop=({left},{top},{right},{bottom}) option_B={verdict}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    pack(parser.parse_args().output)
