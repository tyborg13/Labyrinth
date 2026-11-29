#!/usr/bin/env python3
"""Stage a verified Option A result in owned production fields."""
import argparse
import json
from pathlib import Path
import re
import subprocess
import sys

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from actor_profile import profile_row

PRESENTATION = ROOT / "scripts/actor_presentation.gd"
PINS = ROOT / "tests/approved_asset_pins.json"
ADOPTIONS = {"tharokh": "drr02", "noctyrax": "drr04"}
ROOT_POSITION = re.compile(r'("{bone}": \{{\n      "position": \[\n        )[^\n]+,\n        [^\n]+')
BOUNDS = r'("\w+": Rect2\()[^)]+(\),)'


def read(path):
    return json.loads(path.read_text())


def pair(values):
    return ", ".join(f"{value:.6f}" for value in values)


def registration(dragon, source):
    match = profile_row(source, dragon)
    return match, float(match["y"]) - float(match["height"])


def stage(dragon, fit, audit):
    if not fit["pass"]:
        raise ValueError(f"BLOCKER_footprint_{dragon}: refusing to stage a failing fit")
    unit = ROOT / f"assets/units/{dragon}_cutout"
    path = unit / "front.json"
    old_layout = path.read_text()
    root = next(name for name, row in json.loads(old_layout)["joints"].items() if not row["parent"])
    anchor = fit["anchor"]
    layout = re.sub(ROOT_POSITION.pattern.format(bone=root),
                    lambda match: f"{match[1]}{anchor[0]:.6f},\n        {anchor[1]:.6f}", old_layout, count=1)
    if json.loads(layout)["joints"][root]["position"] != anchor:
        raise ValueError(f"{path}: failed to set the root bind position")

    source = PRESENTATION.read_text()
    match, top = registration(dragon, source)
    profile = f"{match[1]}{pair(anchor)}{match['between']}{anchor[1] - top:.6f}"
    source = source[:match.start()] + profile + source[match.end():]
    bounds = ", ".join(map(str, audit["action_bounds"]))
    source, matches = re.subn(BOUNDS.replace(r"\w+", dragon),
                              lambda row: f"{row[1]}{bounds}{row[2]}", source, count=1)
    if matches != 1:
        raise ValueError(f"Could not update {dragon} action bounds")
    contact = fit["capsule"]
    capsule = (f'\t"{dragon}": {{\n'
               f'\t\t"front": {{"from": Vector2({pair(contact["from"])}), '
               f'"to": Vector2({pair(contact["to"])}), "half_width": {contact["half_width"]:.6f}, '
               f'"alpha": {contact["alpha"]}}},\n\t}},\n')
    marker = 'const GROUND_CONTACT: Dictionary = {\n'
    stop = source.index("\n}", source.index(marker))
    prior = re.compile(rf'\t"{dragon}": \{{\n[^\n]+\n\t\}},\n')
    contact_start = source.index(marker) + len(marker)
    contact_source = prior.sub("", source[contact_start:stop + 1])
    source = source[:contact_start] + capsule + contact_source + source[stop + 1:]
    path.write_text(layout)
    PRESENTATION.write_text(source)
    print(f"DRR09 STAGE {dragon} anchor={pair(anchor)} height={anchor[1] - top:.6f} action_bounds={bounds}")


def repin(dragon):
    before = read(PINS)
    command = [sys.executable, str(ROOT / "tools" / ADOPTIONS[dragon] / "stage_assets.py"), "repin"]
    subprocess.run(command, cwd=ROOT, check=True)
    final = read(PINS)
    for section in ("files", "images", "registration"):
        for key in sorted(before[section].keys() | final[section].keys()):
            old, new = before[section].get(key), final[section].get(key)
            if old != new:
                print(f"DRR09 PIN {section} {key} {old!r} -> {new!r}")


def verify_rest(dragon, manifest):
    data = read(manifest)
    paths = [Path(row["path"]) for row in data["images"] if Path(row["path"]).name == "front_native_rest.png"]
    if not data["ok"] or len(paths) != 1:
        raise ValueError(f"{dragon}: missing successful native rest")
    shipped = ROOT / f"assets/units/{dragon}_cutout/front/rest.png"
    with Image.open(paths[0]) as rebake, Image.open(shipped) as baseline:
        if rebake.size != baseline.size or rebake.convert("RGBA").tobytes() != baseline.convert("RGBA").tobytes():
            raise ValueError(f"{dragon}: native rest rebake changed paint")
    print(f"DRR09 REST {dragon} identical_rgba=PASS")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("stage", "repin", "verify-rest"))
    parser.add_argument("dragon", choices=ADOPTIONS)
    parser.add_argument("--fit", type=Path)
    parser.add_argument("--rig", type=Path)
    parser.add_argument("--manifest", type=Path)
    args = parser.parse_args()
    if args.command == "stage":
        stage(args.dragon, read(args.fit), read(args.rig))
    elif args.command == "repin":
        repin(args.dragon)
    else:
        verify_rest(args.dragon, args.manifest)


if __name__ == "__main__":
    main()
