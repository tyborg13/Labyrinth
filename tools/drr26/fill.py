"""Grow hidden rear paint to repair tears measured against the round-3 target."""
from collections import Counter, defaultdict
import gzip
import heapq
import json

import numpy as np
from PIL import Image

from proof import CLIPS, enclosed_positions
from seam import HERE, LIMIT, NEIGHBOURS, frame_rows, rest_stack
from seam_frames import Frame

FILL_PARTS = ("torso", "socket_fore_near")
OUTSIDE_CAP = 3


def round3_receipt(name):
    with gzip.open(HERE / f"round3_{name}.json.gz", "rt") as stream:
        return json.load(stream)


def frame_scan(layout, paints, before, after, live, poses, target):
    offsets = {part["name"]: part["offset"] for part in layout["parts"]}
    anchor = np.asarray(layout["floor_anchor"])
    for clip in CLIPS:
        for side in "lr":
            scale, rows = frame_rows(live, poses, clip, side)
            for index, row in enumerate(rows, 1):
                yield (clip, side, index), Frame(
                    paints, row, anchor, scale, before, after, target[..., 3], offsets)


def neighbours(x, y):
    return [(x + dx, y + dy) for dx, dy in NEIGHBOURS]


class Growth:
    def __init__(self, name, layout, pixels, rest_owner):
        self.name = name
        index, part = next((i, part) for i, part in enumerate(layout["parts"], 1) if part["name"] == name)
        self.ox, self.oy = part["offset"]
        self.pixels = pixels
        h, self.width = pixels.shape[:2]
        y, x = np.indices((h, self.width))
        x0, y0, x1, y1 = LIMIT
        x, y = x + self.ox, y + self.oy
        hidden = rest_owner[y, x] > index
        allowed = hidden & (pixels[..., 3] == 0) & (x0 <= x) & (x <= x1) & (y0 <= y) & (y <= y1)
        self.allowed = set(zip(x[allowed].tolist(), y[allowed].tolist()))
        self.original = set(zip(x[pixels[..., 3] != 0].tolist(), y[pixels[..., 3] != 0].tolist()))
        self.outside = defaultdict(dict)
        self.exposed = defaultdict(dict)
        self.blocked = set()

    def point(self, uv):
        y, x = divmod(int(uv), self.width)
        return x + self.ox, y + self.oy

    def track(self, key, frame, floor):
        uv = frame.maps[self.name]
        exposed = (frame.final >> 24 == 0) & (uv >= 0)
        y, x = np.nonzero(exposed)
        for px, py, source in zip(x.tolist(), y.tolist(), uv[exposed].tolist()):
            point = self.point(source)
            if point in self.allowed:
                screen = (px, py)
                self.exposed[point].setdefault(key, set()).add(screen)
                if frame.base[py, px] >> 24 == 0:
                    self.outside[point].setdefault(key, set()).add(screen)
        for x, y in floor:
            if uv[y, x] >= 0:
                self.blocked.add(self.point(uv[y, x]))

    def waves(self, selected):
        pending = selected.copy()
        occupied = self.original.copy()
        depth = {}
        while pending:
            wave = {point for point in pending if any(donor in occupied for donor in neighbours(*point))}
            if not wave:
                raise ValueError("Retained fill has no four-connected donor")
            depth.update(dict.fromkeys(wave, 1 + max(depth.values(), default=0)))
            occupied.update(wave)
            pending.difference_update(wave)
        return depth

    def route(self, target, existing, allowed):
        # Prefer paths that add the least visible spill across the full sample.
        # Equal exposure favors fewer texels, then the established donor order.
        if target not in allowed:
            return ()
        queue = [(0, 0, (), target, (target,))]
        visited = set()
        while queue:
            exposure, steps, order, point, path = heapq.heappop(queue)
            if point in visited:
                continue
            visited.add(point)
            for index, donor in enumerate(neighbours(*point)):
                if donor in existing:
                    return path
                if donor in allowed and donor not in visited:
                    cost = sum(map(len, self.outside[donor].values()))
                    heapq.heappush(queue, (exposure + cost, steps + 1, (*order, index), donor, (*path, donor)))
        return ()

    def select(self, needed, exposure, holes):
        selected = set()
        reached = set()
        effects = defaultdict(set)
        blocked_routes = set()
        for target, count in sorted(needed.items(), key=lambda pair: (-pair[1], pair[0])):
            if target not in selected:
                # Exclude a texel if its addition alone would overspend the
                # remaining budget. Replan when a whole route would overspend.
                allowed = {point for point in self.allowed - self.blocked
                           if all(len(exposure[key] | pixels) <= OUTSIDE_CAP
                                  for key, pixels in self.outside[point].items())}
                fixed = self.original | selected
                alternatives = [frozenset()]
                tried = set()
                while alternatives:
                    excluded = alternatives.pop()
                    if excluded in tried:
                        continue
                    tried.add(excluded)
                    path = self.route(target, fixed, allowed - excluded)
                    if not path:
                        continue
                    spill = defaultdict(set)
                    added = defaultdict(set)
                    for point in path:
                        for key, positions in self.outside[point].items():
                            spill[key].update(positions)
                        for key, positions in self.exposed[point].items():
                            added[key].update(positions)
                    over = next((key for key in sorted(spill)
                                 if len(exposure[key] | spill[key]) > OUTSIDE_CAP), None)
                    if over is None:
                        enclosed = next((key for key in sorted(added)
                                         if holes.new_tears(key, effects[key] | added[key])), None)
                        if enclosed is not None:
                            blocked_routes.add(target)
                            # Try routes that omit a texel visible in this
                            # frame. The filled destination is required.
                            alternatives.extend(excluded | {point} for point in path if point != target
                                                and self.exposed[point].get(enclosed, set()) - effects[enclosed])
                            continue
                        for key, positions in spill.items():
                            exposure[key].update(positions)
                        for key, positions in added.items():
                            effects[key].update(positions)
                        selected.update(path)
                        break
                    # Every valid alternative must avoid at least one of the
                    # new texels contributing to this over-budget frame.
                    alternatives.extend(excluded | {point} for point in path if point != target
                                        and self.outside[point].get(over, set()) - exposure[over])
            if target in selected:
                reached.add(target)
        return selected, reached, blocked_routes

    def prune(self, selected, reached):
        # A route may have joined earlier paint through a different donor.
        # Drop any connector whose removal leaves all tear texels reachable.
        for point in sorted(selected - reached):
            pending = selected - {point}
            frontier = {p for p in pending if any(n in self.original for n in neighbours(*p))}
            connected = set()
            while frontier:
                connected.update(frontier)
                frontier = {n for p in frontier for n in neighbours(*p) if n in pending - connected}
            if reached <= connected:
                selected = connected
        return selected

    def apply(self, selected, depth):
        result = []
        occupied = self.original.copy()
        for step in sorted({depth[point] for point in selected}):
            wave = sorted(point for point in selected if depth[point] == step)
            for x, y in wave:
                sx, sy = next(p for p in neighbours(x, y) if p in occupied)
                self.pixels[y-self.oy, x-self.ox] = self.pixels[sy-self.oy, sx-self.ox]
                result.append({"part": self.name, "x": x, "y": y, "op": "fill", "donor": [sx, sy], "step": step})
            occupied.update(wave)
        return result


def plan_fill(layout, paints, before, after, live, poses, target):
    _, owner = rest_stack(layout, after)
    groups = [Growth(name, layout, after[name], owner) for name in FILL_PARTS]
    tear_candidates = {}
    floor_keys = set()
    holes = TearCheck()
    for key, frame in frame_scan(layout, paints, before, after, live, poses, target):
        tears, floor = frame.partition_holes()
        holes.record(key, frame, tears)
        floor_keys.update((*key, x, y) for x, y in floor)
        for group in groups:
            group.track(key, frame, floor)
        for x, y in tears:
            uv = [frame.maps[group.name][y, x] for group in groups]
            tear_candidates[(*key, x, y)] = [
                group.point(index) if index >= 0 else None for group, index in zip(groups, uv)]
    print(f"DRR27 BEFORE FILL tears={len(tear_candidates)} open_floor={len(floor_keys)}", flush=True)

    recipes = []
    pending = tear_candidates
    exposure = defaultdict(set)
    retained_spill = defaultdict(set)
    for i, group in enumerate(groups):
        needed = Counter(points[i] for points in pending.values() if points[i] in group.allowed)
        selected, reached, blocked_routes = group.select(needed, exposure, holes)
        pruned = group.prune(selected, reached)
        if holes.preserves(pruned, group.exposed):
            selected = pruned
        for point in selected:
            for key, positions in group.outside[point].items():
                retained_spill[key].update(positions)
        exposure = defaultdict(set, {key: positions.copy() for key, positions in retained_spill.items()})
        recipes.extend(group.apply(selected, group.waves(selected)))
        print(f"DRR27 FILL PLAN part={group.name} required={len(needed)} covered={len(reached)} "
              f"selected={len(selected)} outside_max={max(map(len, exposure.values()), default=0)}", flush=True)
        pending = {key: points for key, points in pending.items() if points[i] not in selected}
        group.blocked_routes = blocked_routes
    unresolved = []
    for key, points in sorted(pending.items()):
        candidates = []
        for point, group in zip(points, groups):
            outside = max(map(len, group.outside[point].values()), default=0)
            candidates.append({"part": group.name, "rest": point,
                               "reason": "outside_mesh" if point is None else
                               "rest_not_hidden" if point not in group.allowed else
                               "exceeds_cap_alone" if outside > OUTSIDE_CAP else
                               "growth_would_enclose_new_tear" if point in group.blocked_routes else
                               "no_growth_route_with_budget",
                               "outside_max": outside})
        unresolved.append({"position": key, "candidates": candidates})
    return recipes, unresolved


class TearCheck:
    """Check that growth cannot turn exterior background into a new tear."""
    def __init__(self):
        self.frames = {}
        self.known = {}

    def record(self, key, frame, tears):
        opaque = frame.final >> 24 != 0
        candidate = (frame.base >> 24 != 0) & ~opaque & frame.rest_covered
        self.frames[key] = (opaque.shape, np.packbits(opaque), np.packbits(candidate))
        self.known[key] = set(tears)

    def new_tears(self, key, added):
        shape, opaque_bits, candidate_bits = self.frames[key]
        size = shape[0] * shape[1]
        alpha = np.unpackbits(opaque_bits, count=size).reshape(shape)
        candidate = np.unpackbits(candidate_bits, count=size).reshape(shape).astype(bool)
        x, y = zip(*added)
        alpha[y, x] = 255
        candidate[y, x] = False
        tears = enclosed_positions(Image.fromarray(alpha), candidate)
        return any(point not in self.known[key] for point in tears)

    def preserves(self, selected, exposed):
        added = defaultdict(set)
        for point in selected:
            for key, positions in exposed[point].items():
                added[key].update(positions)
        return not any(self.new_tears(key, positions) for key, positions in added.items())
