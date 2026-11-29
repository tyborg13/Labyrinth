#!/usr/bin/env python3
"""Sample floor centres and register the board's top vertex in paired footage."""

import argparse
import bisect
import json
import math
from pathlib import Path
from statistics import median
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "fel20"))
from report import FPS, SIZE

BUILDS = ("release", "branch")
WIDTH, HEIGHT = SIZE
PATCH_RADIUS = 3
FLOOR_LUMA_MIN = 55
MIN_EVENT_SCRIM_EXPOSURE = 0.15
MISS_LINES = 5
VERTEX_SEARCH_PX = 7
VERTEX_EDGE_PX = 5
VERTEX_FLANKS = range(12, 36, 2)
VERTEX_MIN_CONTRAST = 9
MIN_SAMPLED_FRAMES = 10
MIN_SETTLED_TILE_FRACTION = 0.30
SLIDE_TAKES = ("start", "board", "reach_exit", "event_continue")
SLIDE_DISTANCE_TOLERANCE_PX = 2.0
SLIDE_DURATION_TOLERANCE_MS = 50
SLIDE_MODEL_ERROR_PX = 3.0
SLIDE_FIT_MIN_MS = 300
SLIDE_FIT_MAX_MS = 560
SLIDE_FIT_SUBSTEPS_PER_MS = 5
SLIDE_FIT_TAIL_FRAMES = 5

# Round 3 has no geometry export. The stationary Sooted Grotto segment
# has exposed lanes on either side of the objective, actors and pillars.
LEGACY_START_VERTEX_X = 960
LEGACY_START_VERTEX_Y = range(124, 141)
LEGACY_START_HALF_WIDTH = 82
LEGACY_START_QUARTER_WIDTH = 41
LEGACY_START_OPEN_CENTRES = (
    (0, 0), (-1, 1), (1, 1), (-2, 2), (2, 2), (-5, 5), (5, 5),
    (-6, 6), (6, 6), (-5, 7), (5, 7), (-4, 8),
    (-3, 9), (3, 9), (-2, 10), (0, 10), (2, 10), (-1, 11), (1, 11), (0, 12),
)


def video_frames(path):
    track = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
        "stream=width,height,avg_frame_rate", "-of", "json", str(path),
    ], text=True))["streams"][0]
    numerator, denominator = map(int, track["avg_frame_rate"].split("/"))
    if (track["width"], track["height"]) != (WIDTH * 2, HEIGHT) or numerator != FPS * denominator:
        raise ValueError(f"Expected a {WIDTH * 2}x{HEIGHT} paired video at {FPS} fps")
    with subprocess.Popen([
        "ffmpeg", "-v", "error", "-nostdin", "-i", str(path), "-map", "0:v:0",
        "-an", "-pix_fmt", "gray", "-f", "rawvideo", "pipe:1",
    ], stdout=subprocess.PIPE) as decoder:
        size = 2 * WIDTH * HEIGHT
        index = 0
        while pixels := decoder.stdout.read(size):
            if len(pixels) != size:
                raise ValueError(f"Truncated paired frame {index}")
            yield index, memoryview(pixels)
            index += 1
        if decoder.wait():
            raise ValueError(f"Could not decode {path}")


def top_vertex(pixels, side, x, candidates, flanks=(-1, 1)):
    """Register both slopes of the top diamond against the encoded pixels."""
    x = round(x)
    if x < VERTEX_FLANKS[-1] or x + VERTEX_FLANKS[-1] >= WIDTH:
        return None
    column = side * WIDTH + x
    vertex, contrast = None, VERTEX_MIN_CONTRAST - 1
    for y in candidates:
        edges = []
        for sign in flanks:
            deltas = []
            for dx in VERTEX_FLANKS:
                row = y + dx // 2
                if not VERTEX_EDGE_PX <= row < HEIGHT - VERTEX_EDGE_PX:
                    continue
                at = row * WIDTH * 2 + column + sign * dx
                dy = VERTEX_EDGE_PX * WIDTH * 2
                deltas.append(pixels[at + dy] - pixels[at - dy])
            if deltas:
                edges.append(median(deltas))
        if len(edges) == len(flanks) and min(edges) > contrast:
            vertex, contrast = y, min(edges)
    return vertex


def legacy_start(pixels, side, frame, row):
    if not row["legacy_settled_ms"] < frame["ms"] < row["ready_ms"]:
        return {}
    vertex = top_vertex(pixels, side, LEGACY_START_VERTEX_X, LEGACY_START_VERTEX_Y)
    if vertex is None:
        return {}
    centres = [[LEGACY_START_VERTEX_X + x * LEGACY_START_HALF_WIDTH,
                vertex + (y + 1) * LEGACY_START_QUARTER_WIDTH, False]
               for x, y in LEGACY_START_OPEN_CENTRES]
    return {"tiles": centres, "exposure": 1.0}


def floor_at(pixels, side, point, exposure, event_alpha):
    x, y = map(round, point)
    r = PATCH_RADIUS
    if not (r <= x < WIDTH - r and r <= y < HEIGHT - r):
        return None
    if event_alpha:
        # EventView's shader mixes a dimmed screen sample with vignette ink.
        edge = min(1.0, math.hypot(2 * x / WIDTH - 1, 2 * y / HEIGHT - 1) / 0.75)
        exposure *= 1.0 - event_alpha * (1.0 - 0.35 * (0.65 - 0.51 * edge))
        if exposure < MIN_EVENT_SCRIM_EXPOSURE:
            return None
    column = side * WIDTH + x
    patch = []
    for row in range(y - r, y + r + 1):
        start = row * WIDTH * 2 + column - r
        patch.extend(pixels[start:start + 2 * r + 1])
    return median(patch) >= FLOOR_LUMA_MIN * exposure


def index_for(video, build):
    return json.loads((video.parent / build / video.stem / video.stem / "00001.json").read_text())


def cubic_remaining(progress):
    if progress <= 0.0:
        return 1.0
    if progress >= 1.0:
        return 0.0
    if progress < 0.5:
        return 1.0 - 4.0 * progress ** 3
    return 4.0 * (1.0 - progress) ** 3


def fit_slide(samples, start):
    """Fit screen pixels against the first moving frame's process clock."""
    if not samples:
        # A modal-entry take can have no incoming board.
        return 0.0, 0.0, 0.0
    positions = sorted(samples.items())
    target = median([y for _, y in positions[-SLIDE_FIT_TAIL_FRAMES:]])
    if start < 0:
        return 0.0, 0.0, 0.0
    moving = [at for at, y in positions if at >= start and abs(y - target) > SLIDE_DISTANCE_TOLERANCE_PX]
    if len(moving) < 2:
        return 0.0, 0.0, math.inf
    last = moving[-1]
    fitting = [(at - start, y - target) for at, y in positions
               if start <= at <= last + SLIDE_DURATION_TOLERANCE_MS]
    if len(fitting) <= len(moving):
        return 0.0, 0.0, math.inf
    best = (math.inf, 0.0, 0.0)
    for step in range(SLIDE_FIT_MIN_MS * SLIDE_FIT_SUBSTEPS_PER_MS,
                      SLIDE_FIT_MAX_MS * SLIDE_FIT_SUBSTEPS_PER_MS + 1):
        duration = step / SLIDE_FIT_SUBSTEPS_PER_MS
        if abs(start + duration - last) > SLIDE_DURATION_TOLERANCE_MS:
            continue
        weights = [cubic_remaining(at / duration) for at, _ in fitting]
        denominator = sum(weight * weight for weight in weights)
        if not denominator:
            continue
        offset = sum(weight * point[1] for weight, point in zip(weights, fitting)) / denominator
        residual = math.sqrt(sum((offset * weight - point[1]) ** 2
                                 for weight, point in zip(weights, fitting)) / len(fitting))
        if residual < best[0]:
            best = (residual, offset, duration)
    residual, offset, duration = best
    return offset, duration, residual


def register_apex(pixels, side, geometry):
    x, y = geometry["vertex"]
    candidates = range(round(y) - VERTEX_SEARCH_PX, round(y) + VERTEX_SEARCH_PX + 1)
    apex = top_vertex(pixels, side, x, candidates)
    if any(left and right and abs(ey - y) < 1
           for _, ey, left, right in geometry["vertex_probes"]) and apex is not None:
        return apex
    offsets = []
    for ex, ey, left, right in geometry["vertex_probes"]:
        flanks = tuple(sign for sign, enabled in ((-1, left), (1, right)) if enabled)
        edge = top_vertex(pixels, side, ex, range(round(ey) - VERTEX_SEARCH_PX,
                                                 round(ey) + VERTEX_SEARCH_PX + 1), flanks)
        if edge is not None:
            offsets.append(edge - ey)
    return y + median(offsets) if offsets else None


def settled_index(take, row):
    frames = row["frames"]
    if take in ("map_prebattle", "event"):
        # The destination is a modal. Validate the last exposed departing board.
        return max((i for i, frame in enumerate(frames)
                    if frame.get("floor_probe", {}).get("outgoing", False)), default=0)
    phases = ("board_slide", "event_close") if take == "event_continue" else ("board_slide",)
    motion_end = max((i for i, frame in enumerate(frames)
                      if any(phase in frame["cause"] for phase in phases)), default=0)
    if not motion_end:
        motion_end = next((i for i, frame in enumerate(frames) if frame["ms"] >= row["ready_ms"]), len(frames) - 1)
    return next((i for i in range(motion_end, len(frames)) if frames[i].get("floor_probe")), motion_end)


def covered_tile(geometry, x, y, covered):
    rects = geometry.get("occluders")
    if rects is None:
        return covered
    return any(left <= x < left + w and top <= y < top + h for left, top, w, h in rects)


def check(video):
    indices = {build: index_for(video, build) for build in BUILDS}
    legacy = all("floor_probe" not in row["frames"][0] for row in indices.values())
    if legacy and video.stem != "start":
        raise ValueError("This recording needs a per-frame floor index")
    # fel-20 holds each native source image until the next rounded video PTS.
    times = {build: [round(frame["ms"] * FPS / 1000) for frame in row["frames"]]
             for build, row in indices.items()}
    settled = {}
    if legacy:
        for row in indices.values():
            row["legacy_settled_ms"] = max(frame["ms"] for frame in row["frames"] if "board_slide" in frame["cause"])
    else:
        settled = {build: settled_index(video.stem, row) for build, row in indices.items()}

    seen = dict.fromkeys(BUILDS, 0)
    sampled_sources = {build: set() for build in BUILDS}
    transition_sources = {build: set() for build in BUILDS}
    settled_coverage = dict.fromkeys(BUILDS, 0.0)
    misses = {build: [] for build in BUILDS}
    vertices = {build: {} for build in BUILDS}
    for index, paired in video_frames(video):
        for side, build in enumerate(BUILDS):
            source_index = bisect.bisect_right(times[build], index) - 1
            frame = indices[build]["frames"][source_index]
            geometry = legacy_start(paired, side, frame, indices[build]) if legacy else frame["floor_probe"]
            if not geometry:
                continue
            samples = [floor_at(paired, side, (x, y), geometry["exposure"], geometry.get("event_alpha", 0.0))
                       for x, y, covered in geometry["tiles"] if not covered_tile(geometry, x, y, covered)]
            sampled = sum(value is not None for value in samples)
            if not legacy and source_index == settled[build] and geometry["tiles"]:
                settled_coverage[build] = sampled / len(geometry["tiles"])
            if sampled:
                seen[build] += 1
                sampled_sources[build].add(source_index)
                # Index zero is the untouched pre-press image. Its duplicated
                # video frames can never witness the transition.
                if not legacy and 0 < source_index <= settled[build]:
                    transition_sources[build].add(source_index)
                missing = samples.count(False)
                if missing:
                    misses[build].append((index * 1000 / FPS, missing))
            if source_index > 0 and geometry.get("slide") and geometry["vertex"]:
                vertex = register_apex(paired, side, geometry)
                if vertex is not None:
                    vertices[build][frame["motion_ms"]] = vertex

    lines = []
    passed = True
    for build in BUILDS:
        samples = misses[build]
        if legacy:
            # Historical stationary calibration has no transition geometry.
            lines.append(f"FEL27 NATIVE_FLOOR {video.stem} {build} frames={seen[build]} missing={len(samples)}")
            lines.append(f"FEL27 NATIVE_FLOOR {video.stem} {build} VACUOUS transition_frames=0")
            passed = False
        else:
            prefix = f"FEL27 NATIVE_FLOOR {video.stem} {build}"
            transition_count = len(transition_sources[build])
            coverage = (f"frames={seen[build]} transition_frames={transition_count} "
                        f"settled_tiles={settled_coverage[build]:.1%}")
            if (len(sampled_sources[build]) < MIN_SAMPLED_FRAMES or transition_count < MIN_SAMPLED_FRAMES
                    or settled_coverage[build] < MIN_SETTLED_TILE_FRACTION):
                lines.append(f"{prefix} VACUOUS {coverage}")
                passed = False
            else:
                lines.append(f"{prefix} {coverage} missing={len(samples)}")
        passed &= seen[build] > 0 and not samples
        count = min(MISS_LINES, len(samples))
        for sample in range(count):
            at, missing = samples[sample * (len(samples) - 1) // max(1, count - 1)]
            lines.append(f"FEL27 NATIVE_FLOOR_MISS {video.stem} {build} at_ms={at:.0f} tiles={missing}")

    if not legacy and video.stem in SLIDE_TAKES:
        slides = {}
        for build in BUILDS:
            prefix = f"FEL27 NATIVE_SLIDE {video.stem} {build}"
            if not vertices[build]:
                lines.append(f"{prefix} VACUOUS")
                passed = False
                continue
            offset, duration, residual = fit_slide(vertices[build], indices[build]["native_slide_start_ms"])
            if residual > SLIDE_MODEL_ERROR_PX or (video.stem != "event_continue" and duration == 0):
                lines.append(f"{prefix} UNRESOLVED fit_error_px={residual:.1f}")
                passed = False
                continue
            slides[build] = (offset, duration)
            lines.append(f"{prefix} from_px={offset:.1f} to_px=0.0 duration_ms={duration:.0f}")
        if len(slides) == len(BUILDS):
            (left_px, left_ms), (right_px, right_ms) = slides.values()
            same = (abs(left_px - right_px) <= SLIDE_DISTANCE_TOLERANCE_PX
                    and abs(left_ms - right_ms) <= SLIDE_DURATION_TOLERANCE_MS)
            lines.append(f"FEL27 NATIVE_SLIDE_MATCH {video.stem} {'PASS' if same else 'FAIL'}")
            passed &= same
    return lines, passed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("video", type=Path)
    args = parser.parse_args()
    lines, passed = check(args.video)
    print("\n".join(lines))
    return int(not passed)


if __name__ == "__main__":
    raise SystemExit(main())
