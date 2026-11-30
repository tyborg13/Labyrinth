"""Require matched actors and build left-baseline/right-branch native proof."""
import json
import math
from pathlib import Path
import subprocess
import sys

from PIL import Image

SIZE = (1920, 1080)
CROP_PADDING = 12
FPS = 60
IDLE_FRAMES = 4 * FPS
SIDES = ("base", "branch")


def read(path):
    return json.loads(path.read_text())


def fixture(log):
    rows = [
        json.loads(line.split(" ", 1)[1])
        for line in log.read_text().splitlines()
        if line.startswith("INSPECTION_FIXTURE_RESULT ")
    ]
    if len(rows) != 1 or not rows[0]["ok"] or rows[0]["current_depth"] != 4:
        raise SystemExit("FEL36 missing the certified depth-4 fixture")
    return Path(rows[0]["save_path"]).parent


def stills(out, mode, expected):
    output = out / "comparison"
    output.mkdir(exist_ok=True)
    meta = []
    images = []
    for side in SIDES:
        folder = out / side / mode
        rows = read(folder / "takes.json")
        frames = read(folder / "manifest.json")["images"]
        paths = {Path(frame["path"]).stem.removeprefix("fel36-"): Path(frame["path"]) for frame in frames}
        if set(rows) != expected or set(paths) != expected:
            raise SystemExit(f"FEL36 {side} {mode} missing take(s): {expected - (set(paths) & set(rows))}")
        meta.append(rows)
        images.append(paths)
    for key in sorted(expected):
        captures = [Image.open(paths[key]).convert("RGB") for paths in images]
        if any(image.size != SIZE for image in captures):
            raise SystemExit(f"FEL36 invalid frame dimensions: {key}")
        rects = [rows[key]["bounds"] for rows in meta]
        rect = (
            max(0, math.floor(min(r[0] for r in rects)) - CROP_PADDING),
            max(0, math.floor(min(r[1] for r in rects)) - CROP_PADDING),
            min(SIZE[0], math.ceil(max(r[0] + r[2] for r in rects)) + CROP_PADDING),
            min(SIZE[1], math.ceil(max(r[1] + r[3] for r in rects)) + CROP_PADDING),
        )
        if mode != "gallery":
            full = Image.new("RGB", (2 * SIZE[0], SIZE[1]))
            full.paste(captures[0], (0, 0))
            full.paste(captures[1], (SIZE[0], 0))
            full.save(output / f"{key}-full.png")
        crop = captures[0].crop(rect)
        pair = Image.new("RGB", (2 * crop.width, crop.height))
        pair.paste(crop, (0, 0))
        pair.paste(captures[1].crop(rect), (crop.width, 0))
        if mode == "rest":
            pair.save(output / f"{key}-1x.png")
        pair.resize((pair.width * 3, pair.height * 3), Image.Resampling.NEAREST).save(output / f"{key}-3x.png")
    return meta


def finish(out, roster):
    expected = {row["unit"] + "-" + row["view"] for row in read(roster)}
    stills(out, "gallery", expected)
    stills(out, "rest", {"vaeloryx-rest"})
    idle = stills(out, "idle", {"vaeloryx-idle"})
    command = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-n"]
    filters = []
    for index, side in enumerate(SIDES):
        row = idle[index]["vaeloryx-idle"]
        if row["frames"] != IDLE_FRAMES:
            raise SystemExit(f"FEL36 incomplete {side} idle take")
        times = sorted(row.get("frame_usec", ()))
        if len(times) != IDLE_FRAMES - 1 or times[0] <= 0:
            raise SystemExit(f"FEL36 missing native frame timings for {side}")
        p50 = times[math.ceil(len(times) * 0.50) - 1]
        p99 = times[math.ceil(len(times) * 0.99) - 1]
        print(f"FEL36 NATIVE_FRAME side={side} samples={len(times)} "
              f"p50_ms={p50 / 1000:.3f} p99_ms={p99 / 1000:.3f} max_ms={times[-1] / 1000:.3f}", flush=True)
        start = row["first"]
        command += ["-i", str(out / side / "idle/walk.avi")]
        filters.append(f"[{index}:v]trim=start_frame={start}:end_frame={start + IDLE_FRAMES},setpts=PTS-STARTPTS[{side}]")
    movie = out / "comparison/vaeloryx-idle.mp4"
    subprocess.run(command + [
        "-filter_complex", ";".join(filters + ["[base][branch]hstack=inputs=2:shortest=1"]),
        "-an", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-r", str(FPS), str(movie),
    ], check=True)
    frames = subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=nb_frames",
        "-of", "csv=p=0", str(movie),
    ], text=True).strip()
    if frames != str(IDLE_FRAMES):
        raise SystemExit(f"FEL36 truncated comparison movie: {frames} frames")
    print(f"FEL36 NATIVE gallery_takes={len(expected)} idle_frames={frames} path={out / 'comparison'} PASS")


if __name__ == "__main__":
    if sys.argv[1] == "fixture":
        print(fixture(Path(sys.argv[2])))
    elif sys.argv[1] == "finish":
        finish(Path(sys.argv[2]), Path(sys.argv[3]))
    else:
        raise SystemExit("Specify fixture or finish")
