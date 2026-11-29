#!/usr/bin/env python3
"""Register the protected front's original pixels against the production joints."""

from pathlib import Path
import shutil
import sys
import tempfile

from PIL import Image

from process_source import CASE, ROOT, digest, read, write

sys.path.insert(0, str(ROOT / "tools"))
from cutout_pipeline.assets import segment, skin_mesh
from cutout_pipeline.cases import case_hashes

SOURCE = CASE / "source/front_drr07_registered.png"
LAYOUT = CASE / "layouts/front.json"
UNIT = ROOT / "assets/units/zekarion_cutout"
PROOF_DIR = ROOT / "output/drr07"
DEFINITION = ROOT / "tools/drr07/front_registration.json"
BASELINE = CASE.parent / "feedback_v02"
LEGS = {
    "foreleg_far": ("upper_far", "lower_far", "claw_far", "cap_upper_far"),
    "foreleg_near": ("upper_near", "lower_near", "claw_near", "cap_upper_near"),
    "hindleg_far": ("thigh_far", "shin_far", "foot_far", "cap_hind_far"),
    "hindleg_near": ("thigh_near", "shin_near", "foot_near", "cap_hind_near"),
}
LAYERS = (
    "cap_wing_far", "wing_far", "cap_tail_base", "cap_tail_tip", "tail", "tail_tip",
    "cap_hind_far", "hindleg_far", "foot_far", "cap_upper_far", "foreleg_far", "claw_far",
    "cap_wing_near", "wing_near", "torso", "cap_hind_near", "hindleg_near", "foot_near",
    "cap_upper_near", "foreleg_near", "claw_near", "cap_head", "neck", "cap_jaw", "head", "jaw",
)
PART_BONES = {name: limb[0] for name, limb in LEGS.items()} | {"tail": "tail_base"}
FEET = tuple(limb[2] for limb in LEGS.values())


def field(name, bones, bands):
    return {"name": name, "grid": [2, 2], "bones": bones, "bands": [
        {"center": center, "axis": axis, "width": width} for center, axis, width in bands
    ]}


def skin_fields(joints):
    result = {}
    for name, (upper, lower, foot, _) in LEGS.items():
        hip, knee, cuff = (joints[bone]["position"] for bone in (upper, lower, foot))
        axis = [b - a for a, b in zip(hip, cuff)]
        result[name] = field(name, ["torso", upper, lower, foot], [
            (hip, axis, 18), (knee, axis, 22), ([cuff[0], cuff[1] - 5], axis, 12),
        ])
    result["foreleg_near"] = field("foreleg_near", ["torso", "upper_near", "lower_near", "claw_near"], [
        ([107, 195], [0.75, 1], 38), ([108, 200], [-0.5, 1], 48), ([105, 226], [0.075, 1], 34),
    ])
    result["hindleg_far"] = field("hindleg_far", ["root", "thigh_far", "shin_far", "foot_far"], [
        ([131, 192], [0, 1], 18), ([139, 203], [0, 1], 19), ([132, 207], [0, 1], 10),
    ])
    result["neck"] = field("neck", ["torso", "neck", "head"], [
        ([84, 191], [0, -1], 24), ([81, 170], [0, -1], 14),
    ])
    result["tail"] = field("tail", ["torso", "tail_base", "tail_mid", "tail_tip"], [
        ([151, 188], [1, 0], 16), ([188, 200], [0.7, 1], 24), ([184, 225], [0, 1], 12),
    ])
    return result


def assemble():
    source = Image.open(SOURCE).convert("RGBA")
    spec = read(DEFINITION)
    layout = read(BASELINE / "layouts/front.json")
    joints = layout["joints"]
    if set(joints) != set(spec["joints"]):
        raise ValueError("Registration must retain every production joint")
    for name, point in spec["joints"].items():
        joints[name]["position"] = point

    ownership = CASE / "source/front_drr07_ownership.json"
    write(ownership, {"priority_polygons": spec["ownership"]})
    PROOF_DIR.mkdir(parents=True, exist_ok=True)
    parts = []
    visible = {}
    with tempfile.TemporaryDirectory(dir=PROOF_DIR) as temp:
        split = Path(temp) / "segmented"
        result = segment(SOURCE, ownership, split)
        shutil.copyfile(split / "ownership.png", PROOF_DIR / "ownership.png")
        if not result["ok"]:
            raise ValueError(result["unassigned_coordinates"])
        if Image.open(split / "reconstructed.png").tobytes() != source.tobytes():
            raise ValueError("Ownership changed the registered paint")
        for row in result["parts"]:
            name = row["name"]
            file = f"assets/front/{row['file']}"
            shutil.copyfile(split / row["file"], CASE / file)
            offset = row["offset"][:2]
            parts.append({"name": name, "file": file, "offset": offset,
                          "bone": PART_BONES.get(name, name), "z_index": LAYERS.index(name)})
            visible[name] = Image.new("RGBA", source.size)
            visible[name].paste(Image.open(CASE / file), tuple(offset))
    for name, (bone, box, covers) in spec["hidden"].items():
        hidden = Image.new("RGBA", source.size)
        for cover in covers:
            hidden.alpha_composite(visible[cover])
        donor = hidden.crop(box)
        mask = donor.getchannel("A").point(lambda alpha: 255 if alpha == 255 else 0)
        paint = Image.new("RGBA", donor.size)
        paint.paste(donor, (0, 0), mask)
        if not paint.getbbox():
            raise ValueError(f"No approved opaque donor pixels in {name}")
        file = f"assets/front/{name}.png"
        paint.save(CASE / file)
        parts.append({"name": name, "file": file, "offset": box[:2],
                      "bone": bone, "z_index": LAYERS.index(name)})

    recipes = skin_fields(joints)
    meshes = [skin_mesh(part, Image.open(CASE / part["file"]).size, recipes[part["name"]])
              for part in parts if part["name"] in recipes]
    rest = "assets/front/rest.png"
    composed = Image.new("RGBA", source.size)
    for part in sorted(parts, key=lambda part: part["z_index"]):
        composed.alpha_composite(Image.open(CASE / part["file"]), tuple(part["offset"]))
    if composed.tobytes() != source.tobytes():
        raise ValueError("Hidden material affects the registered rest")
    shutil.copyfile(SOURCE, CASE / rest)
    marks = spec["landmarks"]
    marks["floor_contacts"] = {foot: joints[foot]["position"] for foot in FEET}
    for foot in FEET:
        silhouette = visible[foot].getchannel("A")
        left, top, right, bottom = silhouette.getbbox()
        sole = [(x + 0.5, y + 0.5) for y in range(max(top, bottom - 3), bottom)
                for x in range(left, right) if silhouette.getpixel((x, y))]
        marks["sole_" + foot] = [sum(axis) / len(sole) for axis in zip(*sole)]
    marks["tail_floor"] = [158, 243]
    front_height = source.getbbox()[3] - source.getbbox()[1]
    old_bounds = Image.open(BASELINE / "assets/front/rest.png").getbbox()
    write(LAYOUT, {"canvas_size": [255, 255], "facing": "front", "joints": joints,
                   "landmarks": marks, "parts": parts, "joint_meshes": meshes,
                   "rest_source": rest, "rest_source_sha256": digest(CASE / rest),
                   "front_height_ratio": front_height / (old_bounds[3] - old_bounds[1])})
    for file in (CASE / "assets/front").glob("*.png"):
        if file.stem not in {part["name"] for part in parts} | {"rest"}:
            file.unlink()
            file.with_suffix(".png.import").unlink(missing_ok=True)
    (CASE / "recipes").mkdir(exist_ok=True)
    write(CASE / "recipes/front_drr07_skin.json", recipes)
    print(f"DRR07 REGISTERED BIND PIXELS PASS parts={len(parts)} meshes={len(meshes)}")


def action(duration, contact):
    return {"frames": round(duration * 60), "duration": duration, "loop": False,
            "phase_curve": [[0, 0], [contact * .75, .30], [contact * .90, .42],
                            [contact, .55], [contact + (1 - contact) * .30, .68], [1, 1]]}


def main():
    assemble()
    config = read(CASE / "cutout.json")
    config["clips"]["walk"].update(duration=.96, frames=58)
    config["clips"].update(
        claw=action(.90, .42),
        breath={"frames": 78, "duration": 1.30, "loop": False,
                "phase_curve": [[0, 0], [4 / 30 * .65, .30], [4 / 30 * .85, .42],
                                [4 / 30, .55], [8 / 30, .68], [1, 1]]},
        charge=action(1.10, .38), call=action(1.10, .50),
        roar={"frames": 114, "duration": 1.9, "loop": False},
        hit={"frames": 23, "duration": .36, "loop": False},
        death={"frames": 40, "duration": .64232, "loop": False},
    )
    config["rigid_bones"] = sorted(set(config["rigid_bones"]) | {"wing_far", "wing_near", "tail_tip"})
    config["sources"] = sorted(set(config["sources"]) | {
        "source/front_drr07_registered.png", "source/front_drr07_ownership.json",
        "source/front_drr07_fit.json", "recipes/front_drr07_skin.json",
    })
    config["source_baseline"].update(
        kind="case_fork", source_case="experiments/cutouts/zekarion/feedback_v02",
        files=case_hashes(BASELINE),
    )
    config["source_baseline"]["playback_timing"] = "DRR07 front authoring uses the brief's authored durations and result phase curves. The rear runtime and inherited live travel clock remain on the production timeline."
    write(CASE / "cutout.json", config)


if __name__ == "__main__":
    main()
