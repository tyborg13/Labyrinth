#!/usr/bin/env python3
"""Measure opaque contact masks against the live fight's inset floor polygon."""
import argparse
import json
from itertools import combinations
from pathlib import Path

import numpy as np
from PIL import Image

PAWS = ("foot_near", "foot_far", "talon_near", "talon_far")
TAILS = ("tail", "tail_socket")
INSET = 3.0
FLOOR_TOLERANCE = 4.0
SOLE_ROWS = 3
ACTION_CLIPS = {"lance", "storm", "mantle", "talon", "roar", "hit", "death"}


def read(path):
    return json.loads(path.read_text())


def load_parts(project, dragon, view):
    root = project / "assets" / "units" / f"{dragon}_cutout"
    layout = read(root / f"{view}.json")
    masks = {}
    for part in layout["parts"]:
        name = part["name"]
        path = part["file"]
        path = project / path.removeprefix("res://") if path.startswith("res://") else root / path
        alpha = np.asarray(Image.open(path).convert("RGBA"))[..., 3] > 0
        masks[name] = (part["bone"], np.array(part["offset"]), alpha)
    return layout, masks


def matrix(raw):
    return np.asarray(raw[:4]).reshape(2, 2), np.asarray(raw[4:])


def points(part):
    _, offset, mask = part
    y, x = np.nonzero(mask)
    return np.column_stack((x, y)) + offset + 0.5


def contact(part):
    coords = points(part)
    return coords[coords[:, 1] > coords[:, 1].max() - SOLE_ROWS].mean(0)


def capsule(contacts):
    start, end = max(combinations(contacts, 2), key=lambda ab: np.linalg.norm(ab[1] - ab[0]))
    axis = end - start
    normal = np.array((-axis[1], axis[0])) / np.linalg.norm(axis)
    radius = np.max(np.abs((contacts - start) @ normal)) + 8.0
    return start, end, radius


def apply(coords, basis):
    return np.einsum("ij,jk->ik", coords, basis)


def raster(part, pose, layout, screen_origin, scale):
    bone, offset, mask = part
    basis, origin = matrix(pose[bone])
    bind = np.asarray(layout["joints"][bone]["position"])
    source = points(part)
    extent = (apply(source - bind, basis) + origin) * scale + screen_origin
    # Test each native screen-pixel centre using the inverse art transform.
    start = np.floor(extent.min(0) - scale).astype(int)
    stop = np.ceil(extent.max(0) + scale).astype(int)
    y, x = np.mgrid[start[1]:stop[1], start[0]:stop[0]]
    coords = np.column_stack((x.ravel(), y.ravel())) + 0.5
    uv = apply((coords - screen_origin) / scale - origin, np.linalg.inv(basis)) + bind - offset
    ix, iy = np.floor(uv).astype(int).T
    h, w = mask.shape
    valid = (ix >= 0) & (ix < w) & (iy >= 0) & (iy < h)
    return coords[valid][mask[iy[valid], ix[valid]]]


def signed_distances(points, polygon):
    directions = np.roll(polygon, -1, axis=0) - polygon
    normals = np.column_stack((-directions[:, 1], directions[:, 0]))
    normals /= np.linalg.norm(normals, axis=1)[:, None]
    return apply(points, normals.T) - np.sum(polygon * normals, axis=1)


def rest_contact_y(part, layout, rest):
    bone = part[0]
    bind = np.asarray(layout["joints"][bone]["position"])
    basis, origin = matrix(rest[bone])
    y = apply(points(part) - bind, basis)[:, 1] + origin[1]
    return y[y > y.max() - SOLE_ROWS].mean()


def floor_parts(masks, layout, pose, rest, meta, scale, clip, with_tail=True):
    for name in PAWS:
        if clip == "walk" and name.startswith("talon_"):
            continue
        if clip in ACTION_CLIPS and name.startswith("talon_"):
            lift = rest_contact_y(masks[name], layout, rest) - rest_contact_y(masks[name], layout, pose)
            if lift * scale > FLOOR_TOLERANCE:
                continue
        if meta.get(name, True):
            yield name
    if not with_tail:
        return
    # A painted tail can run obliquely across the floor. Compare its lowest
    # painted edge with the registered underside of that same part at rest.
    # A socket whose underside is above the paws is suspended from the body.
    floor_y = max(rest_contact_y(masks[name], layout, rest) for name in PAWS)
    for name in TAILS:
        if name not in masks:
            continue
        part = masks[name]
        bone = part[0]
        bind = np.asarray(layout["joints"][bone]["position"])
        coords = points(part) - bind
        rest_basis, rest_origin = matrix(rest[bone])
        rest_y = ((apply(coords, rest_basis) + rest_origin)[:, 1]).max()
        reference_y = rest_y if name == "tail" else floor_y
        basis, origin = matrix(pose[bone])
        underside = ((apply(coords, basis) + origin)[:, 1]).max()
        if abs(underside - reference_y) * scale <= FLOOR_TOLERANCE:
            yield name


def fmt(pair):
    return "(" + ",".join(f"{value:.6f}" for value in pair) + ")"


def inspect(geometry, project, dragon, side, centered=False):
    center = np.asarray(geometry["center"])
    base_polygon = np.asarray(geometry["diamond"])
    scale = geometry["scale"]
    report = {}
    for view, clips in geometry["poses"].items():
        layout, masks = load_parts(project, dragon, view)
        contacts = np.array([contact(masks[name]) for name in PAWS])
        centroid = contacts.mean(0)
        start, end, radius = capsule(contacts)
        anchor = centroid if centered else np.asarray(geometry["anchor"][view])
        offset = (centroid - anchor) * scale
        print(f"DRR05 CENTRE {view} support_centroid_offset_px={fmt(offset)}")
        print(f"DRR05 CAPSULE {view} anchor={fmt(centroid)} from={fmt(start)} to={fmt(end)} half_width={radius:.6f}")
        branch = {}
        rest = clips["rest"][0]
        for clip, frames in clips.items():
            outside = []
            max_spill = (0, "-", 0, 0.0)
            active = set()
            for index, (pose, meta) in enumerate(zip(frames, geometry["contacts"][view][clip])):
                translation = np.zeros(2)
                if clip == "walk":
                    translation = np.asarray(geometry["step"]) * meta["phase"] * (1 if view == "front" else -1)
                poly = base_polygon + translation
                world = center + translation - anchor * scale
                spilled = []
                for name in floor_parts(masks, layout, pose, rest, meta, scale, clip):
                    active.add(name)
                    pixels = raster(masks[name], pose, layout, world, scale)
                    distances = signed_distances(pixels, poly).min(1)
                    escaped = int((distances < INSET).sum())
                    if escaped:
                        spilled.append(pixels[distances < INSET])
                    if escaped > max_spill[0]:
                        max_spill = (escaped, name, index, float(INSET - distances.min()))
                outside.append(len(np.unique(np.concatenate(spilled), axis=0)) if spilled else 0)
            worst = f"{max_spill[1]}@{max_spill[2]}"
            result = {"frames": len(frames), "outside_px": sum(outside), "max_outside_px": max(outside),
                      "worst": worst, "worst_part_pixels": max_spill[0], "worst_penetration_px": max_spill[3],
                      "parts": sorted(active)}
            print(f"DRR05 FOOTPRINT {side} {view} {clip} frames={len(frames)} outside_px={sum(outside)} "
                  f"max_outside_px={max(outside)} worst={worst} {'FAIL' if max(outside) else 'PASS'}")
            branch[clip] = result
        report[view] = branch
    return report


def inspect_live(takes, project, dragon, side):
    report = {}
    for take in takes:
        name = take.stem
        data = read(take)
        groups = {name: data["live_frames"]} if "live_frames" in data else {
            f"{name}-{entry['tiles']}-tiles": entry["live_frames"] for entry in data["strides"]
        }
        for clip, frames in groups.items():
            by_view = {}
            for index, frame in enumerate(frames):
                view = frame["view"]
                if view not in by_view:
                    layout, masks = load_parts(project, dragon, view)
                    by_view[view] = (layout, masks, [])
                layout, masks, rows = by_view[view]
                rest = {bone: [1, 0, 0, 1, point["position"][0], point["position"][1] + frame["rest_y_offset"]]
                        for bone, point in layout["joints"].items()}
                pose, scale = frame["pose"], frame["scale"]
                origin, poly = np.asarray(frame["origin"]), np.asarray(frame["diamond"])
                spilled = []
                parts = {}
                for part in floor_parts(masks, layout, pose, rest, frame["planted"], scale, frame["clip"]):
                    pixels = raster(masks[part], pose, layout, origin, scale)
                    outside = pixels[signed_distances(pixels, poly).min(1) < INSET]
                    parts[part] = len(outside)
                    if len(outside):
                        spilled.append(outside)
                count = len(np.unique(np.concatenate(spilled), axis=0)) if spilled else 0
                rows.append((index, count, parts))
            receipt = {}
            for view, (_, _, rows) in by_view.items():
                total = sum(row[1] for row in rows)
                maximum = max(row[1] for row in rows)
                count, part, index = max((count, part, i) for i, _, parts in rows
                                         for part, count in parts.items())
                worst = f"{part}@{index}" if count else "-@0"
                print(f"DRR05 FOOTPRINT {side} {view} {clip} frames={len(rows)} outside_px={total} "
                      f"max_outside_px={maximum} worst={worst} {'FAIL' if maximum else 'PASS'}")
                result = {"frames": len(rows), "outside_px": total, "max_outside_px": maximum, "worst": worst}
                receipt[view] = result
            report[clip] = receipt
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("take", type=Path, nargs="+")
    parser.add_argument("--live", action="store_true")
    parser.add_argument("--project", type=Path, default=Path.cwd())
    parser.add_argument("--dragon", required=True)
    parser.add_argument("--side", required=True)
    parser.add_argument("--centered", action="store_true")
    parser.add_argument("--report", type=Path, required=True)
    args = parser.parse_args()
    if args.live:
        report = inspect_live(args.take, args.project, args.dragon, args.side)
    else:
        if len(args.take) != 1:
            parser.error("pass one geometry take or use --live")
        geometry = read(args.take[0])["geometry"]
        report = inspect(geometry, args.project, args.dragon, args.side, args.centered)
    args.report.write_text(json.dumps(report, indent=2) + "\n")
    return int(any(row["outside_px"] for clips in report.values() for row in clips.values()))


if __name__ == "__main__":
    raise SystemExit(main())
