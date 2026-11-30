"""Measure complete planted paw masks about the unchanged four-sole centroid."""
import numpy as np

from adopt import ART_SCALE, CASE, FEET, LAYOUT, OUT, ROOT, UNIT, masks, read, rgba, write
from footprint import FLOOR_TOLERANCE, INSET, load_parts, matrix, points, raster, signed_distances

FACTORS = tuple(value / 100 for value in range(83, 77, -1))
HEIGHT_LIMIT = 1.10
TEXEL_CORNERS = np.array(((-0.5, -0.5), (-0.5, 0.5), (0.5, -0.5), (0.5, 0.5)))


def ratio(factor):
    top, bottom = rgba(UNIT / "front/rest.png").getbbox()[1::2]
    rear_top, rear_bottom = rgba(CASE / read(LAYOUT)["rest_source"]).getbbox()[1::2]
    return factor * (rear_bottom - rear_top) / (bottom - top)


def edge_distance(pixels, floor):
    return signed_distances(pixels.reshape(-1, 2), floor).min(axis=-1).reshape(pixels.shape[:-1])


def paw_corners(paint, floor, scale):
    distances = edge_distance((paint[:, None, :] + TEXEL_CORNERS) * scale, floor)
    return INSET - distances.min(axis=1)


def rest_factors(board):
    layout = read(LAYOUT)
    parts = {part["name"]: (rgba(CASE / part["file"]), part["offset"])
             for part in layout["parts"] if part["name"] in FEET}
    paw_masks = masks(parts)
    anchor = np.asarray(layout["joints"]["root"]["position"])
    center = np.asarray(board["center"])
    floor = np.asarray(board["diamond"]) - center
    eligible = []
    for factor in FACTORS:
        scale = board["scale"] * factor
        count = sum(all(paw_corners((points(paw) - anchor) * flip, floor, scale).max() <= 0
                        for flip in ([1, 1], [-1, 1])) for paw in paw_masks.values())
        height = ratio(factor)
        print(f"DRR15 SCALE CANDIDATE factor={factor:.2f} drawn_height_ratio={height:.6f} rest_soles_inside={count}/4")
        if height <= HEIGHT_LIMIT and count == len(FEET):
            eligible.append(factor)
    # Even when the rest disqualifies every factor, audit the required fallback.
    return list(dict.fromkeys([*eligible, FACTORS[-1]]))


def planted_footprints(receipt, board, factor, witness):
    layout, paw_masks = load_parts(ROOT, "zekarion", "rear")
    anchor = np.asarray(layout["joints"]["root"]["position"])
    center = np.asarray(board["center"])
    floor = np.asarray(board["diamond"]) - center
    scale = board["scale"] * factor
    deepest = {name: {"spill_px": 0.0} for name in FEET}
    witnesses, results = {}, {}
    for clip, frames in receipt["poses"].items():
        total, peak, worst = 0, 0.0, "-@0"
        for reflected in (False, True):
            flip = np.array([-1, 1] if reflected else [1, 1])
            for index, frame in enumerate(frames):
                frame = receipt["live_walk_poses"][index] if clip == "walk" else frame
                paw_pixels, outside_pixels, screen_pixels = [], [], []
                previous_peak = peak
                for name in FEET:
                    bind = np.asarray(layout["joints"][name]["position"])
                    basis, pos = matrix(frame[name])
                    if clip == "walk":
                        planted = name in receipt["walk_supports"][index]
                    else:
                        planted = (bind[1] - pos[1]) * scale <= FLOOR_TOLERANCE
                    if not planted:
                        continue
                    # Reflection mirrors the complete posed square texel.
                    paint = points(paw_masks[name]) - bind
                    corners = np.einsum("...i,ij->...j", paint[:, None, :] + TEXEL_CORNERS, basis)
                    corners = (corners + pos - anchor) * flip * scale
                    deficit = INSET - edge_distance(corners, floor).min(axis=1)
                    paint = (np.einsum("...i,ij->...j", paint, basis) + pos - anchor) * flip * scale
                    outside = paint[deficit > 0]
                    paw_pixels.append(paint)
                    outside_pixels.append(outside)
                    if not len(outside):
                        continue
                    a, b, c, d, x, y = frame[name]
                    transform = [-a, b, -c, d, 2 * anchor[0] - x, y] if reflected else frame[name]
                    screen = raster(paw_masks[name], {name: transform}, layout, center - anchor * scale, scale)
                    screen_pixels.append(screen[edge_distance(screen - center, floor) < INSET])
                    depth = float(deficit.max())
                    if depth > peak:
                        peak, worst = depth, f"{name}@{index}"
                    if clip != "death" and depth > deepest[name]["spill_px"]:
                        deepest[name] = dict(spill_px=depth, clip=clip,
                                             frame=index, reflected=reflected)
                if screen_pixels:
                    total += len(np.unique(np.concatenate(screen_pixels), axis=0))
                if peak > previous_peak and clip != "death":
                    witnesses[clip] = (paw_pixels, outside_pixels, reflected)
        verdict = "EXEMPT" if clip == "death" else "FAIL" if peak > 0 else "PASS"
        print(f"DRR15 FOOTPRINT rear {clip} frames={2 * len(frames)} outside_px={total} worst={worst} {verdict}")
        results[clip] = verdict
        if clip in witnesses:
            paws, outside, reflected = witnesses[clip]
            path = OUT / "round2" / f"spill_{clip}.png"
            witness(path, floor, paws, outside)
            print(f"DRR15 SIZE WITNESS {clip} {worst} reflected={str(reflected).lower()} path={path.relative_to(ROOT)}")
    inside = sum(item["spill_px"] == 0.0 for item in deepest.values())
    height = ratio(factor)
    ok = height <= HEIGHT_LIMIT and inside == len(FEET)
    print(f"DRR15 SIZE drawn_height_ratio={height:.6f} factor={factor:.2f} soles_inside={inside}/4 "
          f"{'PASS' if ok else 'FAIL'}", flush=True)
    if not ok and factor == FACTORS[-1]:
        for name, item in deepest.items():
            sample = f"{item['clip']}@{item['frame']} reflected={str(item['reflected']).lower()}" if "clip" in item else "-"
            print(f"TODO_DESIGN_zekarion_rear_spill {name} deepest_px={item['spill_px']:.6f} {sample}")
    write(OUT / "registration_fit.json", dict(height_ratio=height, factor=factor, art_scale=ART_SCALE * factor,
                                             inside=inside, size_ok=ok, deepest_spill=deepest))
    return results, ok
