#!/usr/bin/env python3
"""Bind the encounter and assemble native front parity, rest, and clip proof."""
import argparse
from pathlib import Path
import sys

from PIL import Image

from build import ROOT, read, write

sys.path.insert(0, str(ROOT / "tools/drr01"))
from finalize_fight import extract_fixture, images
sys.path.insert(0, str(ROOT / "tools/drr02"))
from case_contacts import CROP_PADDING, CROP_SCALE, PROOF_PHASES, bend

SIDES = ("release", "branch")


def fixture(out):
    log = out / "fixture.log"
    if not read(out / "fixture.json")["verified"]:
        raise ValueError("Capture requires a verified encounter")
    try:
        save_dir = extract_fixture(log)
    except ValueError:
        # Older wrappers capture verifier stdout inside their manifest runner.
        import json
        prefix = "INSPECTION_FIXTURE_RESULT "
        row = next(json.loads(line[len(prefix):]) for line in log.read_text().splitlines() if line.startswith(prefix))
        if not row["ok"] or row["current_depth"] != 8:
            raise ValueError("Expected depth-8 Tharokh encounter")
        save_dir = Path(row["save_path"]).parent
    print(save_dir)


def parity(out):
    left, right = (read(out / side / "front-parity/pixels.json") for side in SIDES)
    different = sum(left.get(key) != right.get(key) for key in left.keys() | right.keys())
    print(f"DRR13 FRONT NATIVE unchanged={str(not different).lower()} differing_frames={different} samples={len(left)}")
    if different or not left:
        raise ValueError("The direct and reflected front pixels must match drr-12")


def combine(cells, columns):
    rows = (len(cells) + columns - 1) // columns
    widths = [max(im.width for im in cells[i::columns]) for i in range(columns)]
    heights = [max(im.height for im in cells[i*columns:(i+1)*columns]) for i in range(rows)]
    sheet = Image.new("RGBA", (sum(widths), sum(heights)))
    for i, cell in enumerate(cells):
        row, column = divmod(i, columns)
        sheet.paste(cell, (sum(widths[:column]), sum(heights[:row])))
    return sheet


def rests(out):
    for scale in ("1x", "3x"):
        cells = [Image.open(out / side / take / f"{take}_{scale}.png").convert("RGBA")
                 for take in ("rest_front", "rest_back") for side in SIDES]
        target = out / f"rests_{scale}_front_top_rear_bottom.png"
        combine(cells, 2).save(target)
        print(f"DRR13 REST SHEET {target}")


def clips(out):
    render = out / "editable-reel"
    manifest = read(render / "render_manifest.json")
    if manifest["errors"]:
        raise ValueError("Cannot extract strips from a failed native render")
    output = render / "rear-contact-sheets"
    output.mkdir(exist_ok=True)
    index = {}
    for clip in manifest["clips"]:
        if clip["facing"] != "rear":
            continue
        poses = clip["poses"]
        action = clip["clip"]
        selected = {"preparation": poses[0],
                    "contact": min(poses, key=lambda pose: abs(pose["phase"] - PROOF_PHASES[action])),
                    "recovery": poses[-1], "deepest": max(poses, key=bend)}
        cells = [Image.open(render / clip["folder"] / f"pose_{pose['frame']:04d}.png").convert("RGBA")
                 for pose in selected.values()]
        boxes = [cell.getbbox() for cell in cells]
        bounds = tuple(min(box[i] for box in boxes) - CROP_PADDING if i < 2
                       else max(box[i] for box in boxes) + CROP_PADDING for i in range(4))
        size = ((bounds[2]-bounds[0])*CROP_SCALE, (bounds[3]-bounds[1])*CROP_SCALE)
        sheet = combine([cell.crop(bounds).resize(size, Image.Resampling.NEAREST) for cell in cells], 4)
        sheet.save(output / f"{action}_3x.png")
        index[action] = {label: {"frame": pose["frame"], "phase": pose["phase"]}
                         for label, pose in selected.items()}
    write(output / "index.json", index)
    print(f"DRR13 REAR CONTACT SHEETS clips={len(index)} path={output}")


def size_feedback(out):
    names = ("rest_front", "rest_back")
    if all((out / name / "take.json").is_file() for name in names):
        left, right = (read(out / name / "take.json") for name in names)
        if any(left[key] != right[key] for key in ("initial_run_sha256", "camera")):
            raise ValueError("Size stills must share the verified encounter and camera")
        cells = []
        for name in names:
            path = images(out / name)[name + ".png"]
            with Image.open(path) as source:
                if source.size != (1920, 1080):
                    raise ValueError(f"Unexpected board size in {path}")
                cells.append(source.convert("RGB"))
        sheet = out / "tharokh_front_left_rear_right.png"
        combine(cells, 2).save(sheet)
        print(f"DRR13 SIZE STILL {sheet}")
    for name in ("turn", "claw"):
        if (out / name / "take.json").exists():
            movie = out / name / "capture.avi"
            if not movie.is_file():
                raise ValueError(f"Missing MovieWriter capture {movie}")
            print(f"DRR13 SIZE CLIP {movie}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", choices=("fixture", "parity", "rests", "clips", "size-feedback"))
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    {"fixture": fixture, "parity": parity, "rests": rests, "clips": clips, "size-feedback": size_feedback}[args.step](args.output)
