#!/usr/bin/env python3
"""Replay Vaeloryx's protected rear through the art gate, editable rig and production staging."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
BASE = ROOT / "experiments/cutouts/vaeloryx/v03"
CASE = BASE.with_name("v04")
UNIT = ROOT / "assets/units/vaeloryx_cutout"
JOB = ROOT / "spec/art_identity/adoptions/vaeloryx/rear"
OUT = Path(os.environ.get("DRR16_PROOF_OUT", ROOT / "output/drr16")).resolve()
LAYOUT = CASE / "layouts/rear.json"
SOURCE = CASE / "source/rear_drr16_registered.png"
REFERENCE = HERE / "ref"
FRONT_ART_SCALE = 1.82
REAR_ART_SCALE = 1.65
LEGS = ("fore_near", "fore_far", "hind_near", "hind_far")
FEET = tuple("claw_" + leg for leg in LEGS)
CHAINS = {leg: tuple(prefix + leg for prefix in ("upper_", "lower_", "claw_")) for leg in LEGS}
KEEP_IMPORT = '[remap]\n\nimporter="keep"\n'
SOURCE_SIZE = (255, 255)

sys.path.insert(0, str(ROOT / "tools"))
from art_identity_gate import adoption_version, pixel_digest, rgba
from cutout_pipeline.assets import segment, skin_mesh
from cutout_pipeline.cases import fork_case
sys.path.insert(0, str(ROOT / "tools/drr05"))
from footprint import SOLE_ROWS, contact, load_parts, points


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
    kit.update(job_id="id-vaeloryx-creature_rear",
               receipt_sha256=digest(JOB / "source.md"),
               raw_input={"path": "raw_inputs/rear.png", "sha256": digest(original)},
               match_reference={"path": "match_front.png", "pixel_sha256": pixel_digest(rgba(reference))})
    kit["kit_version"] = adoption_version(kit)
    write(JOB / "kit.json", kit)
    gate("process", original, "--kit", JOB / "kit.json", "--out", JOB / "processed.png",
         "--match-front", front.relative_to(ROOT))
    result = read(JOB / "processed.json")
    expected = read(REFERENCE / "08_vaeloryx_rear_a_tu3_processed.json")
    matches = result["pixel_sha256"] == expected["pixel_sha256"]
    print(f"DRR16 PROCESS pixel_sha256={result['pixel_sha256']} {'MATCH' if matches else 'DIFF'}", flush=True)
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


def registration(plate, definition):
    # Transfer anatomical annotations to a replacement canvas. The gate image
    # itself stays at its native pixel coordinates and is never resampled.
    base = np.asarray(definition["reference_bounds"])
    bounds = np.asarray(plate.getbbox())
    ratio = (bounds[2:] - bounds[:2]) / (base[2:] - base[:2])
    return lambda point: np.rint(bounds[:2] + (np.asarray(point) - base[:2]) * ratio).astype(int).tolist()


def skin_fields(joints, cuff_widths):
    def point(name):
        return np.asarray(joints[name]["position"])

    def field(bones, *bands):
        return dict(bones=bones, grid=[2, 1], bands=[
            dict(center=np.asarray(center).tolist(), axis=np.asarray(axis).tolist(), width=float(width))
            for center, axis, width in bands
        ])

    fields = {}
    for leg, chain in CHAINS.items():
        hip, knee, cuff = map(point, chain)
        axis = cuff - hip
        fields[leg] = field(["body", *chain], (hip, axis, 14), (knee, axis, 18),
                            (cuff - [0, 6], [0, 1], cuff_widths.get(leg, 10)))
        fields["socket_" + leg] = fields[leg]
    tail, mid, tip = map(point, ("tail", "tail_mid", "tail_tip"))
    fields["tail"] = field(["body", "tail", "tail_mid", "tail_tip"],
                           (tail, mid - tail, 14), (mid, tip - tail, 23), (tip + [5, -2], tip - mid, 12))
    fields["socket_tail"] = fields["tail"]
    neck, head = map(point, ("neck", "head"))
    collar = field(["body", "neck", "head"], (neck, head - neck, 16), (head, head - neck, 16))
    fields.update(socket_neck=collar, socket_head=collar)
    return fields


def sole_extent(paws):
    rows = [points(paws[name]) for name in FEET]
    bottom = np.concatenate([row[row[:, 1] > row[:, 1].max() - SOLE_ROWS] for row in rows])
    return np.ptp(bottom @ np.asarray([[1, 1], [2, -2]]), axis=0)


def build(plate, definition):
    register = registration(plate, definition)
    with tempfile.TemporaryDirectory(dir=OUT) as temp:
        parts, ownership = paint_parts(plate, definition, register, Path(temp))
    front, front_masks = load_parts(ROOT, "vaeloryx", "front")
    rear_masks = masks(parts)
    soles = np.asarray([contact(rear_masks[name]) for name in FEET])
    anchor = soles.mean(0).tolist()
    if not CASE.is_dir():
        fork_case(BASE, CASE, "vaeloryx")
    plate.save(SOURCE)
    SOURCE.with_suffix(".png.import").write_text(KEEP_IMPORT)
    write(CASE / "source/rear_drr16_ownership.json", ownership)
    write(CASE / "source/rear_drr16_registration.json", definition)
    joints = {name: dict(parent=row["parent"], position=register(definition["joints"][name]))
              for name, row in front["joints"].items() if name != "root"}
    joints = {"root": dict(parent=None, position=anchor), **joints}
    marks = {name: register(mark) for name, mark in definition["landmarks"].items()}
    marks["floor_contacts"] = {name: sole.tolist() for name, sole in zip(FEET, soles)}
    marks.update({f"sole_{name}": sole for name, sole in marks["floor_contacts"].items()})

    visible = {}
    for name, (paint, offset) in parts.items():
        canvas = Image.new("RGBA", SOURCE_SIZE)
        canvas.paste(paint, tuple(offset))
        visible[name] = np.asarray(canvas)
    for name, (_, rect, donors) in definition["hidden"].items():
        left, top = register(rect[:2])
        right, bottom = register(rect[2:])
        region = np.s_[top:bottom, left:right]
        pixels = np.zeros_like(visible[donors[0]][region])
        for donor in donors:
            crop = visible[donor][region]
            opaque = crop[..., 3] == 255
            pixels[opaque] = crop[opaque]
        paint = Image.fromarray(pixels)
        if not paint.getbbox():
            raise ValueError(f"TODO_DESIGN_vaeloryx_rear_registration: no opaque donor for {name}")
        parts[name] = paint, [left, top]

    fields = skin_fields(joints, definition["skin_cuff_widths"])
    rows, meshes = [], []
    dest = CASE / "assets/rear"
    if dest.exists():
        shutil.rmtree(dest)
    dest.mkdir()
    bind = Image.new("RGBA", SOURCE_SIZE)
    for name in definition["layers"]:
        paint, offset = parts[name]
        family = definition["hidden"].get(name, [name])[0]
        bone = "body" if family == "torso" else CHAINS[family][0] if family in CHAINS else family
        path = dest / f"{name}.png"
        paint.save(path)
        path.with_suffix(".png.import").write_text(KEEP_IMPORT)
        row = dict(name=name, file=path.relative_to(CASE).as_posix(), offset=offset, bone=bone, z_index=len(rows))
        rows.append(row)
        if name in fields:
            meshes.append(skin_mesh(row, paint.size, dict(fields[name], name=family)))
        bind.alpha_composite(paint, tuple(offset))
    if bind.tobytes() != plate.tobytes():
        raise ValueError("Hidden overlap changed the registered rear RGBA")
    rest = dest / "rest.png"
    shutil.copyfile(SOURCE, rest)
    rest.with_suffix(".png.import").write_text(KEEP_IMPORT)

    front_soles = np.asarray([contact(front_masks[name]) for name in FEET])
    forward = np.asarray([2, -1]) / np.sqrt(5.0)

    def reach(paws):
        return abs((paws[:2].mean(0) - paws[2:].mean(0)) @ forward)

    def length(graph, chain):
        return sum(np.linalg.norm(np.subtract(graph[a]["position"], graph[b]["position"]))
                   for a, b in zip(chain, chain[1:]))

    ratios = [length(joints, chain) / length(front["joints"], CHAINS[opposite(leg)])
              for leg, chain in CHAINS.items()]
    stride_ratio = min(reach(soles) / reach(front_soles), *ratios)
    travel = float(front["walk_travel_per_cycle"]) * stride_ratio
    body_ratio = (anchor[1] - joints["body"]["position"][1]) / (
        front_soles.mean(0)[1] - front["joints"]["body"]["position"][1])
    layout = dict(version=1, canvas_size=list(SOURCE_SIZE), facing="rear", joints=joints, landmarks=marks,
                  contact_model="planted", floor_anchor=anchor, walk_travel_per_cycle=travel,
                  rear_body_ratio=body_ratio, front_height_ratio=front["front_height_ratio"],
                  rear_travel_limit=40.0 * stride_ratio,
                  parts=rows, joint_meshes=meshes, rest_source=rest.relative_to(CASE).as_posix(),
                  rest_source_sha256=digest(rest))
    write(LAYOUT, layout)
    write(CASE / "source/rear_drr16_skin.json", fields)
    config = read(CASE / "cutout.json")
    for name in config["sources"]:
        if name.startswith("source/rear_") and not name.startswith("source/rear_drr16_"):
            prior = CASE / name
            prior.unlink(missing_ok=True)
            Path(f"{prior}.import").unlink(missing_ok=True)
    config["sources"] = [name for name in config["sources"] if not name.startswith("source/rear_")]
    config["sources"] += [str(path.relative_to(CASE)) for path in sorted((CASE / "source").glob("rear_drr16_*"))
                          if path.suffix != ".import"]
    write(CASE / "cutout.json", config)
    for name in ("motion.gd", "front_motion.gd", "front_support.gd"):
        shutil.copyfile(ROOT / "scripts/vaeloryx_cutout" / name, CASE / name)
    for path in CASE.rglob("*.gd"):
        path.with_suffix(".gd.uid").write_text("uid://" + unique_uid(path.relative_to(CASE).as_posix()) + "\n")
    print(f"DRR16 BUILD joints={len(joints)} parts={len(rows)} meshes={len(meshes)} "
          f"travel_px={travel:.6f} stride_px={travel * 0.64:.6f} body_ratio={body_ratio:.6f}", flush=True)



def opposite(leg):
    return leg.replace("_near", "_far") if leg.endswith("_near") else leg.replace("_far", "_near")


def unique_uid(name):
    # Stable task-owned Godot UID using the engine's base-34 alphabet.
    alphabet = "abcdefghijklmnopqrstuvwxy012345678"
    number = int.from_bytes(hashlib.sha256(("drr16/case/" + name).encode()).digest()[:7], "big")
    result = ""
    while number:
        number, digit = divmod(number, len(alphabet))
        result = alphabet[digit] + result
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("raw", type=Path)
    parser.add_argument("--registration", type=Path, default=HERE / "registration.json")
    parser.add_argument("--build-only", action="store_true", help="author the case without staging or sampling")
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    build(process(args.raw), read(args.registration))
    if args.build_only:
        return 0
    from proof import BASE_HEAD, godot, run_proof
    from stage import stage
    stage()
    baseline_shadow = OUT / "baseline_shadow.res"
    baseline_shadow.write_bytes(subprocess.check_output(
        ["git", "show", f"{BASE_HEAD}:assets/generated/unit_shadow_cache.res"], cwd=ROOT))
    godot("--headless", "--path", ".", "--script", str(HERE / "shadow.gd"), "--",
          "--staged", "--baseline", str(baseline_shadow))
    return run_proof()


if __name__ == "__main__":
    raise SystemExit(main())
