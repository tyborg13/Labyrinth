#!/usr/bin/env python3
"""Test a necessary footprint condition without picking a player-visible pose."""
import argparse
from pathlib import Path

import numpy as np

from footprint import FLOOR_TOLERANCE, INSET, PAWS, SOLE_ROWS, load_parts, matrix, points, read

ANGLE_INTERVALS = 3600
MIN_ART_SCALE = 1.62
SOLE_LEVEL_TOLERANCE = 2.0


def sole_upper_bound(pixels, normal, flat_scale=None):
    # Permit every paw angle, including non-flat soles. Within half a sampled
    # interval, a texel can move at most radius * angle. The bottom of the paw
    # moves by at most the same distance, so membership uses twice that margin.
    error = np.linalg.norm(pixels, axis=1).max() * np.pi / ANGLE_INTERVALS
    sole = pixels[pixels[:, 1] > pixels[:, 1].max() - SOLE_ROWS]
    upper = -np.inf
    for angle in np.linspace(0, 2 * np.pi, ANGLE_INTERVALS, endpoint=False):
        c, s = np.cos(angle), np.sin(angle)
        rotated = np.column_stack((c * pixels[:, 0] - s * pixels[:, 1],
                                   s * pixels[:, 0] + c * pixels[:, 1]))
        bottom = rotated[:, 1].max()
        if flat_scale is not None:
            sole_y = s * sole[:, 0] + c * sole[:, 1]
            # Keep the original painted sole at the bottom, with the generous
            # full four-pixel span allowed by +/-2 screen px about level.
            # Subtract the interval error before rejecting any angles.
            level_span = (bottom - sole_y.min() - 2 * error) * flat_scale
            if level_span > 2 * SOLE_LEVEL_TOLERANCE:
                continue
        depth = bottom - rotated[:, 1]
        always = depth < SOLE_ROWS - 2 * error
        maybe = (depth < SOLE_ROWS + 2 * error) & ~always
        projection = np.einsum("ij,j->i", rotated, normal)
        fixed = projection[always]
        optional = np.sort(projection[maybe])[::-1]
        counts = np.arange(1, len(optional) + 1) + len(fixed)
        means = (np.cumsum(optional) + fixed.sum()) / counts
        upper = max(upper, fixed.mean(), means.max(initial=-np.inf))
    return upper + error


def reach(layout, masks, name, normal, flat_scale=None):
    joint = masks[name][0]
    pivots = []
    while joint.startswith(("foot_", "knee_", "hip_", "talon_", "arm_")):
        channel = layout["joints"][joint]
        pivots.append(np.array(channel["position"]))
        joint = channel["parent"]
    # Unbounded rigid rotations of every segment give a larger reach than
    # the measured joint budgets. All four paws may move independently.
    chain_length = sum(np.linalg.norm(a - b) for a, b in zip(pivots, pivots[1:]))
    return (np.dot(pivots[-1], normal) + chain_length
            + sole_upper_bound(points(masks[name]) - pivots[0], normal, flat_scale))


def bound(geometry, project, dragon, view, flat_rest=False):
    layout, masks = load_parts(project, dragon, view)
    center = np.array(geometry["center"])
    polygon = np.array(geometry["diamond"])
    edges = np.roll(polygon, -1, axis=0) - polygon
    normals = np.column_stack((edges[:, 1], -edges[:, 0]))
    normals /= np.linalg.norm(normals, axis=1)[:, None]
    scale = geometry["scale"]
    minimum_scale = scale * MIN_ART_SCALE / geometry["art_scale"]
    frames = geometry["poses"][view]
    bone = masks["tail"][0]
    pivot = np.array(layout["joints"][bone]["position"])
    texels = points(masks["tail"])
    # Use centres of all-opaque 2x2 blocks so this bound also has a raster
    # witness. Each axis-aligned block is wider than a native screen pixel.
    _, offset, alpha = masks["tail"]
    blocks = alpha[:-1, :-1] & alpha[1:, :-1] & alpha[:-1, 1:] & alpha[1:, 1:]
    y, x = np.nonzero(blocks)
    block_centers = np.column_stack((x, y)) + offset + 1
    rest = np.array(frames["rest"][0][bone][4:])
    best = (-np.inf, None)
    clips = {"rest": frames["rest"]} if flat_rest else frames
    flat_scale = minimum_scale if flat_rest else None
    for edge, normal in enumerate(normals):
        maximum = np.mean([reach(layout, masks, name, normal, flat_scale) for name in PAWS])
        edge_limit = np.dot(polygon[edge] - center, normal) - INSET
        for clip, samples in clips.items():
            for frame, pose in enumerate(samples):
                basis, origin = matrix(pose[bone])
                if not np.allclose(basis, np.eye(2), atol=1e-5):
                    continue
                delta = origin - rest
                if abs(delta[1]) * scale > FLOOR_TOLERANCE:
                    continue
                posed = block_centers + origin - pivot
                # A screen-pixel centre is at most half a pixel away in x
                # and y from the block centre. Use that worst placement.
                raster_slack = 0.5 * np.abs(normal).sum()
                screen_excess = ((np.einsum("ij,j->i", posed, normal).max() - maximum)
                                 * minimum_scale - edge_limit - raster_slack)
                if screen_excess > best[0]:
                    full = texels + origin - pivot
                    required = np.einsum("ij,j->i", full, normal).max() - edge_limit / minimum_scale
                    best = (screen_excess, (clip, frame, edge, maximum, required, delta[1] * scale))
    return best


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("take", type=Path)
    parser.add_argument("--project", type=Path, default=Path.cwd())
    parser.add_argument("--dragon", required=True)
    args = parser.parse_args()
    geometry = read(args.take)["geometry"]
    for view in geometry["poses"]:
        for flat_rest in (True, False):
            excess, (clip, frame, edge, maximum, required, displacement) = bound(
                geometry, args.project, args.dragon, view, flat_rest)
            verdict = "BLOCKER_footprint" if excess > 0 else "NO_BOUND"
            model = "flat-rest" if flat_rest else "unbounded-paw-angle"
            print(f"DRR05 {verdict} {view} {clip} tail@{frame} edge={edge} scale={MIN_ART_SCALE:.2f} "
                  f"centroid_upper={maximum:.6f} centroid_required={required:.6f} "
                  f"underside_delta_px={displacement:.6f} guaranteed_outside_edge_px={excess:.6f} model={model}")


if __name__ == "__main__":
    main()
