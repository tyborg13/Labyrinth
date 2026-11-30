#!/usr/bin/env python3
"""Replay Zekarion's protected rear through the art gate, editable rig and production staging."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
BASE = ROOT / "experiments/cutouts/zekarion/v03"
CASE = BASE.with_name("v04")
UNIT = ROOT / "assets/units/zekarion_cutout"
JOB = ROOT / "spec/art_identity/adoptions/zekarion/rear"
OUT = ROOT / "output/drr15"
LAYOUT = CASE / "layouts/rear.json"
SOURCE = CASE / "source/rear_drr15_registered.png"
REFERENCE = HERE / "ref"
ART_SCALE = 2.96
FEET = ("claw_far", "claw_near", "foot_far", "foot_near")
CHAINS = {
    "foreleg_far": ("upper_far", "lower_far", "claw_far"),
    "foreleg_near": ("upper_near", "lower_near", "claw_near"),
    "hindleg_far": ("thigh_far", "shin_far", "foot_far"),
    "hindleg_near": ("thigh_near", "shin_near", "foot_near"),
}
PAINT_BONES = {"tail": "tail_base", **{name: chain[0] for name, chain in CHAINS.items()}}
KEEP_IMPORT = '[remap]\n\nimporter="keep"\n'
SOURCE_SIZE = (255, 255)

sys.path.insert(0, str(ROOT / "tools"))
from art_identity_gate import adoption_version, pixel_digest, rgba
from cutout_pipeline.assets import segment, skin_mesh
from cutout_pipeline.cases import fork_case
sys.path.insert(0, str(ROOT / "tools/drr05"))
from footprint import contact, load_parts


def read(path):
    return json.loads(path.read_text())


def write(path, value):
    path.write_text(json.dumps(value, indent=2) + "\n")


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def gate(*args):
    subprocess.run([sys.executable, "tools/art_identity_gate.py", *map(str, args)],
                   cwd=ROOT, check=True, stdout=sys.stderr)


def process(raw):
    front = JOB.parent / "front/processed.png"
    (JOB / "raw_inputs").mkdir(parents=True, exist_ok=True)
    reference = JOB / "match_front.png"
    shutil.copyfile(front, reference)
    original = JOB / "raw_inputs/rear.png"
    if raw.resolve() != original:
        shutil.copyfile(raw, original)
    kit = read(REFERENCE / "director_rear_kit.json")
    kit.update(job_id="id-zekarion-creature_rear",
               receipt_sha256=digest(JOB / "source.md"),
               raw_input={"path": "raw_inputs/rear.png", "sha256": digest(original)},
               match_reference={"path": "match_front.png", "pixel_sha256": pixel_digest(rgba(reference))})
    kit["kit_version"] = adoption_version(kit)
    write(JOB / "kit.json", kit)
    gate("process", original, "--kit", JOB / "kit.json", "--out", JOB / "processed.png",
         "--match-front", front.relative_to(ROOT))
    result = read(JOB / "processed.json")
    expected = read(REFERENCE / "19_rear_wings_b_processed.json")
    matches = result["pixel_sha256"] == expected["pixel_sha256"]
    print(f"DRR15 PROCESS pixel_sha256={result['pixel_sha256']} {'MATCH' if matches else 'DIFF'}", flush=True)
    if result["raw_sha256"] == expected["raw_sha256"] and not matches:
        raise ValueError("Approved raw did not reproduce the director's processed pixels")
    gate("check", "--kit", JOB / "kit.json")
    return rgba(JOB / "processed.png")


def paint_parts(image, definition, register, scratch):
    ownership = {"priority_polygons": [[name, [register(point) for point in polygon]]
                                      for name, polygon in definition["ownership"]]}
    source = scratch / "registered.png"
    image.save(source)
    write(scratch / "ownership.json", ownership)
    result = segment(source, scratch / "ownership.json", scratch / "split")
    if not result["ok"] or rgba(scratch / "split/reconstructed.png").tobytes() != image.tobytes():
        shutil.copyfile(scratch / "split/ownership.png", OUT / "TODO_DESIGN_paint_registration.png")
        raise ValueError(f"TODO_DESIGN_paint_registration: {result['unassigned_pixels']} unowned pixels")
    return {row["name"]: (rgba(scratch / "split" / row["file"]), row["offset"])
            for row in result["parts"]}, ownership


def masks(parts):
    return {name: (name, np.asarray(offset), np.asarray(image)[..., 3] > 0)
            for name, (image, offset) in parts.items() if name in FEET}


def register_to_plate(plate, definition):
    bounds = np.asarray(plate.getbbox())
    reference = np.asarray(definition["reference_bounds"])
    extent = bounds[2:] - bounds[:2]
    reference_extent = reference[2:] - reference[:2]

    def register(point):
        return np.rint(bounds[:2] + (np.asarray(point) - reference[:2]) * extent / reference_extent).astype(int).tolist()

    return register


def choose_registration(plate, definition):
    front, front_masks = load_parts(ROOT, "zekarion", "front")
    # The owner fixed the processed-pixel scale and centres the four-sole
    # centroid at the board footprint centre.
    register = register_to_plate(plate, definition)
    with tempfile.TemporaryDirectory(dir=OUT) as temp:
        parts, ownership = paint_parts(plate, definition, register, Path(temp))
    paw_masks = masks(parts)
    soles = np.array([contact(paw_masks[name]) for name in FEET])
    centroid = soles.mean(0)
    print("DRR15 CENTROID offset_px=0.000000", flush=True)
    return plate, register, parts, ownership, soles, centroid, front, front_masks


def skin_fields(joints):
    def pos(name):
        return np.asarray(joints[name]["position"])

    def band(center, axis, width):
        return {"center": center.tolist(), "axis": axis.tolist(), "width": width}

    fields = {}
    for name, (upper, lower, paw) in CHAINS.items():
        hip, bend, cuff = map(pos, (upper, lower, paw))
        a, b = bend - hip, cuff - bend
        fields[name] = dict(name=name, bones=["torso", upper, lower, paw], grid=[2, 1],
                            bands=[band(hip, a, np.linalg.norm(a)),
                                   band(bend, cuff - hip, np.linalg.norm(a + b) * 0.7),
                                   band(cuff - b * 0.38, b, np.linalg.norm(b) * 0.8)])
        if name == "foreleg_far":
            # The occluded foreleg compresses under the breast on the strike
            # and collapse. Its underpaint shares a broader, continuous blend.
            for blend, multiple in zip(fields[name]["bands"], (2, 3, 2)):
                blend["width"] *= multiple
    neck, head = pos("neck"), pos("head")
    fields["neck"] = dict(name="neck", bones=["torso", "neck"], grid=[2, 1],
                          bands=[band(neck, head - neck, 14)])
    base, mid, tip = map(pos, ("tail_base", "tail_mid", "tail_tip"))
    fields["tail"] = dict(name="tail", bones=["torso", "tail_base", "tail_mid", "tail_tip"], grid=[2, 1],
                          bands=[band(base, mid - base, 20), band(mid + [0, -8], np.array([0, 1]), 22),
                                 band(tip - [8, 4], np.array([1, 0]), 16)])
    return fields


def build(plate, definition):
    image, register, parts, ownership, soles, anchor, front, front_masks = choose_registration(plate, definition)
    (OUT / "TODO_DESIGN_paint_registration.png").unlink(missing_ok=True)
    if not CASE.is_dir():
        fork_case(BASE, CASE, "zekarion")
    image.save(SOURCE)
    SOURCE.with_suffix(".png.import").write_text(KEEP_IMPORT)
    write(CASE / "source/rear_drr15_ownership.json", ownership)
    joints = read(BASE / "layouts/rear.json")["joints"]
    for name, mark in definition["joints"].items():
        joints[name]["position"] = register(mark)
    joints["root"]["position"] = anchor.tolist()
    joints["tail_base"]["parent"] = "torso"
    marks = {name: register(mark) for name, mark in definition["landmarks"].items()}
    marks["horn_tip_regions"] = [[register(a), register(b)] for a, b in definition["horn_tip_regions"]]
    marks["wing_roots"] = {side: joints["wing_" + side]["position"] for side in ("near", "far")}
    marks["floor_contacts"] = {name: joints[name]["position"] for name in FEET}
    marks.update({f"sole_{name}": sole.tolist() for name, sole in zip(FEET, soles)})
    visible = {}
    for name, (paint, offset) in parts.items():
        canvas = Image.new("RGBA", SOURCE_SIZE)
        canvas.paste(paint, tuple(offset))
        visible[name] = np.asarray(canvas)
    for name, (_, rect, donors) in definition["hidden"].items():
        left, top = register(rect[:2])
        right, bottom = register(rect[2:])
        xy = np.s_[top:bottom, left:right]
        pixels = np.zeros_like(visible[donors[0]][xy])
        for donor in donors:
            region = visible[donor][xy]
            opaque = region[..., 3] == 255
            pixels[opaque] = region[opaque]
        fill = Image.fromarray(pixels)
        if not fill.getbbox():
            image.crop((left, top, right, bottom)).save(OUT / f"TODO_DESIGN_paint_{name}.png")
            raise ValueError(f"TODO_DESIGN_paint_{name}: no original opaque donor pixels")
        parts[name] = (fill, [left, top])
    fields = skin_fields(joints)
    rows, meshes = [], []
    destination = CASE / "assets/rear_drr15"
    destination.mkdir(parents=True, exist_ok=True)
    bind = Image.new("RGBA", SOURCE_SIZE)
    for name in definition["layers"]:
        paint, offset = parts[name]
        family = definition["hidden"][name][0] if name in definition["hidden"] else name
        file = destination / f"{name}.png"
        paint.save(file)
        file.with_suffix(".png.import").write_text(KEEP_IMPORT)
        bone = family if family in joints else PAINT_BONES[family]
        part = dict(name=name, file=str(file.relative_to(CASE)), offset=offset,
                    bone=bone, z_index=len(rows))
        rows.append(part)
        # Neck plates follow one rigid transform. Their concealed collar and
        # shoulder overlap deform through the neck's shared weight field.
        if family in fields and name != "neck":
            meshes.append(skin_mesh(part, paint.size, fields[family]))
        bind.alpha_composite(paint, tuple(offset))
    if bind.tobytes() != image.tobytes():
        raise ValueError("Rest RGBA changed when assembling hidden source paint")
    rest = destination / "rest.png"
    image.save(rest)
    rest.with_suffix(".png.import").write_text(KEEP_IMPORT)

    forward = np.array([1, -0.5]) / np.sqrt(1.25)
    def reach(paws):
        return abs((paws[:2].mean(0) - paws[2:].mean(0)) @ forward)
    front_soles = np.array([contact(front_masks[name]) for name in FEET])
    def chain_length(view, chain):
        bind = [view[name]["position"] for name in chain]
        return sum(np.linalg.norm(np.subtract(b, a)) for a, b in zip(bind, bind[1:]))
    chains = tuple(CHAINS.values())
    reach_ratios = [chain_length(joints, rear) / chain_length(front["joints"], prior)
                    for rear, prior in zip(chains, (chains[1], chains[0], chains[3], chains[2]))]
    stride = 44.0 * front["front_height_ratio"] * min(reach(soles) / reach(front_soles), min(reach_ratios))
    body_ratio = ((soles.mean(0)[1] - joints["torso"]["position"][1]) /
                  (front_soles.mean(0)[1] - front["joints"]["torso"]["position"][1]))
    layout = dict(canvas_size=[255, 255], facing="rear", joints=joints, landmarks=marks, parts=rows,
                  joint_meshes=meshes, rest_source=str(rest.relative_to(CASE)),
                  rest_source_sha256=digest(rest), rear_stride_px=stride, rear_body_ratio=body_ratio,
                  rear_jaw="rides_head", rear_strike_bone="claw_far",
                  rear_strike_reach_ratio=reach_ratios[0], rear_collapse_reach_ratio=min(reach_ratios[:2]))
    write(LAYOUT, layout)
    write(CASE / "recipes/rear_drr15_skin.json", fields)
    config = read(BASE / "cutout.json")
    config["source_baseline"] = read(CASE / "cutout.json")["source_baseline"]
    config["sources"] += ["source/rear_drr15_registered.png", "source/rear_drr15_ownership.json",
                          "recipes/rear_drr15_skin.json"]
    write(CASE / "cutout.json", config)
    shutil.copyfile(ROOT / "scripts/zekarion_cutout/motion.gd", CASE / "motion.gd")
    old_paint = CASE / "assets/rear"
    if old_paint.is_dir():
        shutil.rmtree(old_paint)
    print(f"DRR15 BUILD joints={len(joints)} parts={len(rows)} meshes={len(meshes)} "
          f"stride_px={stride:.6f} body_ratio={body_ratio:.6f} jaw=rides_head", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("raw", type=Path)
    parser.add_argument("--registration", type=Path, default=HERE / "registration_wings_b.json")
    parser.add_argument("--build-only", action="store_true", help="stop after authoring and structural inputs")
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    from proof import board_geometry, godot, run_proof
    from sizing import rest_factors
    from stage import stage
    build(process(args.raw), read(args.registration))
    if args.build_only:
        return 0
    board = board_geometry()
    factors = rest_factors(board)
    for factor in factors:
        stage(factor)
        if factor == factors[-1]:
            godot("--headless", "--path", ".", "--script", str(HERE / "shadow.gd"), "--", "--staged")
        result = run_proof(board, factor)
        if read(OUT / "registration_fit.json")["size_ok"]:
            if factor != factors[-1]:
                godot("--headless", "--path", ".", "--script", str(HERE / "shadow.gd"), "--", "--staged")
            break
    return result


if __name__ == "__main__":
    raise SystemExit(main())
