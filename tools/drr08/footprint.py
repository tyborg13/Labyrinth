#!/usr/bin/env python3
"""Measure painted contacts against the live 2×2 diamond without changing placement."""

import argparse
from pathlib import Path

import numpy as np
from PIL import Image

from build_case import FEET, UNIT
from process_source import read, write

INSET = 3.0
FLOOR_TOLERANCE = 4.0
SOLE_ROWS = 3
LOGICAL_SIZE = 255
PAWS = FEET


def pixels_in_mask(mask, offset):
    y, x = np.nonzero(mask)
    return np.column_stack((x, y)) + offset + 0.5


def painted_floor(layout, facing):
    names = PAWS if facing == "front" else ("claw_near", "claw_far", "claw_hind")
    for part in layout["parts"]:
        name = part["name"]
        if name not in names:
            continue
        offset = np.asarray(part["offset"])
        mask = np.asarray(Image.open(UNIT / part["file"]).convert("RGBA"))[..., 3] > 0
        yield name, part["bone"], offset, mask, pixels_in_mask(mask, offset)


def transform(sample, bone):
    return np.asarray(sample[bone][:4]).reshape(2, 2), np.asarray(sample[bone][4:])


def apply(points, basis):
    return np.einsum("ij,jk->ik", points, basis)


def raster(mask, offset, visible, bone_bind, basis, bone_origin, origin, scale):
    """Raster the footprint's native screen pixel centres as in drr-05."""
    extent = (apply(visible - bone_bind, basis) + bone_origin) * scale + origin
    start = np.floor(extent.min(axis=0) - scale).astype(int)
    stop = np.ceil(extent.max(axis=0) + scale).astype(int)
    y, x = np.mgrid[start[1]:stop[1], start[0]:stop[0]]
    centres = np.column_stack((x.ravel(), y.ravel())) + 0.5
    uv = apply((centres - origin) / scale - bone_origin, np.linalg.inv(basis)) + bone_bind - offset
    ix, iy = np.floor(uv).astype(int).T
    height, width = mask.shape
    valid = (0 <= ix) & (ix < width) & (0 <= iy) & (iy < height)
    return centres[valid][mask[iy[valid], ix[valid]]]


def outside(pixels, diamond):
    directions = np.roll(diamond, -1, axis=0) - diamond
    normals = np.column_stack((-directions[:, 1], directions[:, 0]))
    normals /= np.linalg.norm(normals, axis=1)[:, None]
    distances = apply(pixels, normals.T) - np.sum(diamond * normals, axis=1)
    return pixels[np.min(distances, axis=1) < INSET]


def measure_clip(clip, samples, parts, bind, anchor, diamond, scale, offset_xy, planted, travel):
    peak = 0
    worst = (0, "-", 0, "direct")
    series = {}
    for label, x_sign in (("direct", 1), ("reflected", -1)):
        flip = np.array((x_sign, 1))
        counts = []
        for index, sample in enumerate(samples):
            shift = travel * (index / max(1, len(samples) - 1)) * flip * scale if clip == "walk" else 0
            footprint = diamond + shift
            origin = footprint.mean(axis=0) + offset_xy * flip - anchor * flip * scale
            spill = []
            for name, bone, offset, mask, visible in parts:
                basis, bone_origin = transform(sample, bone)
                if clip == "walk" and name in PAWS and name not in planted[index]:
                    continue
                if name.startswith("tail") or (clip == "dive" and name in PAWS):
                    y = (apply(visible - bind[bone], basis) + bone_origin)[:, 1]
                    rest_y = visible[:, 1]
                    if name.startswith("tail"):
                        height_error = abs(y.max() - rest_y.max())
                    else:
                        height_error = rest_y[rest_y > rest_y.max() - SOLE_ROWS].mean() - y[y > y.max() - SOLE_ROWS].mean()
                    if height_error * scale > FLOOR_TOLERANCE:
                        continue
                measured = raster(mask, offset, visible, bind[bone], basis * flip,
                                  bone_origin * flip, origin, scale)
                excess = outside(measured, footprint)
                if len(excess):
                    spill.append(excess)
                    worst = max(worst, (len(excess), name, index, label))
            counts.append(len(np.unique(np.concatenate(spill), axis=0)) if spill else 0)
        series[label] = counts
        peak = max(peak, max(counts))
    return {"spill_px": peak, "worst": f"{worst[1]}@{worst[2]}", "worst_reflection": worst[3],
            "per_frame_px": series}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("samples", type=Path)
    parser.add_argument("board_take", type=Path)
    parser.add_argument("anchors", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    samples = read(args.samples)
    board = read(args.board_take)["poses"]["preparation"]
    anchors = read(args.anchors)["registration"]["vaeloryx"]
    scale = board["body_rect"][2] / LOGICAL_SIZE
    diamond = np.asarray(board["diamond"])
    offset_xy = np.asarray(board["body_rect"][:2]) + np.asarray(anchors["front"]) * scale - diamond.mean(axis=0)
    results = {}
    for view, clips in samples["frames"].items():
        layout = read(UNIT / f"{view}.json")
        bind = {name: np.asarray(row["position"]) for name, row in layout["joints"].items()}
        parts = list(painted_floor(layout, view))
        results[view] = {}
        for clip, frames in clips.items():
            result = measure_clip(clip, frames, parts, bind, np.asarray(anchors[view]), diamond, scale, offset_xy,
                                  samples["walk_contacts"][view], np.asarray(samples["walk_travel"][view]))
            results[view][clip] = result
            print(f"DRR08 FOOTPRINT {clip} {view} spill_px={result['spill_px']} worst={result['worst']}")
    write(args.output, results)


if __name__ == "__main__":
    main()
