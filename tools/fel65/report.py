#!/usr/bin/env python3
"""Assemble fel-65 proof and report real-time frame wall times."""

import argparse
import json
import math
from pathlib import Path

NATIVE_SIZE = (1920, 1080)
CROP_SCALE = 3
STRIP_COLUMNS = 6
CASES = (
    "gear_enemy", "item_enemy", "embers_enemy", "pickup_pillar", "crate_enemy",
    "crate_pillar", "pickup_umbra", "trap_enemy", "crate_dead", "death_site_enemy",
    "trap_pillar", "crate_destroying",
)
WALKS = ("item_enemy", "crate_enemy")
WALK_FRAMES = 128
CAPTURE_STRIDE = 4
PERF_REPEATS = 8
ORDERS = ("AB", "BA", "AB")


def capture(root):
    from PIL import Image

    arms = [root / arm for arm in ("release", "branch")]
    crops = [json.loads((arm / "rects.json").read_text()) for arm in arms]
    for case in CASES:
        name = f"{case}.png"
        rendered, cropped = capture_pair(Image, arms, crops, name)
        rendered.save(root / f"{case}-pair.png")
        cropped.save(root / f"{case}-pair-3x.png")

    for case in WALKS:
        frame_names = [f"{case}-walk-{frame:03}.png" for frame in range(0, WALK_FRAMES, CAPTURE_STRIDE)]
        # Use one screen-space region through the entire walk to hold the
        # board stationary in the strip while the pickup bobs.
        region = crop_union(crops, frame_names)
        panels = [capture_pair(Image, arms, crops, name, region)[1] for name in frame_names]
        width, height = panels[0].size
        columns = min(len(panels), STRIP_COLUMNS)
        strip = Image.new("RGB", (columns * width, math.ceil(len(panels) / columns) * height))
        for index, panel in enumerate(panels):
            strip.paste(panel, (index % columns * width, index // columns * height))
        strip.save(root / f"{case}-motion-strip.png")
    print(f"FEL65 CAPTURE cases={len(CASES)} motion_strips={len(WALKS)} output={root}")


def crop_union(crops, names):
    rows = [crop[name] for crop in crops for name in names]
    for x, y, width, height in rows:
        if not (width > 0 and height > 0 and 0 <= x < x + width <= NATIVE_SIZE[0]
                and 0 <= y < y + height <= NATIVE_SIZE[1]):
            raise ValueError(f"Subject crop is missing or out of frame: {(x, y, width, height)}")
    return (min(x for x, _, _, _ in rows), min(y for _, y, _, _ in rows),
            max(x + w for x, _, w, _ in rows), max(y + h for _, y, _, h in rows))


def capture_pair(image_module, arms, crops, name, region=None):
    if region is None:
        region = crop_union(crops, [name])
    still = image_module.new("RGB", (2 * NATIVE_SIZE[0], NATIVE_SIZE[1]))
    width, height = region[2] - region[0], region[3] - region[1]
    zoomed = image_module.new("RGB", (2 * width * CROP_SCALE, height * CROP_SCALE))
    for index, arm in enumerate(arms):
        with image_module.open(arm / name) as image:
            if image.size != NATIVE_SIZE:
                raise ValueError(f"Invalid resolution: {arm / name}")
            still.paste(image, (index * NATIVE_SIZE[0], 0))
            panel = image.crop(region).resize((width * CROP_SCALE, height * CROP_SCALE),
                                             image_module.Resampling.NEAREST)
            zoomed.paste(panel, (index * panel.width, 0))
    return still, zoomed


def frame_metrics(samples):
    values = sorted(samples)
    if not values or any(not math.isfinite(value) or value <= 0 for value in values):
        raise ValueError("Invalid frame samples")
    return tuple(values[math.ceil(fraction * len(values)) - 1] for fraction in (0.5, 0.99, 0.999, 1.0))


def format_metrics(values):
    return " ".join(f"{name}={value:.3f}" for name, value in zip(("p50", "p99", "p99.9", "max"), values))


def perf(root):
    frames_per_case = WALK_FRAMES * PERF_REPEATS
    for pair, order in enumerate(ORDERS, 1):
        arms = {}
        for arm in ("release", "branch"):
            samples = json.loads((root / f"{pair}-{arm}" / "frame_ms.json").read_text())
            if set(samples) != set(WALKS) or any(len(samples[case]) != frames_per_case for case in WALKS):
                raise ValueError(f"Incomplete timings in pair {pair} {arm}")
            arms[arm] = frame_metrics([value for case in WALKS for value in samples[case]])
            for case in WALKS:
                print(f"FEL65 PERF pair={pair} order={order} arm={arm} case={case} "
                      f"frames={len(samples[case])} ms {format_metrics(frame_metrics(samples[case]))}")
            print(f"FEL65 PERF pair={pair} order={order} arm={arm} case=all "
                  f"frames={frames_per_case * len(WALKS)} ms {format_metrics(arms[arm])}")
        delta = tuple(branch - release for release, branch in zip(arms["release"], arms["branch"]))
        print(f"FEL65 PERF pair={pair} order={order} branch_delta_ms {format_metrics(delta)}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("capture", "perf"))
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    (capture if args.mode == "capture" else perf)(args.output)
