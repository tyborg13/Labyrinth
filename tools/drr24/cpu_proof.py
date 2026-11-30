"""Rasterize production poses, check the revised ankle, and derive reflected bounds."""
import argparse
from pathlib import Path
import math
import re

import numpy as np
from PIL import Image, ImageDraw

from adoption import ROOT, read
from recut import FOOT, SHIN, CAP
import cpu_render as raster
from drr05.footprint import matrix

SHEET_CELL = (360, 326)
FLOOR = np.array([180, 222])
BIND_TOE_RUN = np.array([14, 4])
CROP_SIZE = 54
CROP_ZOOM = 4
BOUNDS_PRECISION = 4


def bounds_string(bounds):
    return "Rect2(" + ", ".join(f"{n:.4f}" for n in bounds) + ")"


def rect(limits):
    left, top, right, bottom = limits
    radius = math.ceil(max(-left, right) * BOUNDS_PRECISION) / BOUNDS_PRECISION
    top = math.floor(top * BOUNDS_PRECISION) / BOUNDS_PRECISION
    bottom = math.ceil(bottom * BOUNDS_PRECISION) / BOUNDS_PRECISION
    return (-radius, top, radius * 2, bottom - top)


def paints_for(project, view):
    raster.UNIT = project / "assets/units/vyraketh_cutout"
    layout = read(raster.UNIT / (view + ".json"))
    meshes = {row["replaces_part"]: row for row in layout["joint_meshes"]}
    paint = [raster.Raster(row, meshes.get(row["name"]), layout["joints"]) for row in layout["parts"]]
    return layout, paint


def measure(project, samples, pixels_per_art, output=None):
    results = {}
    checks_pass = True
    for view in ("front", "rear"):
        layout, paints = paints_for(project, view)
        profile = (project / "scripts/actor_presentation.gd").read_text()
        registration = re.search(r'"vyraketh": \{"front": Vector2\(([^)]*)\), "rear": Vector2\(([^)]*)\)', profile)
        anchor = np.fromstring(registration[1 if view == "front" else 2], sep=",")
        limits = np.array([np.inf, np.inf, -np.inf, -np.inf])
        sheet = None
        if view == "rear" and output is not None:
            output.mkdir(parents=True, exist_ok=True)
            sheet = Image.new("RGB", (3 * SHEET_CELL[0], len(samples[view]) * SHEET_CELL[1]), "#252025")
        for clip_index, (clip, frames) in enumerate(samples[view].items()):
            worst = (-1, None, None, None)
            gaps = []
            selected = [0, len(frames)//2, len(frames)-1]
            for index, sample in enumerate(frames):
                bones = {name: matrix(value) for name, value in sample["bones"].items()}
                source, _ = raster.compose(paints, bones, anchor, 1.0)
                bounds = np.asarray(source.getbbox()) - np.tile(FLOOR, 2)
                # Raster bounds are already conservative screen pixel-cell
                # edges. The production envelope adds its usual 8 px margin.
                limits[:2] = np.minimum(limits[:2], bounds[:2])
                limits[2:] = np.maximum(limits[2:], bounds[2:])
                if sheet is None:
                    continue
                picture, layers = raster.compose(paints, bones, anchor, pixels_per_art)
                foot = layers[FOOT]
                attached = raster.touches(foot, layers[SHIN]) or (
                    raster.touches(foot, layers[CAP]) and raster.touches(layers[CAP], layers[SHIN]))
                forward = BIND_TOE_RUN @ bones[FOOT][0]
                if not attached or forward[0] <= 0:
                    gaps.append(index)
                shin = bones["bend_hind_far"][0]
                angle = abs(math.atan2(shin[0, 1], shin[0, 0]))
                if angle > worst[0]:
                    ankle = (bones[FOOT][1] - anchor) * pixels_per_art + FLOOR
                    worst = (angle, index, picture, ankle)
                for column, chosen in enumerate(selected):
                    if index != chosen:
                        continue
                    offset = (column * SHEET_CELL[0], clip_index * SHEET_CELL[1])
                    sheet.paste(picture, offset, picture)
                    ImageDraw.Draw(sheet).text((offset[0] + 8, offset[1] + 8),
                                               f"{clip} · {index}/{len(frames) - 1}", fill="white")
            if sheet is not None:
                angle, index, picture, center = worst
                left, top = np.rint(center - CROP_SIZE / 2).astype(int)
                crop = picture.crop((left, top, left + CROP_SIZE, top + CROP_SIZE))
                crop.resize((CROP_SIZE * CROP_ZOOM,) * 2, Image.Resampling.NEAREST).save(
                    output / f"ankle_{clip}_{index:03d}_4x.png")
                print(f"DRR24 CLIP {clip} frames={len(frames)} max_shin_rotation={angle:.6f}rad "
                      f"ankle_failures={len(gaps)} {'PASS' if not gaps else 'FAIL'}")
                if gaps:
                    print(f"DRR24 CLIP {clip} failed_frames={','.join(map(str, gaps))}")
                checks_pass &= not gaps
        results[view] = rect(limits)
        if sheet is not None:
            sheet.save(output / "rear_cpu_contact.png")
    return results, checks_pass


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base", required=True, type=Path)
    parser.add_argument("--old", required=True, type=Path)
    parser.add_argument("--new", required=True, type=Path)
    parser.add_argument("--fight-scale", required=True, type=float)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    raster.CELL, raster.FLOOR = SHEET_CELL, FLOOR
    baseline, _ = measure(args.base, read(args.old), args.fight_scale)
    current, passed = measure(ROOT, read(args.new), args.fight_scale, args.output)
    for view in current:
        print(f"DRR24 BOUNDS facing={view} rect={bounds_string(baseline[view])} -> {bounds_string(current[view])}")
    radius = max(current[view][2] / 2 for view in current)
    top = min(current[view][1] for view in current)
    bottom = max(current[view][1] + current[view][3] for view in current)
    path = ROOT / "scripts/actor_presentation.gd"
    updated = bounds_string((-radius, top, radius * 2, bottom - top))
    pattern = r'"vyraketh": Rect2\(([^)]*)\)'
    historical = tuple(float(n) for n in re.search(
        pattern, (args.base / "scripts/actor_presentation.gd").read_text())[1].split(","))
    margin = 8.0  # ActorPresentation.body_envelope().
    x, y, w, h = historical
    inside = -radius >= x - margin and top >= y - margin and radius <= x + w + margin and bottom <= y + h + margin
    installed = tuple(float(n) for n in re.search(pattern, path.read_text())[1].split(","))
    print(f"DRR24 BOUNDS sampled_union={updated} inside base.grow(8)={str(inside).lower()}")
    return int(not (passed and inside and installed == historical))


if __name__ == "__main__":
    raise SystemExit(main())
