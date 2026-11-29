"""Validate take witnesses and make a separate yellow footprint still."""
import argparse
import math
from pathlib import Path

from PIL import Image, ImageDraw

from measure import gate

CROP_PAD = 8
CROP_ZOOM = 3
OUTLINE = "#FFFF00"
IDLE_FRAMES = 240


def witness(metadata, take):
    expected = take.split("_", 1)[0]
    rows = metadata.get("live_frames", [])
    facing = {"rest_back": "rear", "rest_front": "front", "walk_rear": "rear", "walk_front": "front"}.get(take)
    if (metadata["size"] != [1920, 1080] or metadata["ui_scale"] != 1.0 or not rows
            or any(row["clip"] != expected or len(row["diamond"]) != 4 or "tail" not in row["pose"]
                   or (facing and row["view"] != facing) for row in rows)
            or not metadata["poses"].get("preparation")):
        raise ValueError(f"DRR11 NATIVE {take} lacks its measured Iskaldra witness")
    if take == "idle" and len(rows) != IDLE_FRAMES:
        raise ValueError(f"DRR11 NATIVE idle expected {IDLE_FRAMES} Iskaldra frames, saw {len(rows)}")
    return rows[0]


def crop_rest(folder, take, metadata, first):
    manifest = gate.read_json(folder / "manifest.json")
    source = next(Path(image["path"]) for image in manifest["images"] if Path(image["path"]).name == f"{take}.png")
    polygon = first["diamond"]
    x, y, w, h = metadata["poses"]["preparation"]["rect"]
    xs, ys = zip(*polygon)
    with Image.open(source) as original:
        left = max(0, math.floor(min(x, *xs)) - CROP_PAD)
        top = max(0, math.floor(min(y, *ys)) - CROP_PAD)
        right = min(original.width, math.ceil(max(x + w, *xs)) + CROP_PAD)
        bottom = min(original.height, math.ceil(max(y + h, *ys)) + CROP_PAD)
        crop = original.crop((left, top, right, bottom))
        original.save(folder / f"{take}_1920x1080.png")
    crop.save(folder / f"{take}_1x.png")
    zoom = crop.resize((crop.width * CROP_ZOOM, crop.height * CROP_ZOOM), Image.Resampling.NEAREST)
    zoom.save(folder / f"{take}_3x.png")
    points = [(round((x - left) * CROP_ZOOM), round((y - top) * CROP_ZOOM)) for x, y in polygon]
    ImageDraw.Draw(zoom).polygon(points, outline=OUTLINE, width=1)
    zoom.save(folder / f"{take}_3x_footprint.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("take")
    parser.add_argument("--metadata-only", action="store_true")
    args = parser.parse_args()
    metadata = gate.read_json(args.folder / "take.json")
    first = witness(metadata, args.take)
    if not args.metadata_only and args.take.startswith("rest_"):
        crop_rest(args.folder, args.take, metadata, first)
    print(f"DRR11 TAKE {args.take} iskaldra_frames={len(metadata['live_frames'])} "
          f"{'HEADLESS' if args.metadata_only else 'NATIVE'} PASS")


if __name__ == "__main__":
    main()
