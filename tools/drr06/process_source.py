#!/usr/bin/env python3
"""Replay the director's approved composite through the board-art gate."""
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CASE = ROOT / "experiments/cutouts/vyraketh/v04"
JOB = ROOT / "spec/art_identity/adoptions/vyraketh/front"
SHOWCASE = ROOT / "tools/dfx03/showcase/fronts.json"


def read(path):
    return json.loads(path.read_text())


def write(path, data):
    path.write_text(json.dumps(data, indent=2) + "\n")


def gate(*args):
    subprocess.run([sys.executable, str(ROOT / "tools/art_identity_gate.py"), *map(str, args)],
                   cwd=ROOT, check=True)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    approved = read(SHOWCASE)
    front = approved["dragons"]["vyraketh"]
    inputs = {}
    for key, field in (("raw", "approved_raw"), ("edit", "edit")):
        source = Path(approved["imagegen_root"]) / front[field]
        target = JOB / "raw_inputs" / source.name
        target.parent.mkdir(parents=True, exist_ok=True)
        if not target.exists():
            shutil.copyfile(source, target)
        if digest(source) != digest(target):
            raise ValueError(f"Retained raw differs from approved input: {source}")
        inputs[key] = {"path": str(target.relative_to(JOB)), "sha256": digest(target)}
    kit = read(JOB.parents[1] / "iskaldra/front/kit.json")
    kit.update(id="vyraketh", job_id="id-vyraketh-creature_front", K=4, target_h=160,
               receipt_sha256=digest(JOB / "source.md"),
               reference_note="Active canon for the sheet only. Owner supplied both protected raw paintings.",
               raw_steps=[{"kind": "composite_region", "inputs": inputs,
                           "parameters": {"box": front["box"], "resample": "LANCZOS"}}])
    kit_path = JOB / "kit.pending.json"
    write(kit_path, kit)
    gate("record-steps", "--kit", kit_path)
    kit = read(kit_path)
    kit["kit_version"] = hashlib.sha256(json.dumps(
        {name: value for name, value in kit.items() if name != "kit_version"},
        sort_keys=True).encode("utf-8")).hexdigest()
    write(kit_path, kit)
    gate("process", "--kit", kit_path, "--out", JOB / "processed.png")
    gate("check", "--kit", kit_path)
    # As in the drr-01 registration, fit the entire painting together once,
    # using nearest-neighbor placement. The sheet supplies the raw-to-art scale.
    record = read(JOB / "processed.json")
    scale = record["k_eff"] / approved["raw_px_per_art_px"]
    image = Image.open(JOB / "processed.png").convert("RGBA")
    bounds = image.getbbox()
    width, height = (round(pixels * scale) for pixels in record["drawn_size"])
    offset = [128 - width // 2, bounds[3] - height]
    canvas = Image.new("RGBA", image.size)
    canvas.paste(image.crop(bounds).resize((width, height), Image.Resampling.NEAREST), tuple(offset))
    canvas.save(CASE / "source/front_drr06_registered.png")
    write(CASE / "source/front_drr06_fit.json", {"raw_pixels_per_art_pixel": approved["raw_px_per_art_px"],
                                            "placement": offset, "size": [width, height]})


if __name__ == "__main__":
    main()
