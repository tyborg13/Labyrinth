"""Assemble the two MovieWriter takes with audio and first hand-off strips."""
import json
import math
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "fel18"))
from report import CROP_PADDING, FPS, HEIGHT, STRIP_FRAMES, STRIP_ZOOM, WIDTH, ffmpeg  # noqa: E402

ENCODE = ("-c:v", "libx264", "-pix_fmt", "yuv420p", "-movflags", "+faststart")
SIDES = ("release", "branch")


def crop_rect(takes):
    crops = [json.loads((take / "movie.json").read_text())["crop"] for take in takes]
    left = max(0, math.floor(min(x for x, _, _, _ in crops)) - CROP_PADDING)
    top = max(0, math.floor(min(y for _, y, _, _ in crops)) - CROP_PADDING)
    right = min(WIDTH, math.ceil(max(x + w for x, _, w, _ in crops)) + CROP_PADDING)
    bottom = min(HEIGHT, math.ceil(max(y + h for _, y, _, h in crops)) + CROP_PADDING)
    return left, top, right - left, bottom - top


def validate(path, width, audio_count):
    raw = subprocess.check_output([
        "ffprobe", "-v", "error", "-show_streams", "-of", "json", str(path),
    ])
    streams = json.loads(raw)["streams"]
    video = [s for s in streams if s["codec_type"] == "video"]
    audio = [s for s in streams if s["codec_type"] == "audio"]
    if (len(video) != 1 or (video[0]["width"], video[0]["height"], video[0]["avg_frame_rate"])
            != (width, HEIGHT, f"{FPS}/1") or len(audio) != audio_count):
        raise ValueError(f"Unexpected video or audio streams in {path}")


def main(output):
    takes = [output / side for side in SIDES]
    x, y, width, height = crop_rect(takes)
    for side, take in zip(SIDES, takes):
        video = output / f"{side}.mp4"
        ffmpeg("-i", take / "clock.avi", "-map", "0:v:0", "-map", "0:a:0",
               *ENCODE, "-c:a", "aac", "-shortest", video)
        validate(video, WIDTH, 1)
        filters = (f"crop={width}:{height}:{x}:{y}:exact=1,"
                   f"scale=iw*{STRIP_ZOOM}:ih*{STRIP_ZOOM}:flags=neighbor,tile={STRIP_FRAMES}x1")
        ffmpeg("-start_number", 1, "-framerate", FPS, "-i", take / "movie-%02d.png",
               "-vf", filters, "-frames:v", 1, "-update", 1, output / f"{side}-handoff.png")
    comparison = output / "side-by-side.mp4"
    ffmpeg("-i", output / "release.mp4", "-i", output / "branch.mp4",
           "-filter_complex", "[0:v][1:v]hstack=inputs=2:shortest=1[v]",
           "-map", "[v]", "-map", "0:a:0", "-map", "1:a:0",
           "-metadata:s:a:0", "title=Release", "-metadata:s:a:1", "title=Branch",
           *ENCODE, "-c:a", "copy", "-shortest", comparison)
    validate(comparison, WIDTH * 2, 2)
    print(f"FEL24 MOVIE MEDIA PASS {output}")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
