"""Measure and repair newly exposed seam texels after the hidden fill."""
from collections import defaultdict

import numpy as np

from fill import frame_scan, neighbours
from seam import EDITABLE, EDITS, MOTION_EDITS, inside, rest_stack, silhouette
from seam_frames import pixels_of
from source import read

VISIBLE_CAP = 12
SEAM_LIMIT = 2
SEAM_PARTS = (*EDITABLE, "socket_fore_near")


def outline_colour():
    return tuple(bytes.fromhex(read(EDITS)["outline_rgb"].removeprefix("#"))) + (255,)


def seam_edges(frame, floor):
    region = frame.region.copy()
    for x, y in floor:
        for a, b in neighbours(x, y):
            region[b, a] = True
    return silhouette(pixels_of(frame.final), region)


class SeamOwners:
    def __init__(self, layout, paints, pixels, target):
        self.parts = {part["name"]: (i, *part["offset"]) for i, part in enumerate(layout["parts"], 1)}
        self.names = [paint.name for paint in paints]
        self.pixels = pixels
        _, self.owner = rest_stack(layout, pixels)
        self.dark = np.all(target == outline_colour(), axis=2)

    def source(self, frame, x, y):
        index = frame.owner[y, x]
        if index < 0:
            return None
        name = self.names[index]
        _, ox, oy = self.parts[name]
        v, u = divmod(int(frame.final_uv[y, x]), self.pixels[name].shape[1])
        return name, u + ox, v + oy

    def eligibility(self, point):
        if point is None:
            return "protected"
        name, x, y = point
        index = self.parts[name][0]
        if name not in SEAM_PARTS or not inside(x, y):
            return "protected"
        if self.owner[y, x] > index:
            return "hidden"
        if self.owner[y, x] == index:
            return "visible" if self.dark[y-1:y+2, x-1:x+2].any() else "visible_ineligible"
        return "protected"

    def rgba(self, point):
        name, x, y = point
        _, ox, oy = self.parts[name]
        return self.pixels[name][y-oy, x-ox]

    def opaque(self, point):
        name, x, y = point
        _, ox, oy = self.parts[name]
        h, w = self.pixels[name].shape[:2]
        return ox <= x < ox+w and oy <= y < oy+h and self.rgba(point)[3] != 0

    def apply(self, points):
        colour = outline_colour()
        for point in points:
            self.rgba(point)[:] = colour


def plan_outlines(layout, paints, before, after, live, poses, target):
    owners = SeamOwners(layout, paints, after, target)
    old = {(edit["part"], edit["x"], edit["y"]) for edit in read(MOTION_EDITS) if edit["op"] == "outline"}
    hidden, witnesses = set(), []
    for key, frame in frame_scan(layout, paints, before, after, live, poses, target):
        _, floor = frame.partition_holes()
        _, unoutlined = seam_edges(frame, floor)
        for y, x in zip(*np.nonzero(unoutlined)):
            point = owners.source(frame, x, y)
            adjacent = {owners.source(frame, a, b) for a, b in neighbours(x, y)}
            witnesses.append((key, point, adjacent | {point}))
            if owners.eligibility(point) == "hidden":
                hidden.add(point)

    # Previous outlines are only kept when their own edge still needs them
    # after applying the new hidden outline candidates.
    retained = {point for _, point, covering in witnesses
                if point in hidden & old and not covering & (hidden - old)}
    hidden = (hidden - old) | retained
    visible = defaultdict(set)
    for key, point, covering in witnesses:
        eligibility = owners.eligibility(point)
        if eligibility.startswith("visible") and not covering & hidden:
            visible[point].add(key)

    eligible = {point for point in visible if owners.eligibility(point) == "visible"}
    applied = eligible if len(visible) <= VISIBLE_CAP else set()
    suggestions = []
    for point, frames in sorted(visible.items()):
        part, x, y = point
        suggestions.append({
            "part": part, "x": x, "y": y, "old": owners.rgba(point).tolist(),
            "frames": sorted(frames), "eligible": point in eligible, "applied": point in applied,
        })
    owners.apply(hidden | applied)
    print(f"DRR27 OUTLINE PLAN hidden={len(hidden)} previous_retained={len(retained)} "
          f"visible_eligible={len(eligible)} visible_ineligible={len(visible)-len(eligible)} "
          f"visible_applied={len(applied)}", flush=True)
    return [{"part": part, "x": x, "y": y, "op": "outline"}
            for part, x, y in sorted(hidden | applied)], suggestions
