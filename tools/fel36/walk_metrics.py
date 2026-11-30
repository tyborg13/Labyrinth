"""Count shared shader steps on the round-0 pose corpus and the live idle fixture."""
import argparse
from bisect import bisect_left, bisect_right
from collections import Counter
import json
import math
from pathlib import Path
import re

import numpy as np

from audit import THRESHOLD, alpha_of, classify, sample

SHADER = Path(__file__).resolve().parents[2] / "scripts/board_occlusion_silhouettes.gdshader"


class Walks:
    """Memoize contour orbits while counting the steps an individual shader invocation needs."""

    def __init__(self, solid):
        self.solid = solid
        self.height, self.width = solid.shape
        self.rows = {}
        self.columns = {}
        self.contours = {}
        self.escapes = {}
        self.no_wall = -1
        yy, xx = np.ogrid[:self.height, :self.width]
        self.blocked = (~solid
            & solid.any(axis=1)[:, None] & solid.any(axis=0)[None, :]
            & (xx > solid.argmax(axis=1)[:, None])
            & (xx < self.width - 1 - solid[:, ::-1].argmax(axis=1)[:, None])
            & (yy > solid.argmax(axis=0)[None, :])
            & (yy < self.height - 1 - solid[::-1, :].argmax(axis=0)[None, :]))

    def inside(self, x, y):
        return 0 <= x < self.width and 0 <= y < self.height

    def occupied(self, x, y):
        return self.inside(x, y) and self.solid[y, x]

    def wall(self, x, y, tx, ty):
        if tx:
            stripes, line, at = self.rows, y, x
            if line not in stripes:
                stripes[line] = np.flatnonzero(self.solid[y]).tolist()
            direction = tx
        else:
            stripes, line, at = self.columns, x, y
            if line not in stripes:
                stripes[line] = np.flatnonzero(self.solid[:, x]).tolist()
            direction = ty
        cells = stripes[line]
        if direction < 0:
            index = bisect_left(cells, at) - 1
            return cells[index] if index >= 0 else self.no_wall
        index = bisect_right(cells, at)
        return cells[index] if index < len(cells) else self.no_wall

    def trace(self, start):
        x, y, dx, dy = start
        wx, wy = x + dy, y - dx
        edges = []
        turns = 0
        while True:
            state = x, y, dx, dy
            escape = self.escapes.get(state)
            if escape is not None:
                break
            edges.append(state)
            if self.occupied(x + dx, y + dy):
                wx, wy = x + dx, y + dy
                dx, dy = -dy, dx
                turns += 1
            elif not self.occupied(wx + dx, wy + dy):
                x, y = wx + dx, wy + dy
                dx, dy = dy, -dx
                turns -= 1
            else:
                x, y, wx, wy = x + dx, y + dy, wx + dx, wy + dy
            if not self.inside(x, y):
                escape = 0
                break
            if (x, y, dx, dy) == start:
                break
            if len(edges) > 4 * self.width * self.height:
                raise AssertionError("directed contour failed to close")
        if escape is not None:
            for offset, edge in enumerate(reversed(edges), 1):
                self.escapes[edge] = escape + offset
            return
        # Cache the farthest transparent position on each ray of the orbit.
        # Every start edge on this orbit shares its winding and perimeter.
        exits = {}
        if turns <= 0:
            for px, py, _, _ in edges:
                for key, value in (((0, py), -px), ((1, py), px), ((2, px), -py), ((3, px), py)):
                    exits[key] = max(value, exits.get(key, value))
        orbit = turns > 0, len(edges), exits
        for edge in edges:
            self.contours[edge] = orbit

    def measure(self, x, y):
        """Return (is_hole, shared steps until result, final hole perimeter)."""
        distances = x, self.width - 1 - x, y, self.height - 1 - y
        ray = min(range(4), key=distances.__getitem__)
        tx, ty = ((-1, 0), (1, 0), (0, -1), (0, 1))[ray]
        dx, dy = -ty, tx
        blocked = self.blocked[y, x]
        steps = 0
        while True:
            wall = self.wall(x, y, tx, ty)
            if wall == self.no_wall:
                return False, steps + (x + 1, self.width - x, y + 1, self.height - y)[ray], 0
            at = x if tx else y
            steps += abs(wall - at)  # Includes the resume iteration that meets the wall.
            if not blocked:
                return False, steps, 0  # One of the three uncharged rays exits.
            x, y = (wall - tx, y) if tx else (x, wall - ty)
            edge = x, y, dx, dy
            if edge not in self.contours and edge not in self.escapes:
                self.trace(edge)
            if edge in self.escapes:
                return False, steps + self.escapes[edge], 0
            hole, perimeter, exits = self.contours[edge]
            steps += perimeter
            if hole:
                return True, steps, perimeter
            advance = exits[ray, y if tx else x] - (x * tx + y * ty)
            if advance <= 0:
                raise AssertionError(f"outer orbit failed to advance from {edge}")
            x += tx * advance
            y += ty * advance


def rim_texels(alpha, rect, candidates, screen=None):
    """Count output fragments by source texel that can enter the shader walk."""
    left, top, width, height, radius_x, radius_y = rect
    x0, x1 = math.floor(left), math.ceil(left + width)
    y0, y1 = math.floor(top), math.ceil(top + height)
    if screen is not None:
        x0, x1 = max(x0, 0), min(x1, screen[0])
        y0, y1 = max(y0, 0), min(y1, screen[1])
    sx, sy = alpha.shape[1] / width, alpha.shape[0] / height
    xs = (np.arange(x0, x1) + 0.5 - left) * sx
    ys = (np.arange(y0, y1) + 0.5 - top) * sy
    xs = xs[(xs >= 0) & (xs < alpha.shape[1])]
    ys = ys[(ys >= 0) & (ys < alpha.shape[0])]
    py, px = np.nonzero(candidates[np.ix_(ys.astype(int), xs.astype(int))])
    if not len(px):
        return Counter()
    x, y = xs[px], ys[py]
    center = sample(alpha, x, y)
    mask = np.zeros(center.shape, dtype=bool)
    for taps, scale in ((16, 1.0), (8, 0.5)):
        for i in range(taps):
            angle = i * math.tau / taps
            mask |= sample(alpha, x + math.cos(angle) * radius_x * sx * scale,
                           y + math.sin(angle) * radius_y * sy * scale) > center
    return Counter(zip(x[mask].astype(int).tolist(), y[mask].astype(int).tolist()))


def gallery_rect(path):
    x, y, width, height, zoom = json.loads(path.read_text())
    return x, y, width, height, 2.0 * zoom, 2.0 * zoom


def inspect_pose(alpha, rect, holes, stats, unit, view, witness):
    solid = alpha > THRESHOLD
    walker = Walks(solid)
    # A direct ray can charge at most this many steps. Report must demonstrate
    # an exterior walk exceeding this bound so skipping those rays is exact.
    stats["direct_ray_bound"] = max(stats["direct_ray_bound"], (min(solid.shape) + 1) // 2)
    for y, x in zip(*np.nonzero(holes)):
        hole, steps, perimeter = walker.measure(int(x), int(y))
        if not hole:
            raise AssertionError(f"walk omitted a hole in {witness} at {(x, y)}")
        if perimeter > stats["hole_perimeter"]:
            stats.update(hole_perimeter=perimeter, hole_unit=unit, hole_view=view, hole_witness=witness)
        stats["hole_steps"] = max(stats["hole_steps"], steps)
    for x, y in rim_texels(alpha, rect, walker.blocked & ~holes):
        hole, steps, _ = walker.measure(x, y)
        if hole:
            raise AssertionError(f"walk classified exterior as a hole in {witness} at {(x, y)}")
        if steps > stats["exterior_walk"]:
            stats.update(exterior_walk=steps, exterior_witness=witness, exterior_texel=[x, y])


def blank_stats():
    return {"hole_perimeter": 0, "hole_steps": 0, "direct_ray_bound": 0, "exterior_walk": 0, "frames": 0}


def scan(input_dir, rest_dir, output):
    stats = blank_stats()
    by_clip = {}
    geometry = {}
    for path in sorted(input_dir.rglob("*.png")):
        is_rest = path.name == "rest.png"
        unit, view = path.parts[-3:-1] if is_rest else path.parts[-4:-2]
        clip = "rest" if is_rest else path.parent.name
        if (unit, view) not in geometry:
            geometry[unit, view] = gallery_rect(rest_dir / unit / view / "size.json")
        alpha = alpha_of(path)
        holes, _ = classify(alpha > THRESHOLD, count_components=False)
        group = by_clip.setdefault((unit, clip), blank_stats())
        inspect_pose(alpha, geometry[unit, view], holes, group, unit, view,
                     str(path.relative_to(input_dir)))
        group["frames"] += 1
    if not by_clip:
        raise SystemExit(f"FEL36 no pose data in {input_dir}")
    for group in by_clip.values():
        for key in ("hole_steps", "direct_ray_bound"):
            stats[key] = max(stats[key], group[key])
        stats["frames"] += group["frames"]
        if group["hole_perimeter"] > stats["hole_perimeter"]:
            stats.update({key: group[key] for key in ("hole_perimeter", "hole_unit", "hole_view", "hole_witness")})
        if group["exterior_walk"] > stats["exterior_walk"]:
            stats.update({key: group[key] for key in ("exterior_walk", "exterior_witness", "exterior_texel")})
    stats["input"] = input_dir.name
    stats["clips"] = [{"unit": unit, "clip": clip, "frames": group["frames"], "hole_steps": group["hole_steps"]}
                      for (unit, clip), group in sorted(by_clip.items())]
    output.write_text(json.dumps(stats, indent=2) + "\n")
    print(f"FEL36 WALK_SCAN {input_dir.name} frames={stats['frames']} "
          f"hole_perimeter={stats['hole_perimeter']} hole_steps={stats['hole_steps']} exterior={stats['exterior_walk']}")


def shader_budget():
    match = re.search(r"const int BODY_HOLE_STEP_BUDGET = (\d+);", SHADER.read_text())
    if match is None:
        raise SystemExit("FEL36 shader budget missing")
    return int(match[1])


def encounter(takes, output):
    budget = shader_budget()
    frames = json.loads(takes.read_text())["walk_frames"]
    hits = []
    dragon_hits = []
    exterior = 0
    for draws in frames:
        counts = Counter()
        for draw in draws:
            alpha = alpha_of(takes.parent / "masks" / draw["image"])
            solid = alpha > THRESHOLD
            assert (min(solid.shape) + 1) // 2 < budget
            walker = Walks(solid)
            for (x, y), fragments in rim_texels(alpha, draw["rect"], walker.blocked, (1920, 1080)).items():
                hole, steps, _ = walker.measure(x, y)
                if not hole:
                    exterior = max(exterior, steps)
                if steps > budget:
                    if hole:
                        raise AssertionError(f"fixture hole exceeds budget: {draw['image']} {(x, y)}")
                    counts[draw["unit"]] += fragments
        hits.append(sum(counts.values()))
        dragon_hits.append(counts["vaeloryx"])
    if len(frames) != 240:
        raise AssertionError("incomplete fixture idle")
    output.write_text(json.dumps({"budget": budget, "all": hits, "vaeloryx": dragon_hits,
                                  "exterior_walk": exterior}, indent=2) + "\n")
    print(f"FEL36 FIXTURE frames={len(frames)} hit_range={min(hits)}..{max(hits)} "
          f"hit_total={sum(hits)} vaeloryx_hit_range={min(dragon_hits)}..{max(dragon_hits)} "
          f"vaeloryx_hit_total={sum(dragon_hits)}")


def report(scans, fixture):
    data = [json.loads(path.read_text()) for path in scans]
    maximum = max(data, key=lambda row: row["hole_perimeter"])
    exterior = max(data, key=lambda row: row["exterior_walk"])
    max_total = max(row["hole_steps"] for row in data)
    budget = 1 << (2 * maximum["hole_perimeter"] - 1).bit_length()
    if exterior["exterior_walk"] <= max(row["direct_ray_bound"] for row in data):
        raise AssertionError("exterior peak must exceed the direct ray bound")
    print(f"FEL36 HOLE_PERIMETER max={maximum['hole_perimeter']} unit={maximum['hole_unit']} view={maximum['hole_view']}")
    print(f"FEL36 HOLE_WALK shared_steps_max={max_total} "
          f"perimeter_witness={maximum['input']}/{maximum['hole_witness']}")
    print(f"FEL36 STEP_BUDGET={budget}")
    if fixture is None:
        print(f"FEL36 EXTERIOR_WALK max={exterior['exterior_walk']} witness={exterior['input']}/{exterior['exterior_witness']}")
        return
    live = json.loads(fixture.read_text())
    print(f"FEL36 EXTERIOR_WALK max={max(exterior['exterior_walk'], live['exterior_walk'])} "
          f"budget_hits_per_frame={max(live['all'])}")
    print(f"FEL36 EXTERIOR_WITNESS corpus={exterior['input']}/{exterior['exterior_witness']} "
          f"texel={exterior['exterior_texel']} fixture_max={live['exterior_walk']}")
    if shader_budget() != budget or live.get("budget") != budget or max_total > budget:
        raise AssertionError(f"shader budget does not match measurement or clips require {max_total}")
    for row in data:
        if row["input"] in ("rest", "drr-rest"):
            continue
        for clip in row["clips"]:
            print(f"FEL36 CLIP {clip['unit']} {clip['clip']} frames={clip['frames']} "
                  f"rim_px_in_holes=0 shared_steps_max={clip['hole_steps']}")


def main():
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="mode", required=True)
    scan_args = commands.add_parser("scan")
    scan_args.add_argument("input", type=Path)
    scan_args.add_argument("rest", type=Path)
    scan_args.add_argument("output", type=Path)
    encounter_args = commands.add_parser("encounter")
    encounter_args.add_argument("takes", type=Path)
    encounter_args.add_argument("output", type=Path)
    report_args = commands.add_parser("report")
    report_args.add_argument("scans", nargs="+", type=Path)
    report_args.add_argument("--fixture", type=Path)
    args = parser.parse_args()
    if args.mode == "scan":
        scan(args.input, args.rest, args.output)
    elif args.mode == "encounter":
        encounter(args.takes, args.output)
    else:
        report(args.scans, args.fixture)


if __name__ == "__main__":
    main()
