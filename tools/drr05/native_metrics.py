#!/usr/bin/env python3
"""Score paired native contact frames and produce annotated copies of the rest crops."""
import argparse
import math
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw

from footprint import INSET, PAWS, load_parts, raster, read, signed_distances

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "drr01"))
from finalize_fight import CROP_MARGIN, CROP_SCALE, images, rest_crop_rect  # noqa: E402

SIZE = (1920, 1080)
BAND = 6
RIM_EXCLUSION = 3
LUMA = np.array((0.2126, 0.7152, 0.0722))


def mask_image(polygons):
    mask = Image.new("1", SIZE)
    draw = ImageDraw.Draw(mask)
    for polygon in polygons:
        draw.polygon([tuple(point) for point in polygon], fill=1)
    return np.asarray(mask)


def mask_at(points):
    mask = np.zeros(SIZE[::-1], dtype=bool)
    indices = points.astype(int)
    x, y = indices.T
    inside = (x >= 0) & (y >= 0) & (x < SIZE[0]) & (y < SIZE[1])
    mask[y[inside], x[inside]] = True
    return mask


def part_pixels(row, name, project):
    part = row["parts"][name]
    source = project / part["path"].removeprefix("res://")
    with Image.open(source) as image:
        painted = np.asarray(image.convert("RGBA"))[..., 3] > 0
    bone = part["bone"]
    layout = {"joints": {bone: {"position": part["bind"]}}}
    return raster((bone, np.asarray(part["offset"]), painted), row["pose"], layout,
                  np.asarray(row["rect"][:2]), row["scale"])


def sprite_mask(path, rect, scale):
    with Image.open(path) as image:
        alpha = np.asarray(image.convert("RGBA"))[..., 3] > 0
    bone = "sprite"
    layout = {"joints": {bone: {"position": [0, 0]}}}
    pose = {bone: [1, 0, 0, 1, 0, 0]}
    return mask_at(raster((bone, np.zeros(2), alpha), pose, layout, np.asarray(rect[:2]), scale))


def offsets(radius):
    return [(dx, dy) for dx in range(-radius, radius + 1) for dy in range(-radius, radius + 1)
            if dx**2 + dy**2 <= radius**2]


def dilate(mask, radius):
    expanded = np.zeros_like(mask)
    y, x = np.nonzero(mask)
    for dx, dy in offsets(radius):
        new_x, new_y = x + dx, y + dy
        inside = (new_x >= 0) & (new_y >= 0) & (new_x < SIZE[0]) & (new_y < SIZE[1])
        expanded[new_y[inside], new_x[inside]] = True
    return expanded


def luminance(path):
    with Image.open(path) as image:
        rgb = np.asarray(image.convert("RGB"), dtype=np.float32) / 255
    linear = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055)**2.4)
    return np.einsum("ijk,k->ij", linear, LUMA)


def contact_samples(row, label, native, shots, project):
    subject = luminance(shots[label + "_contact.png"])
    clean = luminance(shots[label + "_clear.png"])
    body = dilate(sprite_mask(native / (label + "_alpha.png"), row["rect"], row["scale"]), RIM_EXCLUSION)
    paws = {}
    values = {}
    for name in row["parts"]:
        if name == "tail":
            continue
        pixels = part_pixels(row, name, project)
        paws[name] = mask_at(pixels)
        sole = pixels[pixels[:, 1] > pixels[:, 1].max() - 3 * row["scale"]]
        band = dilate(mask_at(sole), BAND) & ~body & ~paws[name]
        if not band.any() or clean[band].mean() <= 0:
            raise ValueError(f"{native} {label} {name}: empty or black floor sample")
        values[name] = 100 * (1 - subject[band].mean() / clean[band].mean())
    return values, np.logical_or.reduce(list(paws.values())), body, clean


def rect(mask):
    y, x = np.nonzero(mask)
    return "(0,0,0,0)" if not len(x) else f"({x.min()},{y.min()},{np.ptp(x)+1},{np.ptp(y)+1})"


def annotated_crop(directory, take, metadata, polygon):
    image = Image.open(directory / (take + "_3x.png")).convert("RGB")
    x, y, _, _ = rest_crop_rect(metadata)
    start = np.array([max(0, math.floor(x) - CROP_MARGIN), max(0, math.floor(y) - CROP_MARGIN)])
    line = [tuple(point) for point in (polygon - start) * CROP_SCALE]
    ImageDraw.Draw(image).line(line + line[:1], fill="yellow", width=1)
    image.save(directory / (take + "_3x_footprint.png"))


def measure(directory, project, side, take):
    metadata = read(directory / "take.json")
    native = metadata["contact_proof"]
    shots = images(directory)
    dragon = native["dragon"]
    view = dragon["view"]
    values, paws, body, clean = contact_samples(dragon, "dragon", directory, shots, project)
    hero, _, _, _ = contact_samples(native["hero"], "hero", directory, shots, project)
    whelp, _, _, _ = contact_samples(native["whelp"], "whelp", directory, shots, project)
    texture_shadow = mask_image(dragon["shadow_polygons"])
    shadow_only = luminance(shots["dragon_texture_shadow.png"])
    visible = texture_shadow & ~body & (clean > shadow_only)
    print(f"DRR05 FLOAT {side} {view} texture_shadow_rect={rect(texture_shadow)} "
          f"paws_rect={rect(paws)} shadow_visible_px={visible.sum()}")
    hero_min, whelp_min = min(hero.values()), min(whelp.values())
    failed = False
    for name, value in values.items():
        passed = value >= hero_min
        failed |= not passed
        print(f"DRR05 CONTACT {side} {view} {name} darkening={value:.3f}% "
              f"hero_min={hero_min:.3f}% whelp_min={whelp_min:.3f}% {'PASS' if passed else 'FAIL'}")
    for label, samples in (("hero", hero), ("whelp", whelp)):
        for name, value in samples.items():
            print(f"DRR05 REFERENCE {side} {view} {label} {name} darkening={value:.3f}%")
    poly = np.asarray(dragon["diamond"])
    floor = paws | mask_at(part_pixels(dragon, "tail", project))
    y, x = np.nonzero(floor)
    pixels = np.column_stack((x, y)) + 0.5
    outside = (signed_distances(pixels, poly).min(1) < INSET).sum()
    annotated_crop(directory, take, metadata, poly)
    print(f"DRR05 NATIVE {view} outside_px={outside} darkening_min={min(values.values()):.3f}% side={side}")
    return bool(failed or outside)


def project_shadow(take, project, dragon, side):
    geometry = read(take)["geometry"]
    shadow = mask_image(geometry["shadow_polygons"])
    scale = geometry["scale"]
    for view, clips in geometry["poses"].items():
        layout, masks = load_parts(project, dragon, view)
        anchor = np.array(geometry["anchor"][view])
        world = np.array(geometry["center"]) - anchor * scale
        pixels = np.concatenate([raster(masks[name], clips["rest"][0], layout, world, scale) for name in PAWS])
        rest = project / "assets/units" / (dragon + "_cutout") / view / "rest.png"
        body = sprite_mask(rest, world, scale)
        print(f"DRR05 SHADOW PROJECTION {side} {view} texture_shadow_rect={rect(shadow)} "
              f"paws_rect={rect(mask_at(pixels))} shadow_unoccluded_px={(shadow & ~body).sum()}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--release", type=Path)
    parser.add_argument("--project", type=Path, default=Path.cwd())
    parser.add_argument("--dragon", required=True)
    parser.add_argument("--shadow-projection", metavar="SIDE")
    args = parser.parse_args()
    if args.shadow_projection:
        project_shadow(args.output, args.project, args.dragon, args.shadow_projection)
        return 0
    if not args.release:
        parser.error("supply the baseline project via --release")
    findings = [
        measure(args.output / side / take, project, side, take)
        for take in ("rest_front", "rest_back")
        for side, project in (("release", args.release), ("branch", args.project))
    ]
    return int(findings[1] or findings[3])


if __name__ == "__main__":
    raise SystemExit(main())
