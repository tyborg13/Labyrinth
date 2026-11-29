#!/usr/bin/env python3
"""Register the approved paintings and build editable ownership, socket and skin assets."""
import hashlib
import json
import math
import shutil
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

from process_sources import CASE, JOB, ROOT

sys.path.insert(0, str(ROOT / "tools"))
from cutout_pipeline.assets import segment, skin_mesh

VIEWS = ("front", "rear")
BASELINE_REST = CASE.parent / "feedback_v02/assets/front/rest.png"
SIZE_TOLERANCE = 0.03
SOCKET_PARENT = {
    "neck_socket": "torso", "wing_socket_near": "torso", "wing_socket_far": "torso",
    "arm_socket_near": "torso", "arm_socket_far": "torso", "hip_fill_near": "hip_near",
    "hip_fill_far": "hip_far", "tail_socket": "pelvis", "pelvic_bridge": "pelvis",
}
PARENTS = {
    "root": None, "pelvis": "root", "torso": "pelvis", "head": "torso",
    "wing_near": "torso", "wing_far": "torso", "arm_near": "torso",
    "talon_near": "arm_near", "arm_far": "torso", "talon_far": "arm_far",
    "hip_near": "pelvis", "knee_near": "hip_near", "foot_near": "knee_near",
    "hip_far": "pelvis", "knee_far": "hip_far", "foot_far": "knee_far", "tail": "pelvis",
}
LAYERS = {
    "front": ("wing_far", "arm_far", "talon_far", "leg_far", "foot_far", "torso",
              "leg_near", "foot_near", "head", "wing_near", "arm_near", "talon_near", "tail"),
    "rear": ("arm_near", "talon_near", "arm_far", "talon_far", "wing_near", "torso",
             "wing_far", "head", "leg_near", "foot_near", "leg_far", "foot_far", "tail"),
}


def write_json(path, data):
    path.write_text(json.dumps(data, indent=2) + "\n")


def register(view, source, height):
    """Fit the rear as one painting; no isolated part is resized or reflected."""
    bounds = source.getbbox()
    if view == "front":
        return source, lambda point: list(point)
    x, y, right, bottom = bounds
    scale = height / (bottom - y)
    width = round((right - x) * scale)
    offset = (128 - width // 2, bottom - height)
    result = Image.new("RGBA", source.size)
    result.paste(source.crop(bounds).resize((width, height), Image.Resampling.NEAREST), offset)

    def remap(point):
        return [round(origin + (value - start) * scale, 3)
                for origin, value, start in zip(offset, point, (x, y))]

    return result, remap


def masked_crop(image, polygon):
    mask = Image.new("1", image.size)
    ImageDraw.Draw(mask).polygon(polygon, fill=1)
    paint = Image.new("RGBA", image.size)
    paint.paste(image, mask=mask)
    return paint, paint.getbbox()


def vector(a, b):
    return [right - left for left, right in zip(a, b)]


def leg_field(joints, side, view):
    hip, knee, foot = (joints[f"{bone}_{side}"]["position"] for bone in ("hip", "knee", "foot"))
    foot_width = 36 if view == "rear" and side == "far" else 20
    return {
        "name": f"hind_leg_{side}",
        "grid": [2, 1],
        "bones": ["pelvis", f"hip_{side}", f"knee_{side}", f"foot_{side}"],
        "bands": [
            {"center": hip, "axis": vector(hip, foot), "width": 28},
            {"center": knee, "axis": vector(hip, foot), "width": 26},
            {"center": [(knee[0] + foot[0]) / 2, (knee[1] + foot[1]) / 2],
             "axis": vector(knee, foot), "width": foot_width},
        ],
    }


def build(view, height, idle_ratio, anatomy):
    definition = anatomy[view]
    source, remap = register(view, Image.open(JOB / view / "processed.png").convert("RGBA"), height)
    assets = CASE / "assets" / view
    registered = CASE / "source" / f"{view}_registered.png"
    source.save(registered)
    ownership = CASE / "source" / f"{view}_ownership.json"
    polygon = lambda poly: [tuple(round(v) for v in remap(point)) for point in poly]
    write_json(ownership, {"priority_polygons": [
        (name, polygon(points)) for name, points in definition["priority_polygons"]
    ]})
    joints = {bone: {"position": remap(definition[bone]), "parent": parent} for bone, parent in PARENTS.items()}
    landmarks = {name: remap(point) for name, point in definition["landmarks"].items()}
    joints["root"]["position"] = [round((near + far) / 2, 3)
                                   for near, far in zip(landmarks["sole_near"], landmarks["sole_far"])]
    layers = {name: index for index, name in enumerate(LAYERS[view])}
    parts = []
    with tempfile.TemporaryDirectory(dir=ROOT / "tools/drr01") as scratch:
        segmentation = Path(scratch) / "segmented"
        segmented = segment(registered, ownership, segmentation)
        if not segmented["ok"]:
            raise ValueError(f"{view}: {segmented['unassigned_coordinates']}")
        with Image.open(segmentation / "reconstructed.png") as reconstructed:
            if source.tobytes() != reconstructed.tobytes():
                raise ValueError(f"{view}: segmentation changed rest pixels")
        for part in segmented["parts"]:
            name = part["name"]
            shutil.copyfile(segmentation / part["file"], assets / part["file"])
            parts.append({
                "name": name, "file": f"assets/{view}/{part['file']}", "offset": part["offset"],
                "bone": name.replace("leg_", "hip_"), "z_index": layers[name],
            })
    for name, points in definition["hidden"].items():
        paint, bounds = masked_crop(source, polygon(points))
        if bounds is None:
            raise ValueError(f"{view}: empty hidden material {name}")
        socket = name + ".png"
        paint.crop(bounds).save(assets / socket)
        parts.append({
            "name": name, "file": f"assets/{view}/{socket}", "offset": list(bounds[:2]),
            "bone": SOCKET_PARENT[name], "z_index": -2 if name == "pelvic_bridge" else -1,
        })
    meshes = []
    for part in parts:
        for side in ("near", "far"):
            if part["name"] in (f"leg_{side}", f"hip_fill_{side}"):
                with Image.open(CASE / part["file"]) as image:
                    meshes.append(skin_mesh(part, image.size, leg_field(joints, side, view)))
    source.save(assets / "rest.png")
    write_json(CASE / "layouts" / f"{view}.json", {
        "canvas_size": [255, 255], "facing": view, "joints": joints, "parts": parts,
        "landmarks": landmarks, "joint_meshes": meshes,
        "rest_source": f"assets/{view}/rest.png",
        "rest_source_sha256": hashlib.sha256((assets / "rest.png").read_bytes()).hexdigest(),
        "idle_height_ratio": idle_ratio,
        "rear_side_map": {"near": "front_far", "far": "front_near"} if view == "rear" else {},
    })
    print(f"DRR01 SOURCE {view} bbox={source.getbbox()} owned={len(segmented['parts'])} rigid={len(parts)-len(meshes)} meshes={len(meshes)}")


def main():
    anatomy = json.loads((CASE / "source/anatomy.json").read_text())
    bounds = {view: Image.open(JOB / view / "processed.png").getbbox() for view in VIEWS}
    heights = {view: bounds[view][3] - bounds[view][1] for view in VIEWS}
    above_floor = {}
    for view in VIEWS:
        soles = anatomy[view]["landmarks"]
        above_floor[view] = (soles["sole_near"][1] + soles["sole_far"][1]) / 2 - bounds[view][1]
    # Match height above the support plane while staying within the brief's
    # full painted-height tolerance, including the longer rear tail projection.
    ideal_rear = round(heights["rear"] * above_floor["front"] / above_floor["rear"])
    rear_height = min(ideal_rear, math.floor(heights["front"] * (1 + SIZE_TOLERANCE)))
    with Image.open(BASELINE_REST) as reference:
        _, top, _, bottom = reference.getbbox()
    idle_ratio = heights["front"] / (bottom - top)
    build("front", heights["front"], idle_ratio, anatomy)
    build("rear", rear_height, idle_ratio, anatomy)


if __name__ == "__main__":
    main()
