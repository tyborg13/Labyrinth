#!/usr/bin/env python3
"""Verify the reward-to-prompt exposure in the Movie Maker recording."""

import argparse
import json
from pathlib import Path
import subprocess

MAX_LUMA_RISE = 1.0
MAX_HUD_STEP_SHARE = 0.30
STRIP_FPS = 8
THUMB_WIDTH = 480
THUMB_HEIGHT = 270


def ffmpeg(recording, video_filter, *output_args):
    return subprocess.run(
        ["ffmpeg", "-nostdin", "-v", "error", "-i", str(recording),
         "-an", "-vf", video_filter, *output_args],
        check=True, stdout=subprocess.PIPE,
    ).stdout


def measure_luma(recording, trim, count, width, height, panel, hud):
    frames = ffmpeg(recording, f"{trim},format=gray", "-f", "rawvideo", "pipe:1")
    stride = width * height
    if len(frames) != count * stride:
        raise ValueError("recording did not contain every annotated full-size frame")

    x, y, panel_width, panel_height = panel
    right = x + panel_width
    bottom = y + panel_height
    pixel_count = stride - panel_width * panel_height
    hud_x, hud_y, hud_width, hud_height = hud
    hud_right = hud_x + hud_width
    hud_pixel_count = hud_width * hud_height
    pixels = memoryview(frames)
    means = []
    hud_means = []
    for offset in range(0, len(frames), stride):
        frame = pixels[offset:offset + stride]
        outside = sum(frame[:y * width]) + sum(frame[bottom * width:])
        for row in range(y * width, bottom * width, width):
            outside += sum(frame[row:row + x]) + sum(frame[row + right:row + width])
        means.append(outside / pixel_count)
        hud_luma = sum(
            sum(frame[row + hud_x:row + hud_right])
            for row in range(hud_y * width, (hud_y + hud_height) * width, width)
        )
        hud_means.append(hud_luma / hud_pixel_count)
    return means, hud_means


def hud_step_share(means):
    total_drop = means[0] - means[-1]
    if total_drop <= 0.0:
        return float("inf")
    return max(previous - current for previous, current in zip(means, means[1:])) / total_drop


def write_strip(recording, trim, frame_count, fps, output):
    indices = list(dict.fromkeys(
        round(sample * fps / STRIP_FPS)
        for sample in range(1 + (frame_count * STRIP_FPS) // fps)
        if round(sample * fps / STRIP_FPS) < frame_count
    ))
    selection = "+".join(f"eq(n\\,{index})" for index in indices)
    ffmpeg(
        recording,
        f"{trim},select={selection},scale={THUMB_WIDTH}:{THUMB_HEIGHT},tile={len(indices)}x1",
        "-frames:v", "1", "-update", "1", "-y", str(output),
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("recording", type=Path)
    parser.add_argument("frame_bounds", type=Path)
    args = parser.parse_args()
    bounds = json.loads(args.frame_bounds.read_text(encoding="utf-8"))
    start, first, end = (int(bounds[key]) for key in (
        "last_reward_frame", "first_prompt_frame", "input_live_frame"))
    width, height, fps = (int(bounds[key]) for key in ("width", "height", "fps"))
    panel = [int(value) for value in bounds["panel_rect"]]
    x, y, panel_width, panel_height = panel
    hud = [int(value) for value in bounds["hud_rect"]]
    hud_x, hud_y, hud_width, hud_height = hud
    if not (0 <= start and first == start + 1 < end and fps >= STRIP_FPS
            and 0 <= x < x + panel_width <= width and 0 <= y < y + panel_height <= height
            and panel_width * panel_height < width * height
            and 0 <= hud_x < hud_x + hud_width <= width
            and 0 <= hud_y < hud_y + hud_height <= height):
        raise ValueError("invalid reward handoff frame range, panel bounds or HUD bounds")

    frame_count = end - start + 1
    trim = f"trim=start_frame={start}:end_frame={end + 1},setpts=PTS-STARTPTS"
    means, hud_means = measure_luma(args.recording, trim, frame_count, width, height, panel, hud)
    # Compare with the darkest prior frame, so a gradual flash cannot pass
    # by splitting the rise over several frames.
    darkest = means[0]
    max_rise = 0.0
    for mean in means:
        max_rise = max(max_rise, mean - darkest)
        darkest = min(darkest, mean)
    strip = args.frame_bounds.with_name("handoff_reward_strip.png")
    write_strip(args.recording, trim, frame_count, fps, strip)
    print(strip)
    passed = max_rise <= MAX_LUMA_RISE
    print(f"FIM03 HANDOFF LUMA max_rise={max_rise:.3f} {'PASS' if passed else 'FAIL'}")
    step_share = hud_step_share(hud_means)
    hud_passed = step_share <= MAX_HUD_STEP_SHARE
    print(f"FIM04 HUD_LUMA max_step_share={step_share:.3f} {'PASS' if hud_passed else 'FAIL'}")
    return 0 if passed and hud_passed else 1


if __name__ == "__main__":
    raise SystemExit(main())
