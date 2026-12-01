#!/usr/bin/env python3
"""Validate matched image receipts and assemble unscaled comparison sheets."""
import argparse
import hashlib
import json
from pathlib import Path

from PIL import Image

FOOT_RADIUS = 30
FOOT_ZOOM = 4
FOOT_COLUMNS = 4

SIZE = (1920, 1080)
VIEWS = ("front_l", "front_r", "rear_l", "rear_r")
FRAMES = ("rest.png", "razor_dive.png", *(f"walk_{index:02d}.png" for index in range(1, 9)))
REFERENCE = ("rest.png",)
REFERENCES = ("noctyrax", "zekarion")
# Kept from the DRR-17 board witness contract.
FIGHT_REGION = {"rect": [700, 290, 650, 280], "min_luma_range": 12, "min_luma_stdev": 2}


def read(path):
    return json.loads(path.read_text())


def contracts(out):
    for name, frames in (("vaeloryx", FRAMES), ("reference", REFERENCE)):
        contract = {
            "min_images": len(frames),
            "expected_sizes": ["1920x1080"],
            "required_images": [
                {"pattern": frame, "width": SIZE[0], "height": SIZE[1], "regions": [FIGHT_REGION]}
                for frame in frames
            ],
        }
        (out / "contracts" / f"{name}.json").write_text(json.dumps(contract, indent=2) + "\n")


def witness(out, label, dragon, view, frames, dry_run):
    receipt = read(out / f"{label}.json")
    if (receipt["dragon"], receipt["view"]) != (dragon, view) or set(receipt["images"]) != set(frames):
        raise ValueError(f"{label} has an incomplete capture receipt")
    if any(tuple(receipt["images"][frame]) != SIZE for frame in frames):
        raise ValueError(f"{label} has incorrectly sized frames")
    if dry_run:
        return receipt, {}
    manifest = read(out / f"{label}-manifest.json")
    paths = [Path(frame["path"]) for frame in manifest["images"]]
    if not manifest["ok"] or len(paths) != len(frames) or {path.name for path in paths} != set(frames):
        raise ValueError(f"{label} has an incomplete visual-probe manifest")
    local = out / label
    local.mkdir()
    for source in paths:
        protected_png = source.read_bytes()
        with Image.open(source) as image:
            if image.size != SIZE:
                raise ValueError(f"{source} is not a 1920x1080 image")
            pixels = hashlib.sha256(image.convert("RGBA").tobytes()).hexdigest()
        target = local / source.name
        target.write_bytes(protected_png)
        print(f"DRR22 IMAGE {label}/{source.name} {SIZE[0]}x{SIZE[1]} "
              f"png_sha256={hashlib.sha256(protected_png).hexdigest()} pixel_sha256={pixels}")
    return receipt, {frame: local / frame for frame in frames}


def sheet(out, name, sources, frames):
    result = Image.new("RGB", (SIZE[0] * len(sources), SIZE[1] * len(frames)))
    for column, source in enumerate(sources):
        for row, filename in enumerate(frames):
            with Image.open(source[filename]) as image:
                result.paste(image, (SIZE[0] * column, SIZE[1] * row))
    path = out / (name + ".png")
    result.save(path)
    print(f"DRR22 SHEET {path}")


def foot_strip(out, view, receipt, images, dry_run):
    samples = receipt["rear_walk_foot"]
    frames = FRAMES[2:]
    if len(samples) != len(frames):
        raise ValueError(f"{view} does not have a foot landmark for each walk frame")
    width = 2 * FOOT_RADIUS
    cell = width * FOOT_ZOOM
    result = None if dry_run else Image.new("RGB", (cell * FOOT_COLUMNS, cell * 2))
    for index, (frame, sample) in enumerate(zip(frames, samples)):
        x, y = (round(value) for value in sample["center"])
        if not (FOOT_RADIUS <= x <= SIZE[0] - FOOT_RADIUS and FOOT_RADIUS <= y <= SIZE[1] - FOOT_RADIUS):
            raise ValueError(f"{view}/{frame} has a clipped foot crop")
        if result is not None:
            with Image.open(images[frame]) as shot:
                foot = shot.crop((x - FOOT_RADIUS, y - FOOT_RADIUS, x + FOOT_RADIUS, y + FOOT_RADIUS))
                result.paste(foot.resize((cell, cell), Image.Resampling.NEAREST),
                             ((index % FOOT_COLUMNS) * cell, (index // FOOT_COLUMNS) * cell))
    if result is not None:
        path = out / f"task_{view}_left_hind_walk.png"
        result.save(path)
        print(f"DRR22 FOOT NATIVE WALK view={view} frames={len(frames)} crop={path}")
    else:
        print(f"DRR22 FOOT NATIVE WALK DRY RUN view={view} frames={len(frames)} PASS")


def verify(out, dry_run):
    paired = {}
    for view in VIEWS:
        base, left = witness(out, f"base-{view}", "vaeloryx", view, FRAMES, dry_run)
        task, right = witness(out, f"task-{view}", "vaeloryx", view, FRAMES, dry_run)
        if base["state"] != task["state"] or base["rest"]["hero"] != task["rest"]["hero"]:
            raise ValueError(f"{view} did not use the same combat state")
        paired[view] = left, right
        if view.startswith("rear"):
            foot_strip(out, view, task, right, dry_run)
    references = [witness(out, f"release-{dragon}", dragon, "front_l", REFERENCE, dry_run)[1]
                  for dragon in REFERENCES]
    if not dry_run:
        for view, sources in paired.items():
            sheet(out, f"{view}_base_left_task_right", sources, FRAMES[:2])
            sheet(out, f"{view}_walk_base_left_task_right", sources, FRAMES[2:])
        sheet(out, "release_noctyrax_left_zekarion_right", references, REFERENCE)
    print(f"DRR22 CAPTURE CONTRACT {'DRY RUN ' if dry_run else ''}paired={len(paired)} "
          f"branch_frames={len(FRAMES) * len(paired)} release_frames={len(references)} PASS")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("contracts", "verify"))
    parser.add_argument("out", type=Path)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    if args.command == "contracts":
        contracts(args.out)
    else:
        verify(args.out, args.dry_run)


if __name__ == "__main__":
    main()
