#!/usr/bin/env python3
"""Build the editable front closure from the gate's registered painting."""
from copy import deepcopy
import shutil
import sys
import tempfile

from PIL import Image

from process_source import CASE, JOB, ROOT, digest, read, write

sys.path.insert(0, str(ROOT / "tools"))
from cutout_pipeline.assets import segment, skin_mesh

SOURCE = CASE / "source/front_v04_registered.png"
LAYOUT = CASE / "layouts/front_v04.json"
BASE = CASE.parent / "feedback_seams_v03"
UNIT = ROOT / "assets/units/tharokh_cutout"
PROOF_DIR = ROOT / "output/drr02"
DEFINITION = ROOT / "tools/drr02/front_registration.json"
LEGS = ("fore_near", "fore_far", "hind_near", "hind_far")
LAYERS = ("wing_far", "hind_far", "claw_hind_far", "fore_far", "claw_fore_far", "tail",
          "tail_tip", "torso", "neck", "hind_near", "claw_hind_near", "fore_near",
          "claw_fore_near", "head", "wing_near")
# The hidden rectangles occupy only pixels behind the indicated cover at rest.
# Reuse the exact registered art there. Their lower layers move with the socket.
HIDDEN = {
    "body_under_fore_near": ("torso", (98, 177, 126, 210), ("fore_near",)),
    "body_under_fore_far": ("torso", (49, 202, 72, 213), ("fore_far", "head")),
    "body_under_hind_near": ("torso", (151, 165, 173, 200), ("hind_near",)),
    "body_under_hind_far": ("torso", (86, 209, 111, 221), ("neck", "torso", "hind_far")),
}


def vector(a, b):
    return [right - left for left, right in zip(a, b)]


def band(center, axis, width):
    return {"center": center, "axis": axis, "width": width}


def fields(joints):
    point = lambda name: joints[name]["position"]
    result = {}
    for leg in LEGS:
        upper, lower, claw = (f"{name}_{leg}" for name in ("upper", "lower", "claw"))
        a, b, c = map(point, (upper, lower, claw))
        axis = vector(a, c)
        knee_width = {"fore_near": 56, "hind_far": 44}.get(leg, 24)
        cuff_width = 34 if leg in ("fore_near", "hind_far") else 24
        result[leg] = (["torso", upper, lower, claw],
                       [band(a, axis, 25), band(b, axis, knee_width), band(c, axis, cuff_width)])
    neck, head = point("neck"), point("head")
    axis = vector(neck, head)
    result["neck"] = (["torso", "neck", "head"],
                      [band(neck, axis, 36), band(head, axis, 30)])
    tail, mace = point("tail_base"), point("tail_tip")
    tail_socket = [a + (b - a) / 3 for a, b in zip(tail, mace)]
    result["tail"] = (["torso", "tail_base", "tail_tip"],
                      [band(tail_socket, vector(tail, mace), 30), band(mace, [0, 1], 16)])
    return {name: {"name": name, "grid": [2, 2], "bones": bones, "bands": bands}
            for name, (bones, bands) in result.items()}


def closure(view):
    layout = read(UNIT / f"{view}.json")
    for part in layout["parts"] + layout["joint_meshes"]:
        part["file"] = "assets/" + part["file"]
        shutil.copyfile(UNIT / part["file"].removeprefix("assets/"), CASE / part["file"])
    layout["rest_source"] = f"assets/{view}/rest.png"
    shutil.copyfile(UNIT / view / "rest.png", CASE / layout["rest_source"])
    return layout


def build():
    source = Image.open(SOURCE).convert("RGBA")
    spec = read(DEFINITION)
    registration = read(CASE / "source/front_v04_fit.json")
    def register(raw):
        return [round((v - start) / registration["raw_pixels_per_art_pixel"] + offset)
                for v, start, offset in zip(raw, spec["raw_origin"], registration["placement"])]

    baseline = read(BASE / "layouts/front_attachments_v3.json")
    joints = deepcopy(baseline["joints"])
    for name, raw in spec["joints"].items():
        joints[name]["position"] = register(raw)
    landmarks = {name: register(raw) for name, raw in spec["landmarks"].items()}
    joints["root"]["position"] = [sum(landmarks[f"sole_{leg}"][i] for leg in LEGS) / len(LEGS)
                                     for i in (0, 1)]
    ownership = CASE / "source/front_v04_ownership.json"
    write(ownership, {"priority_polygons": [[name, [register(p) for p in polygon]]
                                           for name, polygon in spec["ownership"]]})
    parts = []
    visible = {}
    PROOF_DIR.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=PROOF_DIR) as temp:
        split = type(PROOF_DIR)(temp) / "segmented"
        result = segment(SOURCE, ownership, split)
        if not result["ok"]:
            raise ValueError(result["unassigned_coordinates"])
        if Image.open(split / "reconstructed.png").tobytes() != source.tobytes():
            raise ValueError("Bind ownership changed the registered pixels")
        shutil.copyfile(split / "ownership.png", PROOF_DIR / "ownership.png")
        for row in result["parts"]:
            name = row["name"]
            file = f"assets/front/{row['file']}"
            shutil.copyfile(split / row["file"], CASE / file)
            bone = f"upper_{name}" if name in LEGS else "tail_base" if name == "tail" else name
            parts.append({"name": name, "file": file, "offset": row["offset"][:2],
                          "bone": bone, "z_index": LAYERS.index(name)})
            visible[name] = Image.new("RGBA", source.size)
            visible[name].paste(Image.open(CASE / file), row["offset"][:2])
    for name, (bone, box, covers) in HIDDEN.items():
        hidden = Image.new("RGBA", source.size)
        for cover in covers:
            hidden.alpha_composite(visible[cover])
        paint = hidden.crop(box)
        if not paint.getbbox():
            raise ValueError(f"No approved donor pixels in {name}")
        file = f"assets/front/{name}.png"
        paint.save(CASE / file)
        parts.append({"name": name, "file": file, "offset": list(box[:2]),
                      "bone": bone, "z_index": -1})
    recipes = fields(joints)
    meshes = [skin_mesh(part, Image.open(CASE / part["file"]).size, recipes[part["name"]])
              for part in parts if part["name"] in recipes]
    rest = "assets/front/rest.png"
    shutil.copyfile(SOURCE, CASE / rest)
    baseline_height = 241  # drr-01 production front alpha bounds 7..248.
    front_height = source.getbbox()[3] - source.getbbox()[1]
    write(LAYOUT, {"canvas_size": [255, 255], "facing": "front", "joints": joints,
                   "landmarks": landmarks, "parts": parts, "joint_meshes": meshes,
                   "rest_source": rest, "rest_source_sha256": digest(CASE / rest),
                   "front_height_ratio": front_height / baseline_height})
    write(CASE / "recipes/front_v04_skin.json", recipes)


def main():
    build()
    rear = closure("rear")
    write(CASE / "layouts/rear_production.json", rear)
    config = read(CASE / "cutout.json")
    config["layouts"] = {"front": "layouts/front_v04.json", "rear": "layouts/rear_production.json"}
    if "tail_tip" not in config["rigid_bones"]:
        config["rigid_bones"].append("tail_tip")
    config["clips"].update(roar={"frames": 115, "duration": 1.9, "loop": False},
                           hit={"frames": 23, "duration": 0.36, "loop": False},
                           death={"frames": 40, "duration": 0.64232, "loop": False})
    additions = ["source/front_v04_registered.png", "source/front_v04_ownership.json",
                 "source/front_v04_fit.json", "recipes/front_v04_skin.json"]
    config["sources"] = sorted(set(config["sources"] + additions))
    write(CASE / "cutout.json", config)


if __name__ == "__main__":
    main()
