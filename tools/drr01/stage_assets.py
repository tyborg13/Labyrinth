#!/usr/bin/env python3
"""Stage the reviewed source closure; complete the rest records after native baking."""
import argparse
import hashlib
import json
import math
import re
import shutil
import subprocess
import sys
from pathlib import Path

from PIL import Image

from build_case import VIEWS, write_json
from process_sources import CASE, ROOT, SHOWCASE

sys.path.insert(0, str(ROOT / "tools"))
from pixel_density import metrics, strength

UNIT = Path("assets/units/iskaldra_cutout")
DENSITY = ROOT / "spec/assets/board_pixel_density"
PINS = ROOT / "tests/approved_asset_pins.json"
REST_LAYOUT = re.compile(r'("rest_source_sha256": ")[0-9a-f]+(")')


def run(tool, *args):
    subprocess.run([sys.executable, str(ROOT / "tools" / tool), *map(str, args)],
                   cwd=ROOT, check=True)


def read_json(path):
    return json.loads(path.read_text())


def put_iskaldra_profile(path, anchors, heights):
    vector = lambda xy: "Vector2(" + ", ".join(str(float(v)) for v in xy) + ")"
    profile = '{"front": %s, "rear": %s, "height": %s}' % (
        vector(anchors[0]), vector(anchors[1]), vector(heights))
    text = path.read_text()
    changed, count = re.subn(r'(?m)^(\t"iskaldra": )\{("front": [^\n]*?"height": Vector2\([^)]*\))([^\n]*)\}(,)$',
                             lambda match: match[1] + profile[:-1] + match[3] + "}" + match[4], text)
    if count != 1:
        raise ValueError("Expected one Iskaldra registration profile")
    path.write_text(changed)


def set_action_bounds(path, audit):
    rectangles = [clip["bounds_from_root"] for view in audit.values() for clip in view.values()]
    half_width = math.ceil(max(max(abs(rect[0]), abs(rect[2])) for rect in rectangles))
    top = math.floor(min(rect[1] for rect in rectangles))
    bottom = math.ceil(max(rect[3] for rect in rectangles))
    bounds = f"Rect2({-half_width}.0, {top}.0, {2 * half_width}.0, {bottom-top}.0)"
    text, count = re.subn(r'(?m)^(\t"iskaldra": )Rect2\([^\n]+\)(,)$',
                         lambda match: match[1] + bounds + match[2], path.read_text())
    if count != 1:
        raise ValueError("Expected one Iskaldra action envelope")
    path.write_text(text)


def stage():
    density_file = DENSITY / "registry.json"
    density = read_json(density_file)
    record = next(row for row in density["entries"] if row["id"] == "iskaldra")
    paths = []
    anchors, heights = [], []
    for view in VIEWS:
        layout = read_json(CASE / "layouts" / f"{view}.json")
        for part in layout["parts"] + layout["joint_meshes"]:
            part["file"] = part["file"].removeprefix("assets/")
        for part in layout["parts"]:
            relative = UNIT / part["file"]
            shutil.copyfile(CASE / "assets" / part["file"], ROOT / relative)
            paths.append(str(relative))
        rest = UNIT / view / "rest.png"
        untouched = CASE / "assets" / view / "rest.png"
        shutil.copyfile(untouched, DENSITY / "sources" / rest)
        layout["rest_source"] = str(Path(view) / "rest.png")
        layout["rest_source_sha256"] = hashlib.sha256((ROOT / rest).read_bytes()).hexdigest()
        write_json(ROOT / UNIT / f"{view}.json", layout)
        with Image.open(untouched) as image:
            orphan = metrics(image)["orphan_share"]
            top = image.getbbox()[1]
        density_strength = strength(orphan)
        grid = round(density_strength / record["r"], 2)
        record["facings"][view] = {"measurement_path": str(rest), "orphan_share": orphan,
                                    "t": density_strength, "grid": grid,
                                    "mode": "regrid" if grid >= 1.2 else "clean"}
        root = layout["joints"]["root"]["position"]
        anchors.append(root)
        heights.append(round(root[1] - top, 3))
    if sorted(paths) != sorted(record["paths"]):
        raise ValueError("Case closure differs from the approved Iskaldra part inventory")
    write_json(density_file, density)
    run("process_board_density.py", "--adopt", *sorted(paths), "--force-adopt", "--only", "iskaldra")
    run("process_board_density.py", "--only", "iskaldra")
    put_iskaldra_profile(ROOT / "scripts/actor_presentation.gd", anchors, heights)
    shutil.copyfile(CASE / "motion.gd", ROOT / "scripts/iskaldra_cutout/motion.gd")
    fronts = read_json(SHOWCASE)
    fx_path = ROOT / "data/dragon_body_fx.json"
    fx_text = fx_path.read_text()
    old_glow = read_json(fx_path)["dragons"]["iskaldra"]["glow"]
    new_glow = fronts["dragons"]["iskaldra"]["key_override"]
    span = re.search(r'(?ms)^(  "iskaldra": \{.*?)(?=^  "tharokh")', fx_text)
    isolate = span[1]
    for name in new_glow:
        token = rf'("{name}": )\[[^\]]+\]' if isinstance(old_glow[name], list) else rf'("{name}": )[0-9.]+'
        isolate, count = re.subn(token, lambda match: match[1] + json.dumps(new_glow[name]), isolate, count=1)
        if count != 1:
            raise ValueError("Iskaldra glow field missing: " + name)
    fx_path.write_text(fx_text[:span.start()] + isolate + fx_text[span.end():])
    repin(include_rests=False)


def install_rests(manifest):
    result = read_json(manifest)
    if not result.get("ok"):
        raise ValueError("Candidate rest images have no successful native probe manifest")
    images = {Path(image["path"]).name: Path(image["path"]) for image in result["images"]}
    bakes = {view: images[f"{view}_native_rest.png"] for view in VIEWS}
    for view, bake in bakes.items():
        rest = ROOT / UNIT / view / "rest.png"
        shutil.copyfile(bake, rest)
        path = ROOT / UNIT / f"{view}.json"
        fingerprint = hashlib.sha256(rest.read_bytes()).hexdigest()
        path.write_text(REST_LAYOUT.sub(lambda match: match[1] + fingerprint + match[2],
                                        path.read_text(), count=1))
    print("DRR01 NATIVE RESTS INSTALLED")


def repin(include_rests):
    manifest = read_json(PINS)
    for name in manifest["files"]:
        path = Path(name)
        if not path.is_relative_to(UNIT) or path.name == "rest.png" and not include_rests:
            continue
        data = (ROOT / path).read_bytes()
        before = manifest["files"][name]
        after = hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()
        if before != after:
            print(f"DRR01 ISKALDRA PIN {name} {before} -> {after}")
        manifest["files"][name] = after
        if path.suffix == ".png" and name in manifest["images"]:
            with Image.open(ROOT / path) as image:
                manifest["images"][name].update(size=list(image.size),
                                                     alpha_bounds=list(image.convert("RGBA").getbbox() or ()))
    for view in VIEWS:
        layout = read_json(ROOT / UNIT / f"{view}.json")
        manifest["registration"]["iskaldra"][view] = layout["joints"]["root"]["position"]
    manifest["registration"]["iskaldra"]["height"] = [
        round(manifest["registration"]["iskaldra"][view][1] -
              Image.open(ROOT / UNIT / view / "rest.png").getbbox()[1], 6) for view in VIEWS
    ]
    write_json(PINS, manifest)
    print("DRR01 ISKALDRA ASSET PINS UPDATED")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", choices=("stage", "install-rests", "repin", "register-bounds"))
    parser.add_argument("--manifest", type=Path)
    args = parser.parse_args()
    if args.step == "stage":
        stage()
    elif args.step == "install-rests":
        install_rests(args.manifest)
    elif args.step == "register-bounds":
        set_action_bounds(ROOT / "scripts/actor_presentation.gd", read_json(args.manifest))
    else:
        repin(include_rests=True)
