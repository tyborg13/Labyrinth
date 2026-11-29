#!/usr/bin/env python3
"""Fit one floor anchor per view to the complete painted contact envelope."""
import argparse
from collections import defaultdict
from dataclasses import dataclass
import json
from pathlib import Path

import numpy as np

from footprint import (ACTION_CLIPS, FLOOR_TOLERANCE, INSET, PAWS, SOLE_ROWS,
                       TAILS, apply, contact, matrix, points, raster, read, signed_distances)

# The inward normals in board order, measured from the 2:1 tile projection.
NORMALS = np.array(((-1, 2), (-1, -2), (1, -2), (1, 2))) / np.sqrt(5)
EXEMPT_CLIPS = {"walk", "death"}
CENTROID_LIMIT = 10.0
ANCHOR_STORAGE_SLACK = 0.0001
MIN_SCALE_HUNDREDTHS = 140
FIT_PRECISION = 1e-8
MARGIN_TOLERANCE = 1e-6
EDGE_PAIRS = np.triu_indices(4, 1)


@dataclass
class Frame:
    take: str
    index: int
    clip: str
    polygon: np.ndarray
    ratio: float
    pose: dict
    planted: dict
    mirrored: bool
    body_offset: np.ndarray

    @property
    def center(self):
        return self.polygon.mean(axis=0)


@dataclass
class Part:
    bone: str
    paint: np.ndarray
    bind: np.ndarray
    floor: float
    mask: tuple

    def transform(self, frame, multiplier, finite_paw_prefix):
        basis, origin = matrix(frame.pose[self.bone])
        if frame.clip == "walk" and self.bone.startswith(finite_paw_prefix):
            # The finite IK keeps the rigid sole level. Its travel in source
            # units changes inversely with scale to cancel the same tile step.
            origin = self.bind + (origin - self.bind) / multiplier
        return basis, origin


class View:
    def __init__(self, layout, masks, frames, *, paws=PAWS, tails=TAILS,
                 action_clips=ACTION_CLIPS, fore_prefix="talon_", finite_paw_prefix="foot_",
                 tail_floor=None):
        self.layout = layout
        self.frames = frames
        self.paws = paws
        self.tails = tails
        self.action_clips = action_clips
        self.fore_prefix = fore_prefix
        self.finite_paw_prefix = finite_paw_prefix
        self.centroid = np.mean([contact(masks[name]) for name in paws], axis=0)
        self.parts = {}
        for name in paws + tails:
            if name not in masks:
                continue
            mask = masks[name]
            bone = mask[0]
            bind = np.array(layout["joints"][bone]["position"])
            paint = points(mask) - bind
            floor = max(contact(masks[paw])[1] for paw in paws) if name == "tail_socket" else paint[:, 1].max() + bind[1]
            if name in tails and tail_floor is not None:
                floor = tail_floor[name]
            if name in paws:
                floor = contact(mask)[1]
            self.parts[name] = Part(bone, paint, bind, floor, mask)

    def planted_parts(self, frame, scale, multiplier, with_tail):
        for name, part in self.parts.items():
            if name in self.tails and not with_tail:
                continue
            if name in self.paws and not frame.planted.get(name, True):
                continue
            basis, origin = part.transform(frame, multiplier, self.finite_paw_prefix)
            if name in self.tails or frame.clip in self.action_clips and name.startswith(self.fore_prefix):
                y = apply(part.paint, basis)[:, 1] + origin[1]
                underside = y.max() if name in self.tails else y[y > y.max() - SOLE_ROWS].mean()
                distance = underside - part.floor
                if (abs(distance) if name in self.tails else -distance) * scale > FLOOR_TOLERANCE:
                    continue
            yield name, part, basis, origin


def make_views(geometry, homes, live_paths, project, dragon):
    from footprint import load_parts
    views = {}
    art_scale = geometry["art_scale"]
    for name, clips in geometry["poses"].items():
        layout, masks = load_parts(project, dragon, name)
        frames = []
        for clip, poses in clips.items():
            for index, (pose, meta) in enumerate(zip(poses, geometry["contacts"][name][clip])):
                shift = np.zeros(2)
                if clip == "walk":
                    shift = np.array(geometry["step"]) * meta["phase"] * (1 if name == "front" else -1)
                frames.append(Frame(clip, index, clip, np.array(geometry["diamond"]) + shift,
                                    geometry["scale"] / art_scale, pose,
                                    {paw: meta.get(paw, clip != "walk" or paw.startswith("foot_"))
                                     for paw in PAWS}, False, np.zeros(2)))
        views[name] = View(layout, masks, frames)
    for path in live_paths:
        take = read(path)
        groups = {path.stem: take["live_frames"]} if "live_frames" in take else {
            f"{path.stem}-{row['tiles']}-tiles": row["live_frames"] for row in take["strides"]
        }
        for label, frames in groups.items():
            for index, frame in enumerate(frames):
                view = frame["view"]
                pose = frame["pose"]
                root_basis, root_origin = matrix(pose["root"])
                mirrored = root_basis[0, 0] < 0
                flip = np.array((-1 if mirrored else 1, 1))
                anchor = np.array(frame.get("render_anchor", homes[view]))
                # Undo the rig canvas padding and mirror before comparing
                # source-space extrema across both orientations of a view.
                raw_root = np.array(frame.get("bind_root", homes[view]))
                translation = root_origin - raw_root * flip
                normalized = {joint: [*(basis * flip).ravel(), *((origin - translation) * flip)]
                              for joint, value in pose.items() for basis, origin in (matrix(value),)}
                polygon = np.array(frame["diamond"])
                body_offset = np.array(frame["origin"]) + (translation + anchor * flip) * frame["scale"] - polygon.mean(axis=0)
                views[view].frames.append(Frame(f"live-{label}", index, frame["clip"], polygon,
                                               frame["scale"] / art_scale, normalized,
                                               frame["planted"], mirrored, body_offset))
    return views


def edge_offsets(poly, origin):
    return np.einsum("ij,ij->i", origin - poly, NORMALS) - INSET


@dataclass
class Envelope:
    offsets: np.ndarray
    weights: np.ndarray
    witnesses: list


def envelope(view, art_scale, reference, with_tail):
    # Keep the most restrictive frame for each parallel edge and screen scale.
    # This preserves the full set of inequalities, including zoomed action takes.
    groups = {}
    multiplier = art_scale / reference
    for frame in view.frames:
        if frame.clip in EXEMPT_CLIPS:
            continue
        scale = frame.ratio * art_scale
        flip = np.array((-1 if frame.mirrored else 1, 1))
        normals = NORMALS * flip
        offset = edge_offsets(frame.polygon, frame.center + frame.body_offset)
        for name, part, basis, origin in view.planted_parts(frame, scale, multiplier, with_tail):
            source = apply(part.paint, basis) + origin - view.centroid
            projection = apply(source, normals.T).min(axis=0)
            # The complete opaque texel, including its four corners, is in
            # bounds at positive margin regardless of the raster grid phase.
            radii = 0.5 * np.abs(apply(basis, normals.T)).sum(axis=0)
            margins = offset + (projection - radii) * scale
            if frame.mirrored:
                margins = margins[[3, 2, 1, 0]]
            key = float(scale)
            if key not in groups:
                groups[key] = (margins.copy(), [(name, frame)] * 4)
                continue
            minima, witnesses = groups[key]
            for edge in np.flatnonzero(margins < minima):
                minima[edge] = margins[edge]
                witnesses[edge] = (name, frame)
    weights = np.array(list(groups))
    return Envelope(np.stack([rows[0] for rows in groups.values()]), weights,
                    [rows[1] for rows in groups.values()])


def nearest_feasible(lower):
    # The nearest point of a 2-D half-plane intersection is the origin, the
    # orthogonal projection on one edge, or an intersection of two edges.
    starts, ends = EDGE_PAIRS
    bases = np.stack((NORMALS[starts], NORMALS[ends]), axis=1)
    valid = np.abs(np.linalg.det(bases)) > FIT_PRECISION
    intersections = np.linalg.solve(bases[valid], np.column_stack((lower[starts], lower[ends]))[valid, :, None]).squeeze(-1)
    candidates = np.concatenate((np.zeros((1, 2)), NORMALS * lower[:, None], intersections))
    valid = np.all(apply(candidates, NORMALS.T) >= lower - FIT_PRECISION, axis=1)
    if not valid.any():
        return None
    choices = candidates[valid]
    return choices[np.argmin(np.linalg.norm(choices, axis=1))]


def fit_view(view, art_scale, reference, with_tail):
    samples = envelope(view, art_scale, reference, with_tail)
    max_scale = samples.weights.max()
    weights = samples.weights / max_scale
    lo = samples.offsets.min()
    hi = lo + CENTROID_LIMIT
    shift = np.zeros(2)

    while hi - lo > FIT_PRECISION:
        target = (lo + hi) / 2
        lower = np.max((target - samples.offsets) / weights[:, None], axis=0)
        point = nearest_feasible(lower)
        if point is None or np.linalg.norm(point) > CENTROID_LIMIT - ANCHOR_STORAGE_SLACK:
            hi = target
        else:
            lo, shift = target, point
    anchor = np.round(view.centroid - shift / max_scale, 6)
    # Round toward the centroid if decimal serialization crossed the circle.
    if np.linalg.norm(view.centroid - anchor) * max_scale > CENTROID_LIMIT:
        anchor = np.round(anchor + (view.centroid - anchor) * 1e-7, 6)
    source_shift = view.centroid - anchor
    margins = samples.offsets + apply(source_shift[None, :], NORMALS.T) * samples.weights[:, None]
    camera, edge = np.unravel_index(np.argmin(margins), margins.shape)
    name, frame = samples.witnesses[camera][edge]
    margin = margins[camera, edge]
    return {"anchor": anchor.tolist(), "centroid_distance_px": float(np.linalg.norm(source_shift) * max_scale),
            "min_margin_px": float(margin), "worst": f"{name}@{frame.index}", "take": frame.take,
            "pass": bool(margin >= -MARGIN_TOLERANCE)}


def footprint(view, art_scale, reference, anchor, with_tail, option, facing):
    rows = defaultdict(list)
    multiplier = art_scale / reference
    for frame in view.frames:
        scale = frame.ratio * art_scale
        flip = np.array((-1 if frame.mirrored else 1, 1))
        origin = frame.center + frame.body_offset - anchor * flip * scale
        spilled = []
        worst = (0, "-")
        for name, part, basis, position in view.planted_parts(frame, scale, multiplier, with_tail):
            pose = {part.bone: [*(basis * flip).ravel(), *(position * flip)]}
            pixels = raster(part.mask, pose, view.layout, origin, scale)
            outside = pixels[signed_distances(pixels, frame.polygon).min(axis=1) < INSET]
            if len(outside):
                spilled.append(outside)
                worst = max(worst, (len(outside), name))
        count = len(np.unique(np.concatenate(spilled), axis=0)) if spilled else 0
        rows[frame.take].append((count, worst, frame.index, frame.clip))
    result = {}
    for clip, frames in rows.items():
        total = sum(frame[0] for frame in frames)
        peak = max(frame[0] for frame in frames)
        (_, part), index = max((frame[1], frame[2]) for frame in frames) if peak else ((0, "-"), 0)
        verdict = "EXEMPT" if frames[0][3] in EXEMPT_CLIPS else "FAIL" if peak else "PASS"
        print(f"DRR05 FOOTPRINT option={option} {facing} {clip} frames={len(frames)} "
              f"outside_px={total} max_outside_px={peak} worst={part}@{index} {verdict}")
        result[clip] = {"outside_px": total, "max_outside_px": peak, "worst": f"{part}@{index}", "verdict": verdict}
    return result


def fit(views, base_scale):
    option_a = {name: fit_view(view, base_scale, base_scale, False)
                for name, view in views.items()}
    search = {}
    for hundredths in range(round(base_scale * 100), MIN_SCALE_HUNDREDTHS - 1, -1):
        scale = hundredths / 100
        options = {name: fit_view(view, scale, base_scale, True) for name, view in views.items()}
        search[f"{scale:.2f}"] = options
        if all(row["pass"] for row in options.values()):
            break
    return {"A": {"scale": base_scale, "views": option_a},
            "B": {"scale": scale, "views": options}, "B_search": search}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("geometry", type=Path)
    parser.add_argument("--live", type=Path, nargs="+", default=[])
    parser.add_argument("--live-geometry", type=Path,
                        help="anchor and bind registration used to capture the live samples")
    parser.add_argument("--project", type=Path, default=Path.cwd())
    parser.add_argument("--dragon", required=True)
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--options-out", type=Path, help="write compact profile data for the native stills")
    args = parser.parse_args()
    geometry = read(args.geometry)["geometry"]
    homes = read(args.live_geometry)["geometry"]["anchor"] if args.live_geometry else geometry["anchor"]
    views = make_views(geometry, homes, args.live, args.project, args.dragon)
    base_scale = geometry["art_scale"]
    result = fit(views, base_scale)
    result["dragon"] = args.dragon
    for option in ("A", "B"):
        row = result[option]
        scale = row["scale"]
        for view, sample in row["views"].items():
            print(f"DRR05 FIT option={option} scale={scale:.2f} view={view} "
                  f"min_margin_px={sample['min_margin_px']:.6f} worst={sample['worst']} "
                  f"{'PASS' if sample['pass'] else 'FAIL'}")
            print(f"DRR05 ANCHOR option={option} {view} source={sample['anchor']} "
                  f"centroid_distance_px={sample['centroid_distance_px']:.6f} take={sample['take']}")
        worst_view, worst = min(row["views"].items(), key=lambda entry: entry[1]["min_margin_px"])
        row["pass"] = all(sample["pass"] for sample in row["views"].values())
        print(f"DRR05 FIT option={option} scale={scale:.2f} view=overall min_margin_px={worst['min_margin_px']:.6f} "
              f"worst={worst['worst']} {'PASS' if row['pass'] else 'FAIL'}")
        row["worst_view"] = worst_view
        for name, view in views.items():
            anchor = np.array(row["views"][name]["anchor"])
            row["views"][name]["footprint"] = footprint(view, scale, base_scale, anchor, option == "B", option, name)
    legal_scales = sum(all(view["pass"] for view in rows.values()) for rows in result["B_search"].values())
    print(f"DRR05 SCALE SEARCH option=B tested={len(result['B_search'])} passing={legal_scales}")
    args.report.write_text(json.dumps(result, indent=2) + "\n")
    if args.options_out:
        profiles = {"dragon": args.dragon}
        for option in ("A", "B"):
            row = result[option]
            profiles[option] = {"scale": row["scale"], "pass": row["pass"], "views": {
                view: {"anchor": fit["anchor"]} for view, fit in row["views"].items()}}
        args.options_out.write_text(json.dumps(profiles, indent=2) + "\n")


if __name__ == "__main__":
    main()
