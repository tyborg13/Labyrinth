"""Analyze lossless native frames and assemble one timed, audio-muxed fixture reel."""

import csv
import json
import shutil
import subprocess
import sys
import wave
from bisect import bisect_right
from pathlib import Path
from statistics import median

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "fel09"))
from native_report import SIZE, changed_pixels, read_frame, still_intervals

REEL_FPS = 60
PCM_FORMAT = 2  # bytes per signed 16-bit sample from the Godot Master recorder
EXPECTED_FIXTURES = ("02", "05", "07", "11", "12")


def raw_path(folder, index):
    return folder / f"frame{index:08d}.rgb"


def differences(folder, frames):
    """Compare only within takes. Reloading a fixture creates a cut."""
    previous = None
    for frame in frames:
        image = read_frame(folder, frame["index"])
        frame["changed_pixels"] = None if previous is None else changed_pixels(previous, image)
        previous = image


def action_stills(row, frames):
    start, stop = row["first_frame"], row["last_frame"]
    if not 0 <= start < stop < len(frames):
        raise ValueError(f"{row['id']} has an invalid frame range")
    samples = [
        {"ms": max(0.0, (frame["usec"] - row["confirm_usec"]) / 1000),
         "changed_pixels": frame["changed_pixels"]}
        for frame in frames[start:stop + 1]
    ]
    return [
        {"start_ms": left, "end_ms": right, "duration_ms": right - left}
        for left, right in still_intervals(samples)
    ]


def clip_schedule(clip, frames):
    clip_frames = frames[clip["first"]:clip["last"] + 1]
    if not clip_frames:
        raise ValueError("Native clip has no frames")
    stamps = [row["usec"] for row in clip_frames]
    start = stamps[0]
    end = clip["end_usec"]
    if sorted(set(stamps)) != stamps or not start <= stamps[-1] <= end or start == end:
        raise ValueError("Native clip timestamps are out of order")
    count = max(1, round((end - start) * REEL_FPS / 1_000_000))
    indices = [
        clip_frames[bisect_right(stamps, start + tick * 1_000_000 / REEL_FPS) - 1]["index"]
        for tick in range(count)
    ]
    return start, indices


def stitch_audio(folder, clips, schedules, destination):
    format_ = None
    audible = False
    written_samples = 0
    written_frames = 0
    with wave.open(str(destination), "wb") as merged:
        for clip, (start, indices) in zip(clips, schedules):
            with wave.open(str(folder / clip["audio"]), "rb") as take:
                current_format = (take.getnchannels(), take.getsampwidth(), take.getframerate())
                if format_ is None:
                    format_ = current_format
                    merged.setnchannels(format_[0])
                    merged.setsampwidth(format_[1])
                    merged.setframerate(format_[2])
                if current_format != format_ or format_[1] != PCM_FORMAT:
                    raise ValueError("Native takes must use the same PCM audio format")
                channels, width, rate = current_format
                written_frames += len(indices)
                count = round(written_frames * rate / REEL_FPS) - written_samples
                written_samples += count
                offset = max(0, round((start - clip["audio_origin_usec"]) * rate / 1_000_000))
                take.setpos(min(take.getnframes(), offset))
                data = take.readframes(count)
                audible |= any(data)
                merged.writeframesraw(data.ljust(count * channels * width, b"\0"))
    if not audible:
        raise ValueError("Native Master recording was silent")


def encode(folder, schedule, out, audio):
    command = [
        "ffmpeg", "-nostdin", "-v", "error", "-f", "rawvideo", "-pixel_format", "rgb24",
        "-video_size", f"{SIZE[0]}x{SIZE[1]}", "-framerate", str(REEL_FPS), "-i", "pipe:0",
        "-i", str(audio), "-map", "0:v:0", "-map", "1:a:0", "-c:v", "libx264",
        "-pix_fmt", "yuv420p", "-c:a", "aac", "-movflags", "+faststart", str(out),
    ]
    with subprocess.Popen(command, stdin=subprocess.PIPE) as process:
        last = None
        for index in schedule:
            if index != last:
                data = raw_path(folder, index).read_bytes()
                if len(data) != SIZE[0] * SIZE[1] * 3:
                    raise ValueError(f"Truncated RGB frame {index}")
                last = index
            process.stdin.write(data)
        process.stdin.close()
        if process.wait() != 0:
            raise subprocess.CalledProcessError(process.returncode, command)
    probe = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "stream=codec_type,width,height",
         "-of", "json", str(out)],
        check=True, capture_output=True, text=True,
    )
    streams = json.loads(probe.stdout)["streams"]
    if len(streams) != 2 or streams[0] != {"codec_type": "video", "width": SIZE[0], "height": SIZE[1]} or streams[1] != {"codec_type": "audio"}:
        raise ValueError("MP4 must contain a 1920×1080 video stream and an audio stream")


def analyze_fixture(folder):
    doc = json.loads((folder / "timeline.json").read_text())
    if doc["mode"] != "native" or doc["ui_scale"] != 1.0 or doc["cel_look"] != "all" or len(doc["fixtures"]) != 1:
        raise ValueError("Expected one native 100% UI and cel-look-all fixture document")
    fixture = doc["fixtures"][0]
    if folder.name != fixture["fixture"]:
        raise ValueError("Capture directory does not match the fixture id")
    frames, clips = fixture["frames"], fixture["clips"]
    rgb = folder / "rgb"
    schedules = [clip_schedule(clip, frames) for clip in clips]
    if [index for clip in clips for index in range(clip["first"], clip["last"] + 1)] != list(range(len(frames))):
        raise ValueError("RGB frame ranges must cover all frames without overlap")
    reel_offsets = {}
    reel_frames = 0
    frame_gaps = []
    for clip, (clip_start, indices) in zip(clips, schedules):
        take = frames[clip["first"]:clip["last"] + 1]
        differences(rgb, take)
        frame_gaps.extend((right["usec"] - left["usec"]) / 1000 for left, right in zip(take, take[1:]))
        for index in range(clip["first"], clip["last"] + 1):
            reel_offsets[index] = (clip_start, reel_frames)
        reel_frames += len(indices)

    with (folder / "frame-diffs.csv").open("w", newline="") as target:
        writer = csv.DictWriter(target, fieldnames=["index", "usec", "readback_ms", "changed_pixels"])
        writer.writeheader()
        writer.writerows(frames)
    lines = []
    for row in fixture["actions"]:
        clip_start, preceding_frames = reel_offsets[row["first_frame"]]
        if reel_offsets[row["last_frame"]] != (clip_start, preceding_frames):
            raise ValueError(f"{row['id']} crosses a fixture cut")
        feedback, contact = row["feedback_frame"], row["contact_frame"]
        if any(not row["first_frame"] < index <= row["last_frame"] for index in (feedback, contact)):
            raise ValueError(f"{row['id']} is missing a capture frame for feedback or contact")
        if frames[feedback]["changed_pixels"] == 0:
            raise ValueError(f"{row['id']} submitted feedback without a changed pixel on its witness frame")
        row["reel_ms"] = preceding_frames * 1000 / REEL_FPS + (row["confirm_usec"] - clip_start) / 1000
        row["still_runs"] = action_stills(row, frames)
        if row["still_runs"]:
            row["flags"].append("still run")
        for run in row["still_runs"]:
            lines.append(
                f"FEL19 STILL fixture={fixture['fixture']} action={row['id']} "
                f"start_ms={run['start_ms']:.1f} end_ms={run['end_ms']:.1f} "
                f"duration_ms={run['duration_ms']:.1f}"
            )
    (folder / "still-runs.txt").write_text("\n".join(lines or ["No still run reached 150 ms."]) + "\n")
    for line in lines:
        print(line)
    audio = folder / "master.wav"
    stitch_audio(folder, clips, schedules, audio)
    out = folder / f"{fixture['fixture']}.mp4"
    encode(rgb, (index for _, take in schedules for index in take), out, audio)
    fixture["capture"] = {
        "video": out.name, "frames": len(frames), "median_readback_ms": median(frame["readback_ms"] for frame in frames),
        "median_frame_ms": median(frame_gaps), "max_frame_ms": max(frame_gaps),
    }
    del fixture["frames"], fixture["clips"]
    (folder / "metrics.json").write_text(json.dumps(fixture, indent=2) + "\n")
    shutil.rmtree(rgb)
    for clip in clips:
        (folder / clip["audio"]).unlink()
    audio.unlink()
    print(f"FEL19 CAPTURE PASS fixture={fixture['fixture']} frames={len(frames)} still_runs={len(lines)} mp4={out}")
