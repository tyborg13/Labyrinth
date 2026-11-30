"""Require each real frame and assemble the two matched facing sheets."""

import argparse
import hashlib
import json
from pathlib import Path
import shutil

from PIL import Image

SIZE = (1920, 1080)
VIEWS = ("front_l", "front_r", "rear_l", "rear_r")
RESTS = tuple(f"rest_{view}" for view in VIEWS)
WALK = tuple(f"walk_{index:02d}" for index in range(8))
IMAGES = (*RESTS, "claw", *WALK)
SIDES = {"branch": IMAGES, "base": IMAGES, "release": ("rest_front_l",)}


def read(path):
    return json.loads(path.read_text())


def prepare(out):
    for side, names in SIDES.items():
        required = [{"pattern": f"{name}.png", "width": SIZE[0], "height": SIZE[1]}
                    for name in names]
        for row in required:
            row["regions"] = [{"rect": [480, 200, 960, 500],
                               "min_luma_range": 12, "min_luma_stdev": 2}]
        contract = {"min_images": len(names), "expected_sizes": ["1920x1080"], "required_images": required}
        (out / "contracts" / f"{side}.json").write_text(json.dumps(contract, indent=2) + "\n")


def pair_sheets(out):
    sheets = {
        "front": RESTS[:2],
        "rear": (*RESTS[2:], "claw"),
        "walk": WALK,
    }
    for name, frames in sheets.items():
        sheet = Image.new("RGB", (2 * SIZE[0], len(frames) * SIZE[1]))
        for row, frame_name in enumerate(frames):
            for column, side in enumerate(("base", "branch")):
                with Image.open(out / side / f"{frame_name}.png") as frame:
                    sheet.paste(frame, (column * SIZE[0], row * SIZE[1]))
        sheet.save(out / f"{name}-base-left-branch-right.png")


def verify(out, dry):
    receipts = {}
    for side, names in SIDES.items():
        directory = out / side
        receipt = receipts[side] = read(directory / "receipt.json")
        expected = {name: list(SIZE) for name in names}
        if receipt["images"] != expected or receipt["size"] != list(SIZE) \
                or receipt["ui_scale"] != 1.0 or receipt["reduced_motion"]:
            raise ValueError(f"{side} has an incomplete or incompatible capture receipt")
        if dry:
            continue
        manifest = read(directory / "manifest.json")
        if not manifest["ok"]:
            raise ValueError(f"{side} native runner did not validate")
        paths = {Path(row["path"]).stem: Path(row["path"]) for row in manifest["images"]}
        if paths.keys() != expected.keys():
            raise ValueError(f"{side} has the wrong images: {sorted(paths)}")
        for name, source in paths.items():
            with Image.open(source) as frame:
                if frame.size != SIZE:
                    raise ValueError(f"{side}/{name} has size {frame.size}")
            target = directory / f"{name}.png"
            shutil.copyfile(source, target)
            print(f"DRR23 IMAGE {target} sha256={hashlib.sha256(target.read_bytes()).hexdigest()}")
    base, branch = receipts["base"], receipts["branch"]
    for key in ("fixture", "states"):
        if base[key] != branch[key]:
            raise ValueError(f"Matched captures used different {key}")
    if {key: row["state"] for key, row in base["walk"].items()} != {
            key: row["state"] for key, row in branch["walk"].items()}:
        raise ValueError("Walks used different setup states")
    if not dry:
        pair_sheets(out)
    print(f"DRR23 NATIVE CONTRACT {'DRY' if dry else 'NATIVE'} images={sum(map(len, SIDES.values()))} PASS")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("prepare", "verify"))
    parser.add_argument("out", type=Path)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    if args.action == "prepare":
        prepare(args.out)
    else:
        verify(args.out, args.dry_run)
