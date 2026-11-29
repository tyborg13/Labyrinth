#!/usr/bin/env python3
"""Split the approved front and build the reusable anatomy registration."""
import shutil
import sys
import tempfile

from PIL import Image, ImageChops

from process_source import CASE, ROOT, digest, read, write

sys.path.insert(0, str(ROOT / "tools"))
from cutout_pipeline.assets import segment, skin_mesh

SOURCE = CASE / "source/front_drr04_registered.png"
LAYOUT = CASE / "layouts/front.json"
UNIT = ROOT / "assets/units/noctyrax_cutout"
PROOF_DIR = ROOT / "output/drr04"
DEFINITION = ROOT / "tools/drr04/front_registration.json"
LEGS = ("fore_near", "fore_far", "hind_near", "hind_far")
LAYERS = ("hidden_torso", "hidden_wing_far", "wing_far", "hidden_wing_near", "wing_near",
          "tail", "tail_blade", "hind_far", "claw_hind_far", "fore_far", "claw_fore_far",
          "torso", "hidden_neck", "neck", "hind_near", "claw_hind_near", "fore_near",
          "claw_fore_near", "head")


def vector(a, b):
    return [right - left for left, right in zip(a, b)]


def recipe(bones, bands):
    return {"grid": [2, 2], "bones": bones, "bands": [
        {"center": center, "axis": axis, "width": width} for center, axis, width in bands
    ]}


def fields(joints):
    point = lambda bone: joints[bone]["position"]
    result = {}
    for leg in LEGS:
        bones = ["body", *(f"{name}_{leg}" for name in ("upper", "lower", "claw"))]
        a, b, c = map(point, bones[1:])
        axis = vector(a, c)
        result[leg] = recipe(bones, [(a, axis, 20), (b, axis, 22), (c, axis, 16)])
    result["neck"] = recipe(["body", "neck", "head"],
                            [([99, 161], [0, -1], 26), ([84, 143], [-1, -1], 14)])
    result["hidden_neck"] = result["neck"]
    result["tail"] = recipe(["body", "tail", "tail_mid", "tail_tip"], [
        ([156, 185], [1, 0], 24), ([185, 199], [1, 1], 24), ([177, 230], [-1, 1], 20)])
    for name, field in result.items():
        field.setdefault("name", "neck" if name == "hidden_neck" else name)
    return result


def build():
    source = Image.open(SOURCE).convert("RGBA")
    spec = read(DEFINITION)
    layout = read(UNIT / "front.json")
    joints = layout["joints"]
    if set(joints) != set(spec["joints"]):
        raise ValueError("The front registration must retain all production bone IDs")
    for name, point in spec["joints"].items():
        joints[name]["position"] = point
    ownership = CASE / "source/front_drr04_ownership.json"
    write(ownership, {"priority_polygons": spec["ownership"]})
    parts = []
    visible = {}
    PROOF_DIR.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=PROOF_DIR) as temp:
        split = type(PROOF_DIR)(temp) / "segmented"
        result = segment(SOURCE, ownership, split)
        if not result["ok"]:
            raise ValueError(result["unassigned_coordinates"])
        if Image.open(split / "reconstructed.png").tobytes() != source.tobytes():
            raise ValueError("Ownership changed the registered pixels")
        shutil.copyfile(split / "ownership.png", PROOF_DIR / "ownership.png")
        for row in result["parts"]:
            name = row["name"]
            file = f"assets/front/{row['file']}"
            shutil.copyfile(split / row["file"], CASE / file)
            bone = (f"upper_{name}" if name in LEGS else
                    {"torso": "body", "tail_blade": "tail_tip"}.get(name, name))
            parts.append({"name": name, "file": file, "offset": row["offset"][:2],
                          "bone": bone, "z_index": LAYERS.index(name)})
            visible[name] = Image.new("RGBA", source.size)
            visible[name].paste(Image.open(CASE / file), row["offset"][:2])
    for name, (bone, box, covers) in spec["hidden"].items():
        hidden = Image.new("RGBA", source.size)
        for cover in covers:
            hidden.alpha_composite(visible[cover])
        paint = hidden.crop(box)
        # Fill belongs behind an opaque painted cover at bind. Keep its RGB
        # exactly from the registered painting and omit the translucent fringe.
        paint.putalpha(paint.getchannel("A").point(lambda alpha: 255 if alpha == 255 else 0))
        paint.paste((0, 0, 0, 0), mask=paint.getchannel("A").point(lambda alpha: 255 - alpha))
        if not paint.getbbox():
            raise ValueError(f"No approved donor pixels in {name}")
        file = f"assets/front/{name}.png"
        paint.save(CASE / file)
        parts.append({"name": name, "file": file, "offset": list(box[:2]),
                      "bone": bone, "z_index": LAYERS.index(name)})
    recipes = fields(joints)
    meshes = [skin_mesh(part, Image.open(CASE / part["file"]).size, recipes[part["name"]])
              for part in parts if part["name"] in recipes]
    rest = "assets/front/rest.png"
    shutil.copyfile(SOURCE, CASE / rest)
    composed = Image.new("RGBA", source.size)
    for part in sorted(parts, key=lambda part: part["z_index"]):
        composed.alpha_composite(Image.open(CASE / part["file"]), tuple(part["offset"]))
    if ImageChops.difference(source, composed).convert("RGB").getbbox() or source.getchannel("A").tobytes() != composed.getchannel("A").tobytes():
        raise ValueError("Hidden material affects the registered rest")
    old_height = 244  # Production front alpha bounds in drr-01.
    front_height = source.getbbox()[3] - source.getbbox()[1]
    write(LAYOUT, {"canvas_size": [255, 255], "facing": "front", "joints": joints,
                   "landmarks": spec["landmarks"], "parts": parts, "joint_meshes": meshes,
                   "rest_source": rest, "rest_source_sha256": digest(CASE / rest),
                   "front_height_ratio": front_height / old_height})
    for file in (CASE / "assets/front").glob("*.png"):
        if file.stem not in {part["name"] for part in parts} | {"rest"}:
            file.unlink()
    write(CASE / "recipes/front_drr04_skin.json", recipes)
    print(f"DRR04 REGISTERED BIND PIXELS PASS parts={len(parts)} meshes={len(meshes)}")


def main():
    build()
    config = read(CASE / "cutout.json")
    config["clips"]["walk"]["duration"] = 0.85
    config["clips"]["breath"].update(duration=1.2, phase_curve=[
        [0, 0], [0.12, 0.30], [0.18, 0.5], [0.66, 0.63], [1, 1]])
    for clip, duration in (("coil", 1.2), ("eclipse", 1.6)):
        config["clips"][clip].update(duration=duration, phase_curve=[[0, 0], [0.38, 0.5], [1, 1]])
    config["clips"].update(roar={"frames": 115, "duration": 1.9, "loop": False},
                           hit={"frames": 23, "duration": 0.36, "loop": False},
                           death={"frames": 40, "duration": 0.64232, "loop": False})
    config["rigid_bones"] = sorted(set(config["rigid_bones"] + ["tail_tip", "wing_far_tip", "wing_near_tip"]))
    additions = ["source/front_drr04_registered.png", "source/front_drr04_ownership.json",
                 "source/front_drr04_fit.json", "recipes/front_drr04_skin.json"]
    config["sources"] = sorted(set(config["sources"] + additions))
    write(CASE / "cutout.json", config)


if __name__ == "__main__":
    main()
