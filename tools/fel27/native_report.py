#!/usr/bin/env python3
"""Encode fel-27's renderer spools and report each slow frame."""

import argparse
import json
import math
from pathlib import Path
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "fel20"))
from report import convert_capture


TAKES = ("map_prebattle", "start", "event", "board", "reach_exit", "event_continue")
BUILDS = ("release", "branch")
STRIP_FPS = 20
STRIP_COLUMNS = 6
STRIP_WIDTH = 480
STRIP_HEIGHT = 135
TAIL_MS = 500
SLOW_FACTOR = 4
FFMPEG = ("ffmpeg", "-hide_banner", "-loglevel", "error", "-nostdin", "-y")


def encode(take):
    record = take / "spool/00001/record.json"
    row = json.loads(record.read_text())
    if row["ready_ms"] < 0 or row["frames"][-1]["ms"] - row["ready_ms"] < TAIL_MS:
        raise ValueError(f"{take} did not capture through input-ready + {TAIL_MS} ms")
    # Reuse the census's verified RGBA-to-wall-clock encoder.
    row.update(action=1, id="room.entry", flags=[], reached=True)
    record.write_text(json.dumps(row) + "\n")
    convert_capture(record, take)


def combine(output, take):
    sources = [output / build / take / take / "00001-room.entry.mp4" for build in BUILDS]
    video = output / f"{take}.mp4"
    durations = [float(subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=duration",
        "-of", "default=noprint_wrappers=1:nokey=1", str(source),
    ], text=True)) for source in sources]
    duration = max(durations)
    filters = (
        f"[0:v]setpts=PTS-STARTPTS,tpad=stop_mode=clone:stop_duration={duration}[left];"
        f"[1:v]setpts=PTS-STARTPTS,tpad=stop_mode=clone:stop_duration={duration}[right];"
        "[left][right]hstack=inputs=2[out];"
        "[0:a]asetpts=PTS-STARTPTS,aformat=channel_layouts=mono,apad[release];"
        "[1:a]asetpts=PTS-STARTPTS,aformat=channel_layouts=mono,apad[branch];"
        "[release][branch]amerge=inputs=2[audio]"
    )
    subprocess.run([
        *FFMPEG, "-i", str(sources[0]), "-i", str(sources[1]),
        "-filter_complex", filters, "-map", "[out]", "-map", "[audio]",
        "-t", str(duration), "-c:v", "libx264", "-threads:v", "2",
        "-preset", "fast", "-pix_fmt", "yuv420p", "-c:a", "aac",
        "-movflags", "+faststart", str(video),
    ], check=True)
    frame_count = math.ceil(duration * STRIP_FPS)
    rows = math.ceil(frame_count / STRIP_COLUMNS)
    subprocess.run([
        *FFMPEG, "-i", str(video), "-an", "-vf",
        f"fps={STRIP_FPS},scale={STRIP_WIDTH}:{STRIP_HEIGHT},"
        f"tile={STRIP_COLUMNS}x{rows}:nb_frames={frame_count}:padding=2:margin=2",
        "-frames:v", "1", "-update", "1", str(output / f"{take}-strip.png"),
    ], check=True)
    if take == "board":
        subprocess.run([
            *FFMPEG, "-i", str(video), "-vf", f"setpts={SLOW_FACTOR}*PTS",
            "-af", "atempo=0.5,atempo=0.5", "-c:v", "libx264", "-threads:v", "2",
            "-preset", "fast", "-pix_fmt", "yuv420p", "-c:a", "aac",
            "-movflags", "+faststart", str(output / "board-slow-4x.mp4"),
        ], check=True)


def check_status(line):
    fields = line.split()
    if any(marker in fields for marker in ("VACUOUS", "UNRESOLVED", "FAIL")):
        return "FAIL"
    if fields[1] == "NATIVE_FLOOR_MISS" or any(
            field.startswith("missing=") and field != "missing=0" for field in fields):
        return "FAIL"
    if fields[1] in ("NATIVE_FLOOR", "NATIVE_SLIDE", "NATIVE_SLIDE_MATCH") or fields[-1] == "PASS":
        return "PASS"
    return "—"


def report(output):
    lines = [
        "# fel-27 native room entry", "",
        "Audio is release on the left and branch on the right. Each take starts at the input frame.",
        "Each side runs through input-ready plus 0.5 s, then holds its last frame if needed.",
        "The frame strips sample the paired view at 20 fps in row order.", "",
        "| Take | Build | Ready (ms) | HUD without board | Max moving frame (ms) |",
        "|---|---|---:|---:|---:|",
    ]
    hitches = []
    checks = []
    for take in TAKES:
        paired = {}
        for build in BUILDS:
            row = json.loads((output / build / take / take / "00001.json").read_text())
            paired[build] = row
            lines.append(f"| {take} | {build} | {row['ready_ms']:.1f} | "
                         f"{row['hud_without_board_frames']} | {row['max_moving_frame_ms']:.1f} |")
            for frame in row["hitches"]:
                cpu = ", ".join(map(str, frame.get("cpu", [])))
                hitches.append(f"| {take} | {build} | {frame['ms']:.1f} | {frame['gap_ms']:.1f} | "
                               f"{frame['cause']} | {frame['prior_readback_ms']:.1f} | {cpu} |")
        checks.extend((output / f"{take}-floor.txt").read_text().splitlines())
        if take in ("map_prebattle", "event"):
            key = "prebattle_entry_max_frame_ms"
            before = paired["release"][key]
            after = paired["branch"][key]
            checks.append(f"FEL27 {take} {key} before={before:.1f} after={after:.1f} "
                          f"{'PASS' if 0 < after <= 50 else 'FAIL'}")
        if take == "start":
            for key in ("dip_ms", "max_frame_ms_after_press"):
                checks.append(f"FEL27 start {key} before={paired['release'][key]:.1f} after={paired['branch'][key]:.1f}")
    lines += [
        "", "## Entry checks", "",
        "| Status | Result |", "|---|---|", *(f"| {check_status(line)} | `{line}` |" for line in checks),
        "", "## Every frame over 33 ms", "",
        "Phase and CPU samples show where the frame landed. Readback is part of capture overhead.", "",
        "| Take | Build | At (ms) | Frame (ms) | Phase | Prior readback (ms) | Top CPU samples |",
        "|---|---|---:|---:|---|---:|---|", *hitches, "",
    ]
    (output / "native.md").write_text("\n".join(lines))
    for line in checks:
        print(line)
    print(f"FEL27 NATIVE REPORT {output / 'native.md'}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("encode", "combine", "report"))
    parser.add_argument("directory", type=Path)
    parser.add_argument("take", choices=TAKES, nargs="?")
    args = parser.parse_args()
    if args.command == "encode":
        encode(args.directory)
    elif args.command == "combine":
        if not args.take:
            parser.error("combine requires a take")
        combine(args.directory, args.take)
    else:
        report(args.directory)


if __name__ == "__main__":
    main()
