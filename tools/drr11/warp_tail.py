#!/usr/bin/env python3
"""Bend the approved Iskaldra tail pixels along the director's raw-space path."""
import argparse
from pathlib import Path
import sys
import tempfile
from typing import NamedTuple

import numpy as np
from PIL import Image, ImageDraw

from guide import ERASE, RAW_KEY_TOLERANCE, load_geometry, path_points, prepare, raw_mask, stroke, tail_region
from measure import Board, CASE, DEFAULT_GEOMETRY, JOB, PATH_DATA, ROOT, Registration, VIEW_SCALE, VIEWS, gate
from rebuild import UNIT, bindings, candidate_tree, rebuild_case, software_rest, stage
from warp_geometry import Polyline, SourceSections, interior_offset, mask_at, nearest_sections

GREEN = (0, 255, 0)
SOURCE_TINT = "#44BECA"
STRIP_TINT = "#7A7A86"
PROOF_LINE = "#FFFF00"
TINT_ALPHA = 112
BAND_PX = 8
THIN_LIMIT = 0.12
EDGE_LIGHT_TOLERANCE = 0.005
PROOF_CROPS = {
    "rear": {"root": (380, 700, 640, 1000), "bend": (560, 980, 900, 1110)},
    "front": {"root": (860, 740, 1100, 1000), "bend": (560, 960, 880, 1110)},
}


class WarpLookup(NamedTuple):
    dest: np.ndarray
    source: np.ndarray
    false_edges: int
    shifted: int
    holes: int
    strays: int


def flood_image(mask):
    # Pillow silently skips a flood fill on a read-only array-backed image.
    return Image.frombytes("L", mask.shape[::-1], mask.astype(np.uint8).tobytes())


def interior_holes(mask):
    """Exclude the exterior, including the gap inside an open curl."""
    result = np.zeros_like(mask)
    box = Image.fromarray(mask).getbbox()
    if box is not None:
        left, top, right, bottom = box
        exterior = flood_image(np.pad(mask[top:bottom, left:right], 1))
        ImageDraw.floodfill(exterior, (0, 0), 2)
        result[top:bottom, left:right] = np.asarray(exterior)[1:-1, 1:-1] == 0
    return result


def main_component(mask):
    """Largest four-connected piece of the painted silhouette."""
    picture = flood_image(mask)
    box = picture.getbbox()
    if box is None:
        raise ValueError("warp has no connected tail")
    picture = picture.crop(box)
    occupied = np.array(picture)
    largest = np.zeros_like(occupied, dtype=bool)
    peak = 0
    while occupied.any():
        y, x = np.argwhere(occupied)[0]
        ImageDraw.floodfill(picture, (int(x), int(y)), 2)
        component = np.asarray(picture) == 2
        size = int(component.sum())
        if size > peak:
            largest, peak = component, size
        occupied[component] = 0
        picture = flood_image(occupied)
        if occupied.sum() <= peak:
            break
    result = np.zeros_like(mask)
    left, top, right, bottom = box
    result[top:bottom, left:right] = largest
    return result


def finish_silhouette(dest, sources, region, opaque, bridge):
    allowed = region.strip & region.outward
    stump = region.old & ~region.outward & opaque
    other_paint = (opaque & ~region.old) | region.protected
    locations = np.full((*allowed.shape, 2), -1, dtype=np.int16)
    locations[dest[:, 1], dest[:, 0]] = sources
    painted = locations[..., 0] >= 0
    # An opaque foot can hide a section of the strip. It joins the visible
    # sections at that occlusion without replacing any of the foot's pixels.
    main = main_component(painted | stump | bridge)
    locations[painted & ~main] = -1
    holes = interior_holes(main) & ~other_paint
    if np.any(holes & ~allowed):
        raise ValueError("an enclosed hole lies outside the editable tail strip")
    if holes.any():
        around = gate.morphology(holes, 1, dilate=True) & main & (painted | stump)
        support = np.argwhere(around)
        for y, x in np.argwhere(holes):
            closest = np.argmin(np.sum((support - (y, x)) ** 2, axis=1))
            sy, sx = support[closest]
            locations[y, x] = (sx, sy) if stump[sy, sx] else locations[sy, sx]
    filled = locations[..., 0] >= 0
    final = main | filled
    holes_left = int((interior_holes(final) & ~other_paint).sum())
    strays = int((filled & ~main_component(final)).sum())
    if holes_left or strays:
        raise ValueError(f"tail topology failed: interior_holes={holes_left} stray_px={strays}")
    return np.argwhere(filled)[:, ::-1], locations[filled], holes_left, strays


def visible_depth(mask, dest):
    """Distance from each sample centre to an exposed raw texel boundary."""
    depth = np.full(len(dest), BAND_PX, dtype=float)
    padded = np.pad(mask, BAND_PX, constant_values=False)
    x_coords, y_coords = (dest + BAND_PX).T
    steps = range(-BAND_PX, BAND_PX + 1)
    for y, x in np.ndindex(len(steps), len(steps)):
        y, x = steps[y], steps[x]
        distance = np.hypot(max(abs(x) - 0.5, 0), max(abs(y) - 0.5, 0))
        if distance >= BAND_PX:
            continue
        nearby = padded[y_coords + y, x_coords + x]
        np.minimum(depth, distance, out=depth, where=~nearby)
    return depth


def source_lookup(destination, source, region, alpha, mirrored):
    opaque = alpha > 0.5
    strip = np.asarray(stroke(destination.points, opaque.shape[::-1])) > 0
    y, x = np.nonzero(strip & region.outward)
    dest = np.column_stack((x, y))
    fraction, lateral = destination.project(dest + 0.5)
    _, _, dest_radius, _ = destination.frame(fraction)
    if mirrored:
        lateral = -lateral
    side = (lateral >= 0).astype(int)
    owned = region.old & opaque
    sections = SourceSections(source, owned, opaque, alpha == 0, interior_holes(owned))
    index = sections.indices(fraction)
    sampled = np.unique(index)
    false_edges = int((~sections.true[sampled]).sum())
    shifted = int((~sections.complete[sampled]).sum())
    donor = nearest_sections(sections.complete)[index]
    shape_edge = sections.edges[donor, side]
    dest_edge = np.minimum(shape_edge * dest_radius / sections.radii[donor], dest_radius)
    offset = np.abs(lateral) * dest_radius
    depth = dest_edge - offset
    inside = depth >= 0
    silhouette = np.zeros_like(opaque)
    silhouette[y[inside], x[inside]] = True
    bridge = silhouette & region.protected & opaque
    inside &= ~region.protected[y, x]
    dest, donor, index, side, dest_edge, offset, depth = (
        values[inside] for values in (dest, donor, index, side, dest_edge, offset, depth))
    fixed = opaque & ~(region.old & region.outward)
    visible = silhouette & ~region.protected | fixed
    # At joins, the final raster can expose pixels before the radial end of
    # that section. Keep the same edge band at the actual visible boundary.
    depth = np.minimum(depth, visible_depth(visible, dest))
    band = depth < BAND_PX
    for current_side in (0, 1):
        on_edge = (side == current_side) & band
        nearest = nearest_sections(sections.true[:, current_side])
        requested = np.where(sections.true[index, current_side], donor, index)
        donor[on_edge] = nearest[requested[on_edge]]
    edge = sections.edges[donor, side]
    source_offset = np.where(band, np.maximum(edge - depth, 0),
                             interior_offset(offset, edge, dest_edge, BAND_PX))
    source_offset = np.minimum(source_offset, np.nextafter(edge, 0))
    signed = source_offset * np.where(side == 0, -1, 1)
    coords = np.floor(sections.centres[donor] + signed[:, None] * sections.normals[donor]).astype(int)
    valid = mask_at(owned, coords)
    dest, coords, holes, strays = finish_silhouette(dest[valid], coords[valid], region, opaque, bridge)
    return WarpLookup(dest, coords, false_edges, shifted, holes, strays)


def make_edit(raw, region, dest, sources):
    """Use an opaque green key and leave all protected raw paint intact."""
    approved = np.asarray(raw.convert("RGBA"))
    if np.any(approved[region.protected, 3] != 255) or np.any(approved[sources[:, 1], sources[:, 0], 3] != 255):
        raise ValueError("protected and copied paint must be opaque for the RGB edit")
    backdrop = Image.new("RGBA", raw.size, ERASE)
    backdrop.alpha_composite(raw.convert("RGBA"))
    pixels = np.array(backdrop.convert("RGB"))
    keyed = np.abs(approved[..., :3].astype(np.int16) - GREEN).max(axis=2) <= RAW_KEY_TOLERANCE
    pixels[(keyed & ~region.protected) | (region.old & region.outward)] = GREEN
    sy, sx = sources[:, 1], sources[:, 0]
    dy, dx = dest[:, 1], dest[:, 0]
    pixels[dy, dx] = approved[sy, sx, :3]
    edit = Image.fromarray(pixels)
    final = np.asarray(edit.convert("RGBA"))
    untouched = region.protected | (region.old & ~region.outward)
    if not np.array_equal(final[untouched], approved[untouched]):
        raise ValueError("warp changed protected paint or the stump")
    copied_only = (bool(len(dest)) and region.old[sy, sx].all()
                   and np.array_equal(final[dy, dx], approved[sy, sx]))
    if not copied_only:
        raise ValueError("warp produced pixels without an approved tail source")
    return edit


def draw_path(image, path, ticks=False):
    draw = ImageDraw.Draw(image)
    draw.line([tuple(point) for point in path.points[:, :2]], fill=PROOF_LINE, width=1)
    if ticks:
        tangent = np.gradient(path.points[:, :2], axis=0)
        normals = tangent[:, [1, 0]] * (1, -1) / np.linalg.norm(tangent, axis=1)[:, None]
        for (x, y, radius), normal in zip(path.points, normals):
            centre = np.array((x, y))
            endpoints = (tuple(centre + radius * normal), tuple(centre - radius * normal))
            draw.line(endpoints, fill=PROOF_LINE, width=1)


def write_overlays(folder, view, raw, edit, region, source, destination, box):
    folder.mkdir(parents=True, exist_ok=True)
    approved = raw.convert("RGB")
    painted_source = approved.copy()
    painted_source.paste(SOURCE_TINT, (0, 0, *approved.size),
                         Image.fromarray(region.old.astype(np.uint8) * TINT_ALPHA))
    draw_path(painted_source, source, ticks=True)
    painted_source.save(folder / f"{view}_source.png")
    painted_dest = approved.copy()
    painted_dest.paste(STRIP_TINT, (0, 0, *approved.size),
                       Image.fromarray((region.strip & region.outward).astype(np.uint8) * TINT_ALPHA))
    draw_path(painted_dest, destination)
    painted_dest.save(folder / f"{view}_dest.png")
    comparisons = {f"{view}_side.png": (box, 1)}
    comparisons.update({f"{view}_{name}_3x.png": (crop, 3) for name, crop in PROOF_CROPS[view].items()})
    for filename, (crop, zoom) in comparisons.items():
        before, after = approved.crop(crop), edit.crop(crop)
        side = Image.new("RGB", (before.width * 2, before.height))
        side.paste(before, (0, 0))
        side.paste(after, (before.width, 0))
        side.resize((side.width * zoom, side.height * zoom), Image.Resampling.NEAREST).save(folder / filename)


def write_thin_map(out, rest, registration, edit):
    box = gate.alpha_bbox(rest)
    mask = np.asarray(rest.crop(box).getchannel("A")) > 128
    radius = round(0.03 * mask.shape[0])
    pad = radius + 2
    opened = gate.morphology(gate.morphology(np.pad(mask, pad), radius), radius, dilate=True)[pad:-pad, pad:-pad]
    thin = Image.new("L", rest.size)
    thin.paste(Image.fromarray((mask & ~opened).astype(np.uint8) * 255), box[:2])
    overlay = edit.copy()
    overlay.paste("#FF0000", (0, 0, *edit.size), raw_mask(thin, registration))
    overlay.resize((edit.width * 2, edit.height * 2), Image.Resampling.NEAREST).save(out)


def warp_footprint(board, registration, edit_path, mask, box, proof_dir, lookup):
    """Score the same staged software rest and parts the installer will use."""
    view = board.view
    with tempfile.TemporaryDirectory(prefix="warp-footprint-", dir=edit_path.parent) as folder:
        project = Path(folder)
        candidate_tree(project)
        kit = project / JOB.relative_to(ROOT) / view / "kit.json"
        bindings(kit, edit_path, mask, box, registration.raw)
        processed = kit.with_name("processed.png")
        gate.process_raw(None, kit, processed)
        rebuild_case(project, view, registration, processed, mask, identity=False)
        stage(project)
        rest = software_rest(project, view)
        candidate = project / UNIT / view / "rest.png"
        rest.save(candidate)
        current = gate.measure(candidate, VIEW_SCALE, anatomy="quadruped")
        approved = gate.measure(ROOT / UNIT / view / "rest.png", VIEW_SCALE, anatomy="quadruped")
        if view == "rear" and current["thin_rel"] > THIN_LIMIT:
            write_thin_map(proof_dir / "rear_thin_map.png", rest, registration, gate.rgba(edit_path).convert("RGB"))
        print(f"DRR11 WARP {view} source_points={len(gate.read_json(PATH_DATA)[view]['source_points'])} "
              f"dest_px={len(lookup.dest)} copied_only=true band_px={BAND_PX} "
              f"false_edge_sections={lookup.false_edges} shifted_sections={lookup.shifted} "
              f"interior_holes={lookup.holes} stray_px={lookup.strays} "
              f"edge_light_share={current['edge_light_share']:.6f} (approved {approved['edge_light_share']:.6f}) "
              f"thin_rel={current['thin_rel']:.6f} (approved {approved['thin_rel']:.6f})", flush=True)
        edge_target = approved["edge_light_share"] + EDGE_LIGHT_TOLERANCE
        edge_verdict = "PASS" if current["edge_light_share"] <= edge_target else "FAIL"
        print(f"DRR11 WARP_EDGE_TARGET {view} target={edge_target:.6f} {edge_verdict}")
        candidate_board = Board(board.geometry, view, project, registration=registration)
        return candidate_board.report_clips(prefix="WARP_CLIP")


def warp(view, out, overlay_dir):
    out = out.resolve()
    if out.suffix.lower() != ".png" or out.is_relative_to(JOB) or out.is_relative_to(CASE):
        raise ValueError("output must be a PNG outside the approved adoption and cutout sources")
    entry = gate.read_json(PATH_DATA)[view]
    mirrored = entry["mirror_cross_section"]
    if type(mirrored) is not bool:
        raise ValueError(f"{view}: mirror_cross_section must be a boolean")
    start = np.array(entry["source_points"], dtype=float)
    if start.ndim != 2 or start.shape[1] != 3:
        raise ValueError(f"{view}: source points need [raw x, raw y, full width]")
    start[:, 2] /= 2
    source = Polyline(start)
    points = path_points(view)
    destination = Polyline(points)
    registration = Registration(view)
    board = Board(load_geometry(DEFAULT_GEOMETRY), view, registration=registration)
    region = tail_region(view, registration, board, points)
    _, _, _, mask, box = prepare(view, registration, board, points, region=region)
    k_eff = gate.read_json(JOB / view / "processed.json")["k_eff"]
    _, alpha = gate.keyed_paint(registration.raw, k_eff)
    lookup = source_lookup(destination, source, region, alpha, mirrored)
    edit = make_edit(registration.raw, region, lookup.dest, lookup.source)
    out.parent.mkdir(parents=True, exist_ok=True)
    edit.save(out, format="PNG")
    if overlay_dir is not None:
        write_overlays(overlay_dir, view, registration.raw, edit, region, source, destination, box)
    passed = warp_footprint(board, registration, out, mask, box, overlay_dir or out.parent, lookup)
    print(f"DRR11 WARP_CLIPS {view} {'PASS' if passed else 'FAIL'}")
    return passed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--view", choices=VIEWS, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--overlay-dir", type=Path)
    args = parser.parse_args()
    try:
        return 0 if warp(args.view, args.out, args.overlay_dir) else 1
    except (KeyError, OSError, ValueError) as exc:
        print(f"DRR11 WARP ERROR: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
