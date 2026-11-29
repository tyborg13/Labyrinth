#!/usr/bin/env python3
"""Write the raw-space paint guide, blockout and binary edit mask."""
import argparse
from pathlib import Path
import subprocess
from typing import NamedTuple

import numpy as np
from PIL import Image, ImageDraw

from measure import (Board, CASE, DEFAULT_GEOMETRY, PATH_DATA, ROOT, VIEWS, Registration, footprint,
                     gate, inset_vertices, owned_canvas)

ERASE = "#00FF00"
TAIL = "#7A7A86"
DIAMOND_LINE = "#FFFF00"
INSET_LINE = "#00FFFF"
OWNERSHIP_LINE = "#FFFFFF"
BOX_PAD = 8
MASK_RADIUS = 3
RAW_KEY_TOLERANCE = 40
TODO_DESIGN_front_tail = "TODO_DESIGN_front_tail"


class TailRegion(NamedTuple):
    polygons: list
    socket: np.ndarray
    outward: np.ndarray
    old: np.ndarray
    protected: np.ndarray
    strip: np.ndarray
    old_paint: np.ndarray


def stroke(points, size):
    """Piecewise linear centreline with radii interpolated between round joins."""
    mask = Image.new("L", size)
    draw = ImageDraw.Draw(mask)
    for x, y, radius in points:
        draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=255)
    for a, b in zip(points, points[1:]):
        direction = b[:2] - a[:2]
        normal = np.array((-direction[1], direction[0])) / np.linalg.norm(direction)
        draw.polygon([tuple(a[:2] + a[2] * normal), tuple(b[:2] + b[2] * normal),
                      tuple(b[:2] - b[2] * normal), tuple(a[:2] - a[2] * normal)], fill=255)
    return mask


def path_points(view):
    entry = gate.read_json(PATH_DATA).get(view)
    if entry is None or entry == TODO_DESIGN_front_tail:
        return None
    points = np.array(entry["points"], dtype=float)
    if (points.ndim != 2 or points.shape[1] != 3 or len(points) < 2 or not np.isfinite(points).all()
            or (points[:, 2] <= 0).any() or (np.diff(points[:, :2], axis=0) == 0).all(1).any()):
        raise ValueError(f"{view}: points need finite [raw x, raw y, positive full width] and distinct neighbours")
    points[:, 2] /= 2
    return points


def raw_mask(canvas, registration):
    return canvas.transform(registration.raw.size, Image.Transform.AFFINE,
                            (registration.scale[0], 0, registration.offset[0],
                             0, registration.scale[1], registration.offset[1]))


def tail_region(view, reg, board, points):
    definition = gate.read_json(CASE / "source" / f"{view}_ownership.json")
    polygons = [poly for name, poly in definition["priority_polygons"] if name == "tail"]
    cut_joint = board.layout["joints"]["tail"]["position"]
    socket = reg.raw_points(cut_joint)
    axis = points[1, :2] - points[0, :2]
    # Plane normal follows the first segment. Keep the approved stump behind
    # the plane, and let the first band overlap it through the round join.
    y, x = np.ogrid[:reg.raw.height, :reg.raw.width]
    outward = (x + 0.5 - socket[0]) * axis[0] + (y + 0.5 - socket[1]) * axis[1] >= 0
    owned = raw_mask(owned_canvas(view, {"tail"}), reg)
    non_tail = raw_mask(owned_canvas(view, set(board.parts) - set(footprint.TAILS)), reg)
    protected = np.asarray(non_tail) > 0
    old = Image.new("L", reg.raw.size)
    for polygon in polygons:
        ImageDraw.Draw(old).polygon([tuple(point) for point in reg.raw_points(np.array(polygon))], fill=255)
    # The ownership polygon also includes green. Only old painted pixels go
    # into the union, including the raw rows that never survived reduction.
    rgb = np.asarray(reg.raw.convert("RGB"), dtype=np.int16)
    paint = np.abs(rgb - [0, 255, 0]).max(2) > RAW_KEY_TOLERANCE
    old = (np.asarray(old) > 0) | (np.asarray(owned) > 0)
    # Recover the raw fringe lost to BOX binarization in the native part.
    fringe_radius = int(np.ceil(1 / reg.scale.min()))
    old_paint = gate.morphology(old, fringe_radius, dilate=True) & paint
    old = old_paint & ~protected
    seed = np.asarray(stroke(points, reg.raw.size)) > 0
    if not np.any(seed & old & ~outward):
        raise ValueError(f"{view}: start the path at the approved tail socket so it overlaps the stump")
    # Existing legs and body occlude the path. Preserve their raw paint.
    strip = seed & ~protected
    raw_box = reg.frame["raw_box"]
    if np.any(strip & ((x < raw_box[0]) | (y < raw_box[1]) | (x >= raw_box[2]) | (y >= raw_box[3]))):
        raise ValueError(f"{view}: path extends beyond the approved raw sampling frame")
    return TailRegion(polygons, socket, outward, old, protected, strip, old_paint)


def prepare(view, reg, board, points, *, region=None):
    if region is None:
        region = tail_region(view, reg, board, points)
    polygons, outward, old, new = region.polygons, region.outward, region.old, region.strip
    binary = lambda values: Image.fromarray(values.astype(np.uint8) * 255)
    union = binary(old | new)
    mask = Image.fromarray(gate.morphology(np.asarray(union) > 0, MASK_RADIUS, dilate=True).astype(np.uint8) * 255)
    x0, y0, x1, y1 = union.getbbox()
    box = [max(0, x0 - BOX_PAD), max(0, y0 - BOX_PAD), min(reg.raw.width, x1 + BOX_PAD),
           min(reg.raw.height, y1 + BOX_PAD)]
    blockout = reg.raw.copy()
    blockout.paste(ERASE, (0, 0, *reg.raw.size), binary(old & outward))
    blockout.paste(TAIL, (0, 0, *reg.raw.size), binary(new & outward))
    new_tail = binary((old & ~outward) | (new & outward))
    return polygons, new_tail, blockout, mask, box


def measure_rest(board, reg):
    linear, offset = board.raw_to_screen(reg)
    a, d, b, e = linear.ravel()
    c, f = offset
    print(f"DRR11 CHAIN {board.view} raw_to_screen=[{a:.9f},{b:.9f},{c:.9f};{d:.9f},{e:.9f},{f:.9f}]")
    contact = board.contact(board.rest, {}, "rest")
    print(f"DRR11 ROOT {board.view} radius_raw={board.root_radius_raw:g} root_px={board.root_at_rest()}")
    print(f"DRR11 TAIL_NOW {board.view} rest floor_px={contact.floor} outside_px={contact.outside} "
          f"max_outside_px={contact.outside} air_px={contact.air}")
    return linear, offset


def write_guide(view, out, geometry, measure_only=False):
    reg = Registration(view)
    board = Board(geometry, view, registration=reg)
    linear, offset = measure_rest(board, reg)
    if measure_only:
        return
    points = path_points(view)
    if points is None:
        return
    polygons, new_tail, blockout, mask, box = prepare(view, reg, board, points)
    out.mkdir(parents=True, exist_ok=True)
    guide = reg.raw.copy()
    guide.paste(TAIL, (0, 0, *reg.raw.size), stroke(points, reg.raw.size))
    draw = ImageDraw.Draw(guide)
    inverse = np.linalg.inv(linear)
    for edge, color in ((board.polygon, DIAMOND_LINE), (inset_vertices(board.polygon), INSET_LINE)):
        draw.polygon([tuple(point) for point in (edge - offset) @ inverse], outline=color)
    for polygon in polygons:
        draw.polygon([tuple(point) for point in reg.raw_points(np.array(polygon))], outline=OWNERSHIP_LINE)
    guide.save(out / f"guide_{view}.png")
    blockout.save(out / f"blockout_{view}.png")
    mask.save(out / f"edit_mask_{view}.png")
    gate.write_json(out / f"edit_box_{view}.json", {"box": box})
    registered = reg.registered_mask(new_tail)
    parts = {**board.parts, "tail": ("tail", np.zeros(2), np.asarray(registered) > 0)}
    contact = board.contact(board.rest, {}, "rest", parts)
    print(f"DRR11 BLOCKOUT {view} floor_px={contact.floor} outside_px={contact.outside} "
          f"min_margin_px={contact.margin:.6f} {'FAIL' if contact.outside else 'PASS'} air_px={contact.air}")
    print(f"DRR11 EDIT_BOX {view} box=[{','.join(map(str, box))}]")
    passes = board.report_clips(parts, prefix="BLOCKOUT_CLIP")
    print(f"DRR11 BLOCKOUT_CLIPS {view} {'PASS' if passes else 'FAIL'}")


def load_geometry(path):
    if path == DEFAULT_GEOMETRY and not path.is_file():
        subprocess.run([str(ROOT / "tools/drr11/headless.sh"), "--geometry-only"], cwd=ROOT, check=True)
    return gate.read_json(path)["geometry"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("view", choices=VIEWS)
    parser.add_argument("--geometry", type=Path, default=DEFAULT_GEOMETRY)
    parser.add_argument("--out", type=Path, default=DEFAULT_GEOMETRY.parent)
    parser.add_argument("--measure-only", action="store_true")
    args = parser.parse_args()
    write_guide(args.view, args.out, load_geometry(args.geometry), args.measure_only)


if __name__ == "__main__":
    main()
