#!/usr/bin/env python3
"""Split the approved front and build the reusable anatomy registration."""
import shutil
import sys
import tempfile

from PIL import Image, ImageChops

from process_source import CASE, ROOT, digest, read, write

sys.path.insert(0, str(ROOT / "tools"))
from cutout_pipeline.assets import segment, skin_mesh

SOURCE = CASE / "source/front_drr06_registered.png"
LAYOUT = CASE / "layouts/front.json"
UNIT = ROOT / "assets/units/vyraketh_cutout"
PROOF_DIR = ROOT / "output/drr06"
DEFINITION = ROOT / "tools/drr06/front_registration.json"
LEGS = ("fore_near", "fore_far", "hind_near", "hind_far")
LAYERS = (
    "socket_wing_far", "wing_far", "socket_tail", "tail", "tail_spade",
    "socket_hind_far", "hind_far", "claw_hind_far",
    "socket_fore_far", "fore_far", "claw_fore_far", "socket_neck", "torso",
    "socket_wing_near", "wing_near", "socket_hind_near", "hind_near", "claw_hind_near",
    "socket_fore_near", "fore_near", "claw_fore_near",
    "neck", "mouth_lining", "head", "jaw",
)
BASELINE = CASE.parent / "feedback_seams_v03"


def vector(a, b):
    return [right - left for left, right in zip(a, b)]


def recipe(bones, bands):
    return {"grid": [2, 2], "bones": bones, "bands": [
        {"center": center, "axis": axis, "width": width} for center, axis, width in bands
    ]}


def fields(joints):
    def point(bone):
        return joints[bone]["position"]

    result = {}
    for leg in LEGS:
        bones = ["body", leg, f"bend_{leg}", f"claw_{leg}"]
        hip, knee, claw = map(point, bones[1:])
        axis = vector(hip, claw)
        # The paw collar reaches its rigid basis at the painted wrist seam.
        collar = [claw[0], claw[1] - 7]
        result[leg] = recipe(bones, [(hip, axis, 24), (knee, axis, 26), (collar, axis, 18)])
        if leg == "hind_far":
            # The occluded thigh runs more vertically than the hip-to-paw
            # vector. Use a broader collar so the tucked knee does not fold.
            result[leg] = recipe(bones, [(hip, [0, 1], 22),
                                        ([103, 173], [-0.65, 1], 34),
                                        ([98, 196], [0, 1], 40)])
        result["socket_" + leg] = result[leg]
        result[leg]["name"] = leg
    result["neck"] = recipe(["body", "neck", "head"], [
        ([99, 151], [-1, -0.25], 30), ([80, 146], [-1, -0.3], 24)])
    result["tail"] = recipe(["body", "tail", "tail_tip"], [
        ([176, 174], [1, 0.4], 21), ([174, 227], [-1, 0.3], 24)])
    for name, field in result.items():
        field.setdefault("name", name)
    return result

def build():
    source = Image.open(SOURCE).convert("RGBA")
    spec = read(DEFINITION)
    layout = read(BASELINE / "layouts/front_attachments_v3.json")
    joints = layout["joints"]
    if set(joints) != set(spec["joints"]):
        raise ValueError("The front registration must retain all production bone IDs")
    for name, point in spec["joints"].items():
        joints[name]["position"] = point
    ownership = CASE / "source/front_drr06_ownership.json"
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
            bone = {"torso": "body", "tail_spade": "tail_tip"}.get(name, name)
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
    old_bounds = Image.open(BASELINE / "source/front_registered.png").getbbox()
    old_height = old_bounds[3] - old_bounds[1]
    marks = spec["landmarks"]
    marks["support_pivots"] = {leg: joints[f"claw_{leg}"]["position"] for leg in LEGS}
    marks["projection"] = layout.get("landmarks", {}).get("projection", "2:1")
    for leg in LEGS:
        points = [(x + 0.5, y + 0.5) for y in range(source.height) for x in range(source.width)
                  if visible[f"claw_{leg}"].getpixel((x, y))[3]]
        bottom = max(y for _, y in points)
        sole = [point for point in points if point[1] > bottom - 3]
        marks[f"sole_{leg}"] = [sum(axis) / len(sole) for axis in zip(*sole)]
    front_height = source.getbbox()[3] - source.getbbox()[1]
    write(LAYOUT, {"canvas_size": [255, 255], "facing": "front", "joints": joints,
                   "landmarks": marks, "parts": parts, "joint_meshes": meshes,
                   "rest_source": rest, "rest_source_sha256": digest(CASE / rest),
                   "front_height_ratio": front_height / old_height})
    for file in (CASE / "assets/front").glob("*.png"):
        if file.stem not in {part["name"] for part in parts} | {"rest"}:
            file.unlink()
    write(CASE / "recipes/front_drr06_skin.json", recipes)
    print(f"DRR06 REGISTERED BIND PIXELS PASS parts={len(parts)} meshes={len(meshes)}")


def main():
    build()
    config = read(CASE / "cutout.json")
    config["layouts"]["front"] = "layouts/front.json"
    config["clips"].update(roar={"frames": 115, "duration": 1.9, "loop": False},
                           hit={"frames": 23, "duration": 0.36, "loop": False},
                           death={"frames": 40, "duration": 0.64232, "loop": False})
    config["rigid_bones"] = sorted(set(config["rigid_bones"] + ["tail_tip", "jaw"]))
    for obsolete in ("front_attachments_v3.json", "front_skinned_v2.json"):
        (CASE / "layouts" / obsolete).unlink(missing_ok=True)
    additions = ["source/front_drr06_registered.png", "source/front_drr06_ownership.json",
                 "source/front_drr06_fit.json", "recipes/front_drr06_skin.json"]
    config["sources"] = sorted(set(path for path in config["sources"] + additions if (CASE / path).is_file()))
    write(CASE / "cutout.json", config)


if __name__ == "__main__":
    main()
