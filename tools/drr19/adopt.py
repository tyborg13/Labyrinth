#!/usr/bin/env python3
"""Replay the director's Vyraketh rear through the gate and stage its production rig."""

import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
BASE = ROOT / "experiments/cutouts/vyraketh/v04"
CASE = BASE.with_name("v05")
UNIT = ROOT / "assets/units/vyraketh_cutout"
JOB = ROOT / "spec/art_identity/adoptions/vyraketh/rear"
REFERENCE = HERE / "ref"
OUT = HERE / "sheets"
LAYOUT = CASE / "layouts/rear.json"
SOURCE = CASE / "source/rear_drr19_registered.png"
KEEP_IMPORT = '[remap]\n\nimporter="keep"\n'
RAW_SHA = "7aa935c9bf3be84ba72d262588cd00c8dbabc7754f82eb4ea6bac2a8abeec71d"
RAW_PIXELS = "44e9a07676007f99d8c6b54196253c738cb659738f33579d435905cabb85c745"
TONE_SHA = "84a914c863cd1406c4cb303adca3c80454484c78c4cd042f20cc6bf46fece576"
TONED_PIXELS = "cb31d38f249d7ddead67d228d38f7e8b4205de7bfb26f53d97b7ab6f2a827108"
PROCESSED_PIXELS = "7163c9ace5041b6c8e500bd381073c601d1aadd0dfa1e8b1c5ff3d2d3b957e26"

sys.path.insert(0, str(ROOT / "tools"))
from art_identity_gate import adoption_version, pixel_digest, raw_steps_image, rgba


def read(path):
    return json.loads(path.read_text())


def write(path, value):
    path.write_text(json.dumps(value, indent=2) + "\n")


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def copy(source, dest):
    if source.resolve() != dest.resolve():
        shutil.copyfile(source, dest)


def gate(*args):
    subprocess.run([sys.executable, "tools/art_identity_gate.py", *map(str, args)],
                   cwd=ROOT, check=True)


def process(raw, tone):
    inputs = JOB / "raw_inputs"
    inputs.mkdir(parents=True, exist_ok=True)
    for path in sorted(REFERENCE.iterdir()):
        if path.is_file() and path.name != ".gdignore":
            copy(path, inputs / path.name)
    copy(raw, inputs / "rear.png")
    copy(tone, inputs / "tone.json")
    copy(HERE / "source.md", JOB / "source.md")

    def binding(name):
        return {"path": f"raw_inputs/{name}", "sha256": digest(inputs / name)}

    raw_binding, tone_binding = binding("rear.png"), binding("tone.json")
    approved = raw_binding["sha256"] == RAW_SHA and tone_binding["sha256"] == TONE_SHA
    if approved and pixel_digest(rgba(raw)) != RAW_PIXELS:
        raise ValueError("Protected raw pixel digest disagrees")
    kit = read(REFERENCE / "rear_kit_temp.json")
    kit.update(view="creature_rear", receipt_sha256=digest(JOB / "source.md"), raw_steps=[{
        "kind": "tone_region", "parameters": {"space": "CIE Lab"},
        "inputs": {"raw": raw_binding, "config": tone_binding},
    }])
    kit_path = JOB / "kit.json"
    toned = pixel_digest(raw_steps_image(kit, kit_path, record=True))
    print(f"DRR19 TONE pixel_sha256={toned} {'MATCH' if toned == TONED_PIXELS else 'DIFF'}", flush=True)
    if approved and toned != TONED_PIXELS:
        raise ValueError("The protected raw and tone files did not reproduce the director's tone step")
    kit["kit_version"] = adoption_version(kit)
    write(kit_path, kit)
    gate("process", "--kit", kit_path, "--out", JOB / "processed.png")
    result = read(JOB / "processed.json")
    pixels = result["pixel_sha256"]
    print(f"DRR19 PROCESS pixel_sha256={pixels} {'MATCH' if pixels == PROCESSED_PIXELS else 'DIFF'}", flush=True)
    gate("check", "--kit", kit_path)
    return rgba(JOB / "processed.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("raw", type=Path)
    parser.add_argument("--tone", type=Path, default=REFERENCE / "tone_t4.json")
    parser.add_argument("--registration", type=Path, default=HERE / "registration.json")
    parser.add_argument("--process-only", action="store_true")
    args = parser.parse_args()
    plate = process(args.raw, args.tone)
    if args.process_only:
        return 0
    from register import build
    from stage import stage
    from proof import run
    build(plate, read(args.registration))
    stage()
    return run()


if __name__ == "__main__":
    raise SystemExit(main())
