"""Compare the shader walk with a four-neighbor flood on headless pose dumps."""
import argparse
import collections
import itertools
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

RADIUS = 2.0
THRESHOLD = 127


def classify(solid, count_components=True):
    """Flood runs of transparent texels, with a transparent border."""
    solid = np.pad(solid, 1)
    holes = np.zeros_like(solid)
    y_edges, x_edges = np.nonzero(np.diff(solid, axis=1, prepend=True, append=True))
    row_ends = np.searchsorted(y_edges, np.arange(1, solid.shape[0] + 1))
    endpoints = x_edges.tolist()
    rows = []
    start = 0
    for end in row_ends:
        rows.append(list(zip(endpoints[start:end:2], endpoints[start + 1:end:2])))
        start = end

    def flood(seed, seen):
        seen.add(seed)
        pending = collections.deque([seed])
        while pending:
            y, i = pending.popleft()
            lo, hi = rows[y][i]
            for ny in (y - 1, y + 1):
                if not 0 <= ny < len(rows):
                    continue
                for j, (left, right) in enumerate(rows[ny]):
                    if left >= hi:
                        break
                    if right > lo and (ny, j) not in seen:
                        seen.add((ny, j))
                        pending.append((ny, j))

    outside = set()
    flood((0, 0), outside)
    for y, spans in enumerate(rows):
        for i, (lo, hi) in enumerate(spans):
            if (y, i) not in outside:
                holes[y, lo:hi] = True
    if not count_components:
        return holes[1:-1, 1:-1], int(holes.sum())
    count = 0
    seen = set(outside)
    for y, spans in enumerate(rows):
        for i, _ in enumerate(spans):
            if (y, i) in seen:
                continue
            count += 1
            flood((y, i), seen)
    return holes[1:-1, 1:-1], count


def walk(solid, x, y, trace_cache):
    """CPU transcription of body_hole. Cache closed walks shared by rim pixels."""
    height, width = solid.shape
    if not (0 <= x < width and 0 <= y < height) or solid[y, x]:
        return False
    low_x, high_x, low_y, high_y = x, width - x - 1, y, height - y - 1
    if min(low_x, high_x) <= min(low_y, high_y):
        tx, ty = (-1 if low_x <= high_x else 1), 0
    else:
        tx, ty = 0, (-1 if low_y <= high_y else 1)
    start_dx, start_dy = -ty, tx

    def inside(px, py):
        return 0 <= px < width and 0 <= py < height

    def occupied(px, py):
        return inside(px, py) and solid[py, px]

    while True:
        wx, wy = x + tx, y + ty
        if not inside(wx, wy):
            return False
        if not solid[wy, wx]:
            x, y = wx, wy
            continue
        start = (x, y, start_dx, start_dy)
        if start in trace_cache:
            loop = trace_cache[start]
        else:
            dx, dy = start_dx, start_dy
            turns = 0
            edges = []
            while True:
                edges.append((x, y, dx, dy))
                if occupied(x + dx, y + dy):
                    wx, wy = x + dx, y + dy
                    dx, dy = -dy, dx
                    turns += 1
                elif not occupied(wx + dx, wy + dy):
                    x, y = wx + dx, wy + dy
                    dx, dy = dy, -dx
                    turns -= 1
                else:
                    x, y, wx, wy = x + dx, y + dy, wx + dx, wy + dy
                if not inside(x, y):
                    turns = -1
                    break
                if (x, y, dx, dy) == start:
                    break
                if len(edges) > width * height * 4:
                    raise AssertionError("boundary walk failed to close")
            loop = (turns, edges)
            if inside(x, y):
                for edge in edges:
                    trace_cache[edge] = loop
        turns, edges = loop
        if turns > 0:
            return True
        if turns == -1:
            return False
        x, y, _, _ = start
        advance = max(
            (px - x) * tx + (py - y) * ty
            for px, py, _, _ in edges
            if (px - x) * start_dx + (py - y) * start_dy == 0
        )
        if advance <= 0:
            raise AssertionError(f"outside contour did not advance {start}")
        x += tx * advance
        y += ty * advance


def alpha_of(path):
    image = Image.open(path)
    return np.asarray(image if image.mode == "L" else image.convert("RGBA").getchannel("A"))


def sample(alpha, x, y):
    """Existing clamp-to-region alpha behavior, including fractional rim taps."""
    height, width = alpha.shape
    valid = (x >= 0) & (x <= width) & (y >= 0) & (y <= height)
    ax, ay = np.floor(x - 0.5).astype(int), np.floor(y - 0.5).astype(int)
    fx, fy = x - 0.5 - ax, y - 0.5 - ay
    x0, x1 = np.clip(ax, 0, width - 1), np.clip(ax + 1, 0, width - 1)
    y0, y1 = np.clip(ay, 0, height - 1), np.clip(ay + 1, 0, height - 1)
    a = alpha[y0, x0] * (1 - fx) + alpha[y0, x1] * fx
    b = alpha[y1, x0] * (1 - fx) + alpha[y1, x1] * fx
    return np.where(valid, a * (1 - fy) + b * fy, 0)


def compare(alpha, rect, budget=None):
    solid = alpha > THRESHOLD
    holes, count = classify(solid)
    height, width = alpha.shape
    left, top, rect_width, rect_height, zoom = rect
    sx, sy = width / rect_width, height / rect_height
    pad = math.ceil(RADIUS * zoom)
    y, x = np.ogrid[math.floor(top) - pad:math.ceil(top + rect_height) + pad,
                    math.floor(left) - pad:math.ceil(left + rect_width) + pad]
    x, y = (x + 0.5 - left) * sx, (y + 0.5 - top) * sy
    center = sample(alpha, x, y)
    outside = center.copy()
    for samples, radius in ((16, RADIUS), (8, RADIUS / 2)):
        for i in range(samples):
            phase = i * math.tau / samples
            tap = sample(alpha, x + math.cos(phase) * radius * sx * zoom, y + math.sin(phase) * radius * sy * zoom)
            np.maximum(outside, tap, out=outside)
    old = np.rint((outside - center) * 0.80).astype(np.uint8)
    keep = np.ones_like(old, dtype=bool)
    exterior = np.ones_like(old, dtype=bool)
    where = {}
    for yy, xx in zip(*np.nonzero(old)):
        px, py = int(x[0, xx] // 1), int(y[yy, 0] // 1)
        if 0 <= px < width and 0 <= py < height and not solid[py, px]:
            where.setdefault((px, py), []).append((yy, xx))
    # Straight rays skip tracing exactly where the shader would take an exit.
    accum = (
        np.logical_or.accumulate(solid, axis=1),
        np.logical_or.accumulate(solid[:, ::-1], axis=1)[:, ::-1],
        np.logical_or.accumulate(solid, axis=0),
        np.logical_or.accumulate(solid[::-1, :], axis=0)[::-1, :],
    )
    cache = {}
    bounded = None
    if budget is not None:
        from walk_metrics import Walks
        bounded = Walks(solid)
    before = 0
    for (px, py), pixels in where.items():
        expected = bool(holes[py, px])
        if bounded is not None:
            hole, steps, _ = bounded.measure(px, py)
            enclosed = hole and steps <= budget
        else:
            enclosed = all(ray[py, px] for ray in accum) and walk(solid, px, py, cache)
            if enclosed != expected:
                raise AssertionError(f"shader walk disagrees with flood at {(px, py)}")
        if expected:
            before += len(pixels)
            for yy, xx in pixels:
                exterior[yy, xx] = False
        if enclosed:
            for yy, xx in pixels:
                keep[yy, xx] = False
    new = np.where(keep, old, 0)
    after = np.count_nonzero(new[~exterior])
    changed = np.count_nonzero(old[exterior] != new[exterior])
    unchanged = np.count_nonzero(old[exterior]) - changed
    return int(count), before, int(after), int(unchanged), int(changed), old.tobytes() == new.tobytes()


def write_rest(args):
    units = collections.defaultdict(list)
    roster = []
    edge_same = edge_changed = 0
    body_views = body_changes = 0
    hole_remaining = 0
    budget = None
    if args.bounded:
        from walk_metrics import shader_budget
        budget = shader_budget()
    for folder in sorted(args.input.glob("*/*")):
        type, view = folder.parts[-2:]
        alpha = alpha_of(folder / "rest.png")
        rect = json.loads((folder / "size.json").read_text())
        if args.baseline is not None:
            reference = args.baseline / type / view
            body_views += 1
            body_changes += int(
                not np.array_equal(alpha, alpha_of(reference / "rest.png"))
                or rect != json.loads((reference / "size.json").read_text())
            )
        count, before, after, same, changed, identical = compare(alpha, rect, budget)
        hole_remaining += after
        edge_same += same
        edge_changed += changed
        units[type].append((count, identical))
        if count:
            print(f"FEL36 HOLES {type} {view} rest holes={count} rim_px_in_holes before={before} after={after}")
            roster.append({"unit": type, "view": view})
    if not units:
        raise SystemExit("FEL36 no headless rest poses")
    no_holes = [view for view in units.values() if not any(count for count, _ in view)]
    no_holes_changed = sum(not all(identical for _, identical in views) for views in no_holes)
    if body_views:
        print(f"FEL36 BODY_INPUTS views={body_views} changed={body_changes}")
    print(f"FEL36 OUTER_RIM unchanged={edge_same} changed={edge_changed}")
    print(f"FEL36 UNCHANGED units={len(no_holes)} changed={no_holes_changed}")
    args.output.write_text(json.dumps(roster, indent=2) + "\n")
    return bool(hole_remaining or body_changes or edge_changed or no_holes_changed)


def read_clips(args):
    clips = collections.defaultdict(list)
    for frame in sorted(args.input.glob("*/*/*/*.png")):
        unit, view, clip = frame.parts[-4:-1]
        clips[unit, clip].append((view, frame))
    if not clips:
        raise SystemExit("FEL36 no headless clips")
    budget = None
    if args.bounded:
        from walk_metrics import Walks, shader_budget
        budget = shader_budget()
    for (unit, clip), frames in sorted(clips.items()):
        hole_areas = set()
        after = 0
        previous = {}
        openings = 0
        for view, frame in frames:
            solid = alpha_of(frame) > THRESHOLD
            holes, area = classify(solid, count_components=False)
            hole_areas.add(area)
            cache = {}
            bounded = Walks(solid) if budget is not None else None
            # Examine every enclosed texel, including ones outside the rim's
            # reach. A successful walk zeroes the kernel at every such texel.
            for y, x in zip(*np.nonzero(holes)):
                if bounded is not None:
                    hole, steps, _ = bounded.measure(int(x), int(y))
                    after += int(not hole or steps > budget)
                else:
                    after += int(not walk(solid, int(x), int(y), cache))
            if view in previous:
                opened = np.flatnonzero(previous[view] & ~holes & ~solid)
                if opened.size:
                    y, x = divmod(int(opened[0]), solid.shape[1])
                    if walk(solid, x, y, cache):
                        raise AssertionError(f"newly open texel still suppressed in {frame}")
                    openings += 1
            previous[view] = holes
        print(f"FEL36 CLIP {unit} {clip} frames={len(frames)} rim_px_in_holes={after} "
              f"hole_area={min(hole_areas)}..{max(hole_areas)} opening_frames={openings}", flush=True)
        if after:
            return 1
    return 0


def check_topology():
    def verify(solid):
        holes, _ = classify(solid)
        cache = {}
        for y, x in itertools.product(range(solid.shape[0]), range(solid.shape[1])):
            if walk(solid, x, y, cache) != holes[y, x]:
                raise AssertionError(f"walk disagrees with flood at {(x, y)}: {solid}")

    for values in itertools.product((0, 1), repeat=9):
        verify(np.array(values, dtype=bool).reshape(3, 3))
    rng = np.random.default_rng(36)
    for probability in (0.1, 0.25, 0.5, 0.75, 0.9):
        for _ in range(1000):
            verify(rng.random((9, 9)) < probability)
    print("FEL36 TOPOLOGY exhaustive_3x3=512 seeded_9x9=5000 changed=0")
    return 0


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("mode", choices=("rest", "clips", "topology"))
    parser.add_argument("input", type=Path, nargs="?")
    parser.add_argument("output", type=Path, nargs="?")
    parser.add_argument("--baseline", type=Path)
    parser.add_argument("--bounded", action="store_true", help="Apply the shader step budget to pose comparisons.")
    args = parser.parse_args()
    if args.mode == "topology":
        return check_topology()
    if args.input is None or (args.mode == "rest" and args.output is None):
        parser.error("rest and clips need a pose directory. rest also needs a roster output.")
    return write_rest(args) if args.mode == "rest" else read_clips(args)


if __name__ == "__main__":
    raise SystemExit(main())
