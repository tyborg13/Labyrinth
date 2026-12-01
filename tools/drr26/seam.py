"""Measure the rear silhouette seams against the drr-22 paint stack."""
import argparse
import hashlib
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

from raster import Raster
from rear import REMOVED
from source import HERE, REFERENCE, gate, read

BASE = REFERENCE / "assets/units/vaeloryx_cutout"
DIRECTOR = HERE / "director"
MOTION_EDITS = HERE / "motion_edits.json"
TARGET = DIRECTOR / "rear_rest_fore_target.png"
EDITS = DIRECTOR / "rear_rest_fore_edits.json"
EDITABLE = ("wing_near", "fore_near", "claw_fore_near", "torso")
FALLBACK = ("socket_fore_near", "socket_claw_fore_near", "wing_near_tip")
LIMIT = (140, 140, 215, 215)
RADIUS = 3
MIN_DARK_LUMA = 50
LUMA_WEIGHTS = (299, 587, 114)
LUMA_SCALE = 1000
NEIGHBOURS = ((0, -1), (0, 1), (-1, 0), (1, 0))


def rgba(path):
    return np.array(gate.rgba(path))


def plain_sha(pixels):
    return hashlib.sha256(pixels.tobytes()).hexdigest()


def rest_stack(layout, pixels):
    shape = tuple(reversed(layout["canvas_size"]))
    owner = np.zeros(shape, dtype=np.int16)
    image = np.zeros((*shape, 4), dtype=np.uint8)
    for index, part in enumerate(layout["parts"], 1):
        texels = pixels[part["name"]]
        x, y = part["offset"]
        h, w = texels.shape[:2]
        opaque = texels[..., 3] > 0
        image[y:y+h, x:x+w][opaque] = texels[opaque]
        owner[y:y+h, x:x+w][opaque] = index
    return image, owner


def silhouette(pixels, region):
    opaque = pixels[..., 3] > 0
    rgb = pixels[..., :3].astype(np.int32)
    luma = sum(rgb[..., channel] * weight for channel, weight in enumerate(LUMA_WEIGHTS))
    dark = opaque & (luma < MIN_DARK_LUMA * LUMA_SCALE)
    interior, adjacent_dark = opaque.copy(), dark.copy()
    for dx, dy in NEIGHBOURS:
        interior &= np.roll(opaque, (dy, dx), axis=(0, 1))
        adjacent_dark |= np.roll(dark, (dy, dx), axis=(0, 1))
    edge = region & opaque & ~interior
    return edge, edge & ~adjacent_dark


def dilate(mask):
    return np.asarray(Image.fromarray(mask.astype(np.uint8)).filter(ImageFilter.MaxFilter(2 * RADIUS + 1))).astype(bool)


def load_stack(root):
    layout = read(root / "rear.json")
    layout["parts"].sort(key=lambda part: part["z_index"])
    return layout, {part["name"]: rgba(root / part["file"]) for part in layout["parts"]}


def make_paints(layout, pixels):
    meshes = {mesh["replaces_part"]: mesh for mesh in layout["joint_meshes"]}
    return [Raster(part, meshes.get(part["name"]), layout["joints"], pixels[part["name"]])
            for part in layout["parts"]]


def frame_rows(live, authored, clip, reflection):
    view = "rear_" + reflection
    factor = live["fight"][view]["placement"]["rect"][2] / CELL_SOURCE
    scale = np.array([factor if reflection == "l" else -factor, factor])
    if clip.startswith("walk_"):
        rows = live["walk"][view + clip[4:]]["poses"]
    elif clip == "turn":
        rows = live["turn"][view]
    else:
        rows = authored[clip]
    return scale, rows


CELL_SOURCE = 255


def fail_first(reference=BASE):
    base, base_pixels = load_stack(reference)
    layout, pixels = retained_stack(base, base_pixels)
    old, _ = rest_stack(layout, pixels)
    far = {name: p if name in REMOVED else np.zeros_like(p) for name, p in base_pixels.items()}
    mask = dilate(rest_stack(base, far)[0][..., 3] > 0)
    edge, seam = silhouette(old, mask)
    print(f"DRR27 SEAM unedited clip=rest reflection=l edge_px={edge.sum()} "
          f"unoutlined={seam.sum()} {'FAIL' if seam.any() else 'PASS'}")
    return int(seam.any())


def retained_stack(layout, pixels):
    return ({**layout, "parts": [row for row in layout["parts"] if row["name"] not in REMOVED]},
            {name: value.copy() for name, value in pixels.items() if name not in REMOVED})


def director_rest_edits(layout, pixels):
    rest, owner = rest_stack(layout, pixels)
    target = rgba(TARGET)
    recipe = read(EDITS)
    if plain_sha(target) != recipe["rest_target_pixel_sha256"]:
        raise ValueError("Director rest target digest changed")
    outline = tuple(bytes.fromhex(recipe["outline_rgb"].removeprefix("#"))) + (255,)
    for edit in recipe["edits"]:
        x, y = edit["x"], edit["y"]
        part_index = owner[y, x] - 1
        part = layout["parts"][part_index]
        start_x, start_y = part["offset"]
        before = rest[y, x].tolist()
        if not inside(x, y) or len(edit["from"]) not in (3, 4) or before[:len(edit["from"])] != edit["from"]:
            raise ValueError(f"Director source pixel or edit bounds differ at {(x, y)}")
        if part["name"] != edit["part"]:
            raise ValueError(f"Director ownership differs at {(x, y)}: {edit['part']} vs {part['name']}")
        pixels[part["name"]][y-start_y, x-start_x] = outline if edit["op"] == "outline" else (0, 0, 0, 0)
    if not np.array_equal(rest_stack(layout, pixels)[0], target):
        raise ValueError("The director's per-part edits do not reproduce the rest target")


def inside(x, y):
    left, top, right, bottom = LIMIT
    return left <= x <= right and top <= y <= bottom


def motion_edits(layout, pixels):
    target, owner = rest_stack(layout, pixels)
    parts = {part["name"]: (index, part) for index, part in enumerate(layout["parts"], 1)}
    outline = tuple(bytes.fromhex(read(EDITS)["outline_rgb"].removeprefix("#"))) + (255,)
    for edit in read(MOTION_EDITS):
        name, x, y = edit["part"], edit["x"], edit["y"]
        index, part = parts[name]
        if name not in EDITABLE + FALLBACK or not inside(x, y) or owner[y, x] <= index:
            raise ValueError(f"Motion edit is outside the allowed hidden paint: {edit}")
        ox, oy = part["offset"]
        image = pixels[name]
        u, v = x - ox, y - oy
        if not (0 <= u < image.shape[1] and 0 <= v < image.shape[0]):
            raise ValueError(f"Motion edit extends its crop: {edit}")
        if edit["op"] == "outline" and image[v, u, 3] == 255:
            image[v, u] = outline
        elif edit["op"] == "fill" and image[v, u, 3] == 0:
            sx, sy = edit["donor"]
            if (sx - x, sy - y) not in NEIGHBOURS or image[sy - oy, sx - ox, 3] != 255:
                raise ValueError(f"Invalid adjacent fill source: {edit}")
            image[v, u] = image[sy - oy, sx - ox]
        else:
            raise ValueError(f"Motion edit type and source alpha differ: {edit}")
    if not np.array_equal(rest_stack(layout, pixels)[0], target):
        raise ValueError("Motion repair affects the director's rest target")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check-reference", type=Path)
    args = parser.parse_args()
    if args.check_reference is None:
        return fail_first()
    root = args.check_reference / "assets/units/vaeloryx_cutout"
    layout, pixels = load_stack(root)
    retained, kept = retained_stack(layout, pixels)
    director_rest_edits(retained, kept)
    if not np.array_equal(rest_stack(layout, pixels)[0], rgba(root / "rear/rest.png")):
        raise ValueError("Reference rear rest differs from its assembled layers")
    print("DRR27 CAPTURE REFERENCE rest=MATCH target_inputs=MATCH")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
