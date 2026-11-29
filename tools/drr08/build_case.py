#!/usr/bin/env python3
"""Segment the approved paint and author the two-layout case."""
from pathlib import Path
import shutil
import sys
import tempfile

from PIL import Image

from process_source import CASE, ROOT, digest, read, write

sys.path.insert(0, str(ROOT / "tools"))
from cutout_pipeline.assets import segment, skin_mesh
from cutout_pipeline.cases import image_records

UNIT = ROOT / "assets/units/vaeloryx_cutout"
BASELINE = CASE.parent / "feedback_v02"
SOURCE = CASE / "source/front_drr08_registered.png"
LAYOUT = CASE / "layouts/front.json"
PROOF = ROOT / "output/drr08"
DEFINITION = Path(__file__).with_name("front_registration.json")
NECK_WEIGHT_BAND = (179, 210)
NECK_MIN_INFLUENCE = 0.001
LEGS = ("fore_near", "fore_far", "hind_near", "hind_far")
FEET = tuple("claw_" + leg for leg in LEGS)
LAYERS = (
    "socket_wing_far", "wing_far", "socket_tail", "socket_tail_tip", "tail", "tail_tip",
    "socket_hind_far", "hind_far", "claw_hind_far", "socket_fore_far", "fore_far",
    "claw_fore_far", "socket_wing_near", "socket_neck", "torso", "socket_head",
    "neck", "head", "socket_hind_near", "hind_near", "claw_hind_near",
    "socket_fore_near", "fore_near", "claw_fore_near", "wing_near",
)
PARENTS = {"root": None, "body": "root", "neck": "body", "head": "neck",
           "wing_far": "body", "wing_far_tip": "wing_far",
           "wing_near": "body", "wing_near_tip": "wing_near",
           "tail": "body", "tail_mid": "tail", "tail_tip": "tail_mid"}
for leg in LEGS:
    PARENTS.update({"upper_" + leg: "body", "lower_" + leg: "upper_" + leg,
                    "claw_" + leg: "lower_" + leg})


def field(bones, bands):
    return {"grid": [2, 2], "bones": bones, "bands": [
        {"center": center, "axis": axis, "width": width} for center, axis, width in bands
    ]}


def skin_fields(joints):
    def at(bone):
        return joints[bone]["position"]

    result = {}
    for leg in LEGS:
        upper, lower, claw = (prefix + leg for prefix in ("upper_", "lower_", "claw_"))
        hip, knee, cuff = map(at, (upper, lower, claw))
        axis = [b - a for a, b in zip(hip, cuff)]
        # The ownership cut passes through the painted cuff above the
        # ankle pivot. End the blend on its upper edge to share the paw's
        # rigid motion across the full cut.
        cuff_blend = [cuff[0], cuff[1] - 7]
        cuff_width = 22 if leg == "hind_far" else 8
        recipe = field(["body", upper, lower, claw], [
            (hip, axis, 11), (knee, axis, 15), (cuff_blend, [0, 1], cuff_width),
        ])
        result[leg] = recipe
        result["socket_" + leg] = recipe
    result["neck"] = field(["body", "neck", "head"], [
        (at("neck"), [-1, .2], 18), (at("head"), [-1, .2], 12),
    ])
    result["tail"] = field(["body", "tail", "tail_mid", "tail_tip"], [
        (at("tail"), [1, .5], 10), (at("tail_mid"), [1, .45], 20),
        (at("tail_tip"), [1, -.1], 10),
    ])
    return result


def keep_neck_influence(mesh):
    """Retain motion at the proximal neck edge with minimal weight transfer."""
    body = mesh["weights"]["body"]
    neck = mesh["weights"]["neck"]
    for index, (_, y) in enumerate(mesh["vertices"]):
        if NECK_WEIGHT_BAND[0] <= y <= NECK_WEIGHT_BAND[1] and body[index] == 1:
            body[index] = 1 - NECK_MIN_INFLUENCE
            neck[index] = NECK_MIN_INFLUENCE


def assemble():
    spec = read(DEFINITION)
    source = Image.open(SOURCE).convert("RGBA")
    box = source.getbbox()
    raw = spec["raw_bounds"]

    def register(point):
        return [round(box[i] + (point[i] - raw[i]) * (box[i + 2] - box[i])
                      / (raw[i + 2] - raw[i])) for i in range(2)]

    joints = {bone: {"parent": parent, "position": register(spec["joints"][bone])}
              for bone, parent in PARENTS.items()}
    marks = {name: register(point) for name, point in spec["landmarks"].items()}
    ownership = CASE / "source/front_drr08_ownership.json"
    write(ownership, {"priority_polygons": [
        [name, [register(point) for point in polygon]] for name, polygon in spec["ownership"]
    ]})
    parts = []
    visible = {}

    def add(name, bone, offset, paint):
        file = f"assets/front/{name}.png"
        paint.save(CASE / file)
        parts.append({"name": name, "file": file, "offset": offset,
                      "bone": bone, "z_index": LAYERS.index(name)})

    PROOF.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=PROOF) as temp:
        split = Path(temp) / "segmented"
        result = segment(SOURCE, ownership, split)
        shutil.copyfile(split / "ownership.png", PROOF / "ownership.png")
        if not result["ok"] or Image.open(split / "reconstructed.png").tobytes() != source.tobytes():
            raise ValueError("Ownership must reconstruct every registered pixel exactly")
        for row in result["parts"]:
            name = row["name"]
            offset = row["offset"][:2]
            paint = Image.open(split / row["file"]).convert("RGBA")
            bone = "body" if name == "torso" else "upper_" + name if name in LEGS else name
            add(name, bone, offset, paint)
            visible[name] = Image.new("RGBA", source.size)
            visible[name].paste(paint, tuple(offset))

    for name, (bone, bounds, covers) in spec["hidden"].items():
        donor = Image.new("RGBA", source.size)
        for cover in covers:
            donor.alpha_composite(visible[cover])
        offset = register(bounds[:2])
        paint = donor.crop((*offset, *register(bounds[2:])))
        if not paint.getbbox():
            raise ValueError(f"Missing painted donor for {name}")
        add(name, bone, offset, paint)

    recipes = skin_fields(joints)
    meshes = [skin_mesh(part, Image.open(CASE / part["file"]).size, dict(recipes[part["name"]], name=part["name"]))
              for part in parts if part["name"] in recipes]
    keep_neck_influence(next(mesh for mesh in meshes if mesh["replaces_part"] == "neck"))
    composed = Image.new("RGBA", source.size)
    for part in sorted(parts, key=lambda part: part["z_index"]):
        composed.alpha_composite(Image.open(CASE / part["file"]), tuple(part["offset"]))
    if composed.tobytes() != source.tobytes():
        raise ValueError("Hidden donor paint changes the bind image")
    marks["floor_contacts"] = {}
    for foot in FEET:
        mask = visible[foot].getchannel("A")
        left, top, right, bottom = mask.getbbox()
        sole = [(x + .5, y + .5) for y in range(max(top, bottom - 3), bottom)
                for x in range(left, right) if mask.getpixel((x, y))]
        marks["sole_" + foot] = [sum(axis) / len(sole) for axis in zip(*sole)]
        marks["floor_contacts"][foot] = marks["sole_" + foot]
    floor = [sum(marks["floor_contacts"][foot][i] for foot in FEET) / len(FEET) for i in range(2)]
    rest = "assets/front/rest.png"
    shutil.copyfile(SOURCE, CASE / rest)
    old_height = spec["baseline_height"]
    write(LAYOUT, {"version": 1, "canvas_size": [255, 255], "facing": "front", "joints": joints,
                   "contact_model": "planted", "floor_anchor": floor,
                   "walk_travel_per_cycle": spec["fixture_travel_per_cycle"],
                   "landmarks": marks, "parts": parts, "joint_meshes": meshes,
                   "rest_source": rest, "rest_source_sha256": digest(CASE / rest),
                   "front_height_ratio": (box[3] - box[1]) / old_height})
    for file in (CASE / "assets/front").glob("*.png"):
        if file.stem not in {part["name"] for part in parts} | {"rest"}:
            file.unlink()
            file.with_suffix(".png.import").unlink(missing_ok=True)
        elif not file.with_suffix(".png.import").exists():
            file.with_suffix(".png.import").write_text('[remap]\n\nimporter="keep"\n')
    write(CASE / "source/front_drr08_skin.json", recipes)
    print(f"DRR08 REGISTERED BIND PIXELS PASS parts={len(parts)} meshes={len(meshes)} floor={floor}")


def retain_production_rear():
    # The fork preserves the old authoring inputs. Mirror the shipped rear
    # closure in the editable runtime so the two-layout study uses today's rear.
    layout = read(UNIT / "rear.json")
    paths = {str(part["file"]) for part in image_records(layout)} | {layout["rest_source"]}
    for path in paths:
        output = CASE / "assets" / path
        output.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(UNIT / path, output)
        shutil.copyfile(UNIT / (path + ".import"), Path(str(output) + ".import"))
    for part in image_records(layout):
        part["file"] = "assets/" + part["file"]
    layout["rest_source"] = "assets/" + layout["rest_source"]
    write(CASE / "layouts/rear.json", layout)


def main():
    assemble()
    retain_production_rear()
    config = read(CASE / "cutout.json")
    clips = {"idle": (2, True), "walk": (.70, True), "dive": (.80, False), "gale": (1, False),
             "pull": (1, False), "guard": (.48, False), "roar": (1.90, False),
             "hit": (.36, False), "death": (.64232, False)}
    config["clips"] = {clip: {"duration": duration, "loop": loop,
                              "frames": round(duration * 60) + (0 if loop else 1)}
                       for clip, (duration, loop) in clips.items()}
    config["clips"]["idle"]["preview_cycles"] = 2
    config["clips"]["walk"].update(preview_cycles=2, travel="motion")
    config["rigid_bones"] = ["head", "wing_far", "wing_near", "tail_tip"]
    # The rear is airborne. The front-only planted contract is measured by the
    # task's pose audit, since the maintained preview foot list is global.
    config["sources"] = sorted((set(config["sources"]) - {"repair_attachments.py"}) | {
        "source/front_drr08_registered.png", "source/front_drr08_ownership.json",
        "source/front_drr08_fit.json", "source/front_drr08_skin.json",
        "front_motion.gd", "front_support.gd",
    })
    config["source_baseline"]["source_case"] = "experiments/cutouts/vaeloryx/feedback_v02"
    write(CASE / "cutout.json", config)
    for name in ("motion.gd", "front_motion.gd", "front_support.gd"):
        shutil.copyfile(ROOT / "scripts/vaeloryx_cutout" / name, CASE / name)


if __name__ == "__main__":
    main()
