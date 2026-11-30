#!/usr/bin/env python3
"""Make nearest-neighbor pose strips and synchronized audio/video comparisons."""
import argparse
import json
import math
import subprocess
from pathlib import Path

from PIL import Image, ImageStat

FPS = 60
KEY_POSES = ("preparation", "contact", "recovery", "deepest")
CROP_SCALE = 3
CROP_MARGIN = 12


def read(path):
    return json.loads(path.read_text())


def extract_fixture(log):
    prefix = "INSPECTION_FIXTURE_VERIFIED "
    for line in log.read_text().splitlines():
        if line.startswith(prefix):
            return Path(json.loads(line[len(prefix):])["save_path"]).parent
    raise ValueError("No verified encounter in " + str(log))


def images(directory):
    manifest = read(directory / "manifest.json")
    if not manifest.get("ok"):
        raise ValueError(f"{directory}: native visual contract failed")
    return {Path(row["path"]).name: Path(row["path"]) for row in manifest["images"]}


def crop(path, rect):
    with Image.open(path) as image:
        x, y, w, h = rect
        region = image.crop((max(0, math.floor(x) - CROP_MARGIN), max(0, math.floor(y) - CROP_MARGIN),
                             min(image.width, math.ceil(x+w) + CROP_MARGIN),
                             min(image.height, math.ceil(y+h) + CROP_MARGIN)))
        return region.resize((CROP_SCALE * region.width, CROP_SCALE * region.height),
                             Image.Resampling.NEAREST)


def rest_crop_rect(take):
    x, y, w, h = take["poses"]["preparation"]["rect"]
    proof = take.get("contact_proof")
    if proof is None:
        return x, y, w, h
    xs, ys = zip(*proof["dragon"]["diamond"])
    left, top = min(x, *xs), min(y, *ys)
    return left, top, max(x+w, *xs) - left, max(y+h, *ys) - top


def proof_stills(root, name, sides, takes):
    if name in ("rest_front", "rest_back"):
        still = name
        for side, take in zip(sides, takes):
            source = images(side)[still + ".png"]
            with Image.open(source) as original:
                original.save(side / f"{still}_1x.png")
            crop(source, rest_crop_rect(take)).save(side / f"{still}_3x.png")
    if name.startswith("rest_"):
        return
    rows = []
    for side, take in zip(sides, takes):
        found = images(side)
        cells = [crop(found[take["poses"][pose]["image"]], take["poses"][pose]["rect"])
                 for pose in KEY_POSES]
        rows.append(cells)
    widths = [max(a.width, b.width) for a, b in zip(*rows)]
    heights = [max(cell.height for cell in row) for row in rows]
    sheet = Image.new("RGB", (sum(widths), sum(heights)))
    for y, row in zip((0, heights[0]), rows):
        for i, cell in enumerate(row):
            sheet.paste(cell, (sum(widths[:i]), y))
    sheet.save(root / f"{name}_contact_sheet_3x.png")


def compare_movie(root, name, sides, takes):
    filters, inputs = [], []
    total_frames = max(take["frames"] for take in takes)
    duration = total_frames / FPS
    for i, (side, take) in enumerate(zip(sides, takes)):
        movie = side / "capture.avi"
        streams = json.loads(subprocess.check_output(
            ["ffprobe", "-v", "error", "-show_entries", "stream=codec_type,width,height", "-of", "json", str(movie)]
        ))["streams"]
        if not any(s["codec_type"] == "video" and (s["width"], s["height"]) == (1920, 1080) for s in streams):
            raise ValueError(f"{movie} has no 1920x1080 MovieWriter video track")
        if not any(s["codec_type"] == "audio" for s in streams):
            raise ValueError(f"{movie} has no MovieWriter audio track")
        first, frames = take["first_movie_frame"], take["frames"]
        filters.append(f"[{i}:v]trim=start_frame={first}:end_frame={first + frames},"
                       f"setpts=PTS-STARTPTS,tpad=stop_mode=clone:stop={total_frames - frames}[v{i}]")
        filters.append(f"[{i}:a]atrim=start={first / FPS}:duration={frames / FPS},"
                       f"asetpts=PTS-STARTPTS,apad,atrim=duration={duration},"
                       f"aformat=channel_layouts=mono[a{i}]")
        inputs.extend(("-i", str(movie)))
    filters.extend(("[v0][v1]hstack=inputs=2[v]", "[a0][a1]join=inputs=2:channel_layout=stereo[a]"))
    output = root / f"{name}_release_left_branch_right.mp4"
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", *inputs, "-filter_complex", ";".join(filters),
                    "-map", "[v]", "-map", "[a]", "-c:v", "libx264", "-pix_fmt", "yuv420p",
                    "-c:a", "aac", str(output)], check=True)
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", str(output), "-f", "null", "-"], check=True)
    print("DRR18 FIGHT MOVIE " + str(output))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("take", nargs="?")
    parser.add_argument("--rest-movies", action="store_true")
    parser.add_argument("--fixture-log", action="store_true")
    args = parser.parse_args()
    if args.fixture_log:
        print(extract_fixture(args.output))
        return
    name = args.take
    sides = [args.output / side / name for side in ("release", "branch")]
    takes = [read(side / "take.json") for side in sides]
    for field in ("initial_run_sha256", "combat_state_sha256"):
        values = {take[field] for take in takes}
        if len(values) != 1 or "" in values:
            raise ValueError(f"Release and branch take {name} differs in {field}")
    proof_stills(args.output, name, sides, takes)
    if args.rest_movies or not name.startswith("rest_"):
        compare_movie(args.output, name, sides, takes)


if __name__ == "__main__":
    main()
