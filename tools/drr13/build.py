#!/usr/bin/env python3
"""Register the approved rear and rebuild its editable ownership and skin."""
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
CASE = ROOT / "experiments/cutouts/tharokh/v04"
JOB = ROOT / "spec/art_identity/adoptions/tharokh/rear"
UNIT = ROOT / "assets/units/tharokh_cutout"
OUT = ROOT / "output/drr13"
LAYOUT = CASE / "layouts/rear_v04.json"
SOURCE = CASE / "source/rear_v04_registered.png"
ART_SCALE = 1.78
BASE_HEIGHT = 241
LEGS = ("fore_near", "fore_far", "hind_near", "hind_far")
LAYERS = ("wing_far", "hind_far", "claw_hind_far", "fore_far", "claw_fore_far",
          "fore_near", "claw_fore_near", "tail", "tail_tip", "torso", "neck",
          "neck_under_head", "head", "hind_near", "claw_hind_near", "wing_under_fore_near",
          "wing_under_fore_far", "wing_near")
APPROVED_SHA = "81c192ae18751918bfcfec8f798ccb5aaee656cc2cbcbdfd01f51419881e3dea"

sys.path.insert(0, str(ROOT / "tools"))
from cutout_pipeline.assets import segment, skin_mesh
from art_identity_gate import adoption_version, pixel_digest, rgba
sys.path.insert(0, str(ROOT / "tools/drr05"))
from footprint import contact, points


def read(path):
    return json.loads(path.read_text())


def write(path, data):
    path.write_text(json.dumps(data, indent=2) + "\n")


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def gate(*args):
    subprocess.run([sys.executable, "tools/art_identity_gate.py", *map(str, args)], cwd=ROOT, check=True)


def process():
    raw = HERE / "ref/tharokh_rear_approved.png"
    if digest(raw) != APPROVED_SHA:
        raise ValueError("The director's approved raw digest changed")
    front = JOB.parent / "front/processed.png"
    (JOB / "raw_inputs").mkdir(parents=True, exist_ok=True)
    shutil.copyfile(raw, JOB / "raw_inputs" / raw.name)
    shutil.copyfile(front, JOB / "match_front.png")
    kit = read(JOB.parents[1] / "iskaldra/rear/kit.json")
    kit.update(id="tharokh", job_id="id-tharokh-creature_rear", K=4,
               target_h=171, receipt_sha256=digest(JOB / "source.md"),
               raw_input={"path": f"raw_inputs/{raw.name}", "sha256": APPROVED_SHA},
               match_reference={"path": "match_front.png", "pixel_sha256": pixel_digest(rgba(front))})
    kit["kit_version"] = adoption_version(kit)
    write(JOB / "kit.json", kit)
    # The explicit front path and the kit-local replay reference bind the same pixels.
    gate("process", raw, "--kit", JOB / "kit.json", "--out", JOB / "processed.png",
         "--match-front", front.relative_to(ROOT))
    gate("check", "--kit", JOB / "kit.json")
    if pixel_digest(rgba(JOB / "processed.png")) != pixel_digest(rgba(HERE / "ref/director_processed_preview.png")):
        raise ValueError("Gate output differs from the director's processed preview")


def skin_fields(joints):
    def point(name):
        return np.asarray(joints[name]["position"])

    def band(center, axis, width):
        return dict(center=center.tolist(), axis=axis.tolist(), width=width)

    def field(name, bones, bands):
        return dict(name=name, grid=[2, 2], bones=bones, bands=bands)

    fields = {}
    for leg in LEGS:
        upper, lower, claw = (f"{joint}_{leg}" for joint in ("upper", "lower", "claw"))
        a, b, c = map(point, (upper, lower, claw))
        axis = c - a
        knee_width, cuff_width = (44, 32) if leg.startswith("fore") else (24, 18)
        fields[leg] = field(leg, ["torso", upper, lower, claw],
                            [band(a, axis, 22), band(b, axis, knee_width), band(c, axis, cuff_width)])
    neck, head = point("neck"), point("head")
    fields["neck"] = field("neck", ["torso", "neck", "head"],
                           [band(neck, head-neck, 23), band(head, head-neck, 24)])
    fields["neck_under_head"] = fields["neck"]
    base, tip = point("tail_base"), point("tail_tip")
    # The tail curls down from the rump and then left. Separate band axes
    # keep both ends anchored to the matching painted plate across the bend.
    fields["tail"] = field("tail", ["torso", "tail_base", "tail_tip"],
                           [band(base + [0, 11], np.array([0, 1]), 26),
                            band(tip + [9, 0], np.array([-1, 0]), 18)])
    return fields


def build():
    definition = read(HERE / "registration.json")
    plate = rgba(JOB / "processed.png")
    bounds = plate.getbbox()
    front_top, front_bottom = rgba(UNIT / "front/rest.png").getbbox()[1::2]
    height = front_bottom - front_top
    width = round((bounds[2] - bounds[0]) * height / (bounds[3] - bounds[1]))
    offset = (128 - width // 2, front_top)
    image = Image.new("RGBA", plate.size)
    image.paste(plate.crop(bounds).resize((width, height), Image.Resampling.NEAREST), offset)
    image.save(SOURCE)

    x0, y0, x1, y1 = definition["raw_key_bounds"]

    def register(raw):
        x, y = raw
        return [round(offset[0] + (x-x0)*width/(x1-x0)),
                round(offset[1] + (y-y0)*height/(y1-y0))]

    front_joints = read(CASE / "layouts/front_v04.json")["joints"]
    joints = {name: dict(joint) for name, joint in front_joints.items()}
    for bone, raw in definition["joints"].items():
        joints[bone]["position"] = register(raw)
    landmarks = {name: register(raw) for name, raw in definition["landmarks"].items()}
    ownership = CASE / "source/rear_v04_ownership.json"
    write(ownership, {"priority_polygons": [[name, [register(p) for p in polygon]]
                                           for name, polygon in definition["ownership"]]})
    visible = {}
    parts = []
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=OUT) as tmp:
        split = Path(tmp) / "segmented"
        result = segment(SOURCE, ownership, split)
        if not result["ok"] or rgba(split / "reconstructed.png").tobytes() != image.tobytes():
            raise ValueError("Rear ownership does not reproduce the registered RGBA")
        shutil.copyfile(split / "ownership.png", OUT / "ownership.png")
        for row in result["parts"]:
            name = row["name"]
            paint = rgba(split / row["file"])
            pos = row["offset"][:2]
            bone = f"upper_{name}" if name in LEGS else "tail_base" if name == "tail" else name
            file = f"assets/rear_v04/{name}.png"
            paint.save(CASE / file)
            parts.append(dict(name=name, file=file, offset=pos, bone=bone, z_index=LAYERS.index(name)))
            visible[name] = Image.new("RGBA", plate.size)
            visible[name].paste(paint, tuple(pos))
            mask = np.asarray(paint)[..., 3] > 0
            if name.startswith("claw_"):
                landmarks[name.replace("claw_", "sole_")] = contact((bone, pos, mask)).tolist()
            elif name == "tail_tip":
                coords = points((bone, pos, mask))
                landmarks["sole_mace"] = coords[coords[:, 1] == coords[:, 1].max()].mean(0).tolist()

    for name, (bone, rect, covers) in definition["hidden_sockets"].items():
        hidden = Image.new("RGBA", plate.size)
        for cover in covers:
            hidden.alpha_composite(visible[cover])
        x, y, right, bottom = rect
        pos, end = register((x, y)), register((right, bottom))
        paint = hidden.crop((*pos, *end))
        if not paint.getbbox():
            raise ValueError(f"Missing approved source pixels: TODO_DESIGN_paint_{name}")
        file = f"assets/rear_v04/{name}.png"
        paint.save(CASE / file)
        parts.append(dict(name=name, file=file, offset=pos, bone=bone,
                          z_index=-1 if name.startswith("body_under_") or name == "neck_under_head" else LAYERS.index(name)))
    joints["root"]["position"] = definition.get("fitted_anchor", np.mean(
        [landmarks[f"sole_{leg}"] for leg in LEGS], axis=0).tolist())
    recipes = skin_fields(joints)
    meshes = [skin_mesh(part, Image.open(CASE / part["file"]).size, recipes[part["name"]])
              for part in parts if part["name"] in recipes]
    def chain_length(view_joints, leg):
        positions = [view_joints[f"{name}_{leg}"]["position"] for name in ("upper", "lower", "claw")]
        return sum(np.linalg.norm(np.subtract(b, a)) for a, b in zip(positions, positions[1:]))

    projected_reach = chain_length(joints, "fore_far") / chain_length(front_joints, "fore_near")
    rest = "assets/rear_v04/rest.png"
    shutil.copyfile(SOURCE, CASE / rest)
    write(LAYOUT, dict(canvas_size=[255, 255], facing="rear", joints=joints, landmarks=landmarks,
                       parts=parts, joint_meshes=meshes, rest_source=rest,
                       rest_source_sha256=digest(CASE / rest), rear_height_ratio=height/BASE_HEIGHT,
                       rear_fore_reach_ratio=projected_reach))
    write(CASE / "recipes/rear_v04_skin.json", recipes)
    config = read(CASE / "cutout.json")
    config["layouts"]["rear"] = "layouts/rear_v04.json"
    config["sources"] = sorted(set(config["sources"] + [
        "source/rear_v04_registered.png", "source/rear_v04_ownership.json", "recipes/rear_v04_skin.json"]))
    write(CASE / "cutout.json", config)
    print(f"DRR13 BUILD rear height={height} joints={len(joints)} meshes={len(meshes)} exact_ownership=true")


if __name__ == "__main__":
    if "--build-only" not in sys.argv:
        process()
    build()
