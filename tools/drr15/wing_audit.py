"""Measure the pose-local contact and draw order of the painted wing roots."""
import numpy as np

from footprint import matrix, raster

ROOT_RADIUS_PX = 10
ROOT_CORE_RADIUS_PX = 1
CANVAS_OFFSET = np.array([128, 128])
OPAQUE_EDGE_ALPHA = 128


def shoulder_pixels(mask, pose, layout, center):
    pixels = raster(mask, pose, layout, CANVAS_OFFSET, 1.0)
    return pixels[np.max(np.abs(pixels - center), axis=1) <= ROOT_RADIUS_PX]


def open_gap(wing, shoulder):
    if not len(wing) or not len(shoulder):
        return ROOT_RADIUS_PX
    # Adjacent texels, including diagonal contact, have no empty texel between them.
    distance = np.max(np.abs(wing[:, None] - shoulder[None, :]), axis=2).min()
    return max(0, int(distance) - 1)


def cover_core(center, neck):
    pivot = np.floor(center).astype(int)
    cells = {(int(x), int(y)) for x, y in neck}
    return all((pivot[0] + dx, pivot[1] + dy) in cells
               for dx in range(-ROOT_CORE_RADIUS_PX, ROOT_CORE_RADIUS_PX + 1)
               for dy in range(-ROOT_CORE_RADIUS_PX, ROOT_CORE_RADIUS_PX + 1))


def part_masks(paint):
    masks = {}
    names = {"wing_near", "wing_far", "cap_wing_near", "cap_wing_far", "neck", "torso"}
    for part in paint:
        if part.name not in names:
            continue
        cells = np.floor(part.points - part.offset).astype(int)
        width, height = cells.max(axis=0) + 1
        alpha = np.zeros((height, width), dtype=bool)
        alpha[cells[:, 1], cells[:, 0]] = part.rgba[:, 3] >= OPAQUE_EDGE_ALPHA
        masks[part.name] = (part.bone, part.offset, alpha)
    return masks


def audit_wings(clip, samples, layout, paint, masks):
    layers = {part.name: part.layer for part in paint}
    rigid = all(not part.mesh for part in paint if part.name in ("wing_near", "wing_far"))
    far_under_neck = layers["wing_far"] < layers["neck"] and layers["cap_wing_far"] < layers["neck"]
    worst_gap, worst_frame, uncovered_frame = 0, None, None
    for frame, pose in enumerate(samples):
        for side in ("near", "far"):
            name = f"wing_{side}"
            _, pivot = matrix(pose[name])
            center = pivot + CANVAS_OFFSET
            wing, torso, neck, cap = [shoulder_pixels(masks[part], pose, layout, center)
                                      for part in (name, "torso", "neck", f"cap_{name}")]
            body = np.concatenate((torso, neck))
            gap_direct = open_gap(wing, body)
            gap_via_cap = max(open_gap(wing, cap), open_gap(cap, body))
            gap = min(gap_direct, gap_via_cap)
            if gap > worst_gap:
                worst_gap, worst_frame = gap, f"{side}@{frame}"
            if side == "far" and uncovered_frame is None and not cover_core(center, neck):
                uncovered_frame = frame
    hidden = far_under_neck and uncovered_frame is None
    passed = rigid and not worst_gap and hidden
    print(f"DRR15 WINGS {clip} frames={len(samples)} root_gap_px={worst_gap} "
          f"far_root_behind_neck={str(hidden).lower()} {'PASS' if passed else 'FAIL'}", flush=True)
    return dict(ok=passed, root_gap_px=worst_gap, far_root_behind_neck=hidden,
                worst_frame=worst_frame, uncovered_frame=uncovered_frame)
