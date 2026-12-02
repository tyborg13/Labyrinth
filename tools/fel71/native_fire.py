#!/usr/bin/env python3
"""Record the Fire entry fixture via the native visual probe runner."""
import json
import os
from pathlib import Path
import re
import subprocess
import sys

HERE = Path(__file__).resolve().parent
WORKTREE = HERE.parents[1]
FPS = 60
HOME_ROOT = Path("/private/tmp/labyrinth-godot-home")
TIMEOUT_SECONDS = 180

sys.path.insert(0, str(WORKTREE / "tools"))
import visual_probe_runner as visual


def main(output: Path, gear: str = "") -> None:
    output.mkdir(parents=True, exist_ok=True)
    movie = output / "fire_raw.avi"
    manifest = output / "fire_visual.json"
    build = visual.build_command

    def movie_command(args, driver, log_file):
        command = build(args, driver, log_file)
        command[1:1] = [
            "--disable-vsync", "--fixed-fps", str(FPS), "--write-movie",
            str(movie), "--resolution", "1920x1080",
        ]
        return command

    visual.build_command = movie_command
    os.environ["LABYRINTH_CEL_LOOK"] = "all"
    godot_args = ["--capture-output", str(output)]
    if gear:
        godot_args.extend(["--gear", gear])
    result = visual.main([
        "tools/fel71/capture_fire.gd", "--project", str(WORKTREE), "--task-id", "fel-71-fire",
        "--no-headless", "--display-driver", "macos", "--audio-driver", "Dummy",
        "--attempts", "1", "--timeout", str(TIMEOUT_SECONDS), "--expect-size", "1920x1080",
        "--proof-contract", str(HERE / "fire-proof.json"), "--result-manifest", str(manifest),
        "--overwrite-result-manifest", "--", *godot_args,
    ])
    if result:
        raise SystemExit(result)
    attempts = json.loads(manifest.read_text())["attempts"]
    log = (HOME_ROOT / attempts[-1]["namespace"] / "godot.log").read_text()
    (output / "fire_capture.log").write_text(log)
    start = marker(log, "START_FRAME", r"\d+")
    end = marker(log, "END_FRAME", r"\d+")
    crop = marker(log, "CROP", r"\d+:\d+:\d+:\d+")
    subprocess.run([
        "ffmpeg", "-y", "-v", "error", "-threads", "2", "-i", str(movie), "-an", "-vf",
        f"trim=start_frame={start}:end_frame={end},setpts=PTS-STARTPTS",
        "-c:v", "libx264", "-crf", "24", "-pix_fmt", "yuv420p", str(output / "fire.mp4"),
    ], check=True)
    (output / "fire_crop.txt").write_text(crop + "\n")
    movie.unlink()


def marker(log: str, name: str, value: str) -> str:
    match = re.search(r"^FEL71 FIRE " + name + "=(" + value + ")$", log, re.MULTILINE)
    if not match:
        raise SystemExit(f"Fire clip lacks {name} marker")
    return match.group(1)


if __name__ == "__main__":
    if len(sys.argv) not in (2, 3):
        raise SystemExit("usage: native_fire.py <out-directory> [slot=item,slot=item]")
    main(Path(sys.argv[1]).resolve(), sys.argv[2] if len(sys.argv) == 3 else "")
