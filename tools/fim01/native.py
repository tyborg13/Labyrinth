#!/usr/bin/env python3
"""Capture the production journey and matched current/release heading fixtures."""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys

from headless import BASELINE

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from tools.demo_clips import media

SIZE = (1920, 1080)
FPS = 30
RENDER_TIMEOUT_SECONDS = 900
STARTUP_TIMEOUT_SECONDS = 60
SHEET_COLUMNS = 4
SHEET_GAP_PX = 8
COMMIT_PREDECESSORS = {"finish_first_card": "select_first_target", "finish_kill_card": "select_kill_target"}
COMPARISONS = ("select_player", "turn_clock", "complete")


def git(project, *args):
    return subprocess.check_output(["git", "-C", str(project), *args], text=True).strip()


def release_project(project):
    override = os.environ.get("FIM01_RELEASE_WORKTREE")
    if override:
        release = Path(override).expanduser().resolve()
    else:
        worktrees = git(project, "worktree", "list", "--porcelain").split("\n\n")
        release = next((Path(stanza.splitlines()[0].removeprefix("worktree "))
                        for stanza in worktrees if f"HEAD {BASELINE}" in stanza.splitlines()), None)
    if not release or git(release, "rev-parse", "HEAD") != BASELINE:
        raise ValueError(f"Set FIM01_RELEASE_WORKTREE to a checkout of {BASELINE}.")
    subprocess.run(["git", "-C", str(release), "diff", "--quiet", BASELINE, "--"], check=True)
    return release


def probe(project, unit, output, name, script, environment, *options, script_args=()):
    output.mkdir()
    subprocess.run(
        [sys.executable, "-B", str(project / "tools/visual_probe_runner.py"),
         str(unit / script), "--project", str(project), "--task-id", "fim-01",
         "--no-headless", "--display-driver", "macos", "--expect-size", "1920x1080",
         "--timeout", str(RENDER_TIMEOUT_SECONDS), "--startup-timeout", str(STARTUP_TIMEOUT_SECONDS),
         "--proof-contract", str(unit / f"{name}-proof.json"),
         "--result-manifest", str(output / "manifest.json"), *options,
         "--", f"--out={output}", *script_args],
        cwd=project, env=environment, check=True,
    )


def encode(raw, destination, receipt):
    start = receipt["start_frame"]
    end = receipt["end_frame"]
    if not 0 <= start < end:
        raise ValueError("Missing main-menu or completion frame for the take")
    samples = media.AUDIO_RATE // FPS
    graph = (
        f"[0:v]trim=start_frame={start}:end_frame={end},setpts=PTS-STARTPTS[v];"
        f"[0:a]atrim=start_sample={start * samples}:end_sample={end * samples},asetpts=PTS-STARTPTS[a]"
    )
    media.ffmpeg(["-i", raw, "-filter_complex", graph, "-map", "[v]", "-map", "[a]",
                  "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-pix_fmt", "yuv420p",
                  "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", destination])
    streams = {row["codec_type"]: row for row in media.probe(destination)["streams"]}
    video, audio = streams["video"], streams["audio"]
    if ((video["width"], video["height"]) != SIZE or video["avg_frame_rate"] != f"{FPS}/1"
            or int(video["nb_read_frames"]) != end - start
            or int(audio["sample_rate"]) != media.AUDIO_RATE or audio["channels"] != 2
            or abs(float(audio["duration"]) - (end - start) / FPS) > 2 / FPS):
        raise ValueError("Movie does not have the expected frame count, geometry, or audio timing")
    volume = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(destination), "-map", "0:a:0",
                             "-af", "volumedetect", "-f", "null", "-"],
                            check=True, capture_output=True, text=True)
    peak = re.search(r"max_volume:\s+(-?[\d.]+) dB", volume.stderr)
    if not peak or float(peak[1]) <= -90:
        raise ValueError("Recorded game mix is silent")
    print(f"FIM01 MOVIE PASS frames={end - start} size=1920x1080 fps={FPS} audio=stereo")


def contact_sheet(unit, output):
    route = output / "route"
    headings = output / "headings"
    receipt = json.loads((route / "route.json").read_text())
    live = receipt["stills"]
    geometry = json.loads((headings / "rects.json").read_text()) | receipt["card_rects"]
    phases = [name.removeprefix("phase-") for name in sorted(live, key=live.get) if name.startswith("phase-")]
    for phase, preceding in COMMIT_PREDECESSORS.items():
        if phase not in phases:
            phases.insert(phases.index(preceding) + 1, phase)
    required = json.loads((unit / "route-proof.json").read_text())["required_images"]
    expected = {Path(row["pattern"]).stem.removeprefix("phase-") for row in required
                if row["pattern"].startswith("phase-")} | set(COMMIT_PREDECESSORS)
    if set(phases) != expected or len(phases) != len(expected):
        raise ValueError(f"Expected {len(expected)} distinct voiced cards, got {len(phases)}")
    ordered = output / "voiced-cards"
    ordered.mkdir()
    inputs, filters, positions = [], [], []
    width = max(geometry[phase][2] for phase in phases) + SHEET_GAP_PX
    height = max(geometry[phase][3] for phase in phases) + SHEET_GAP_PX
    for index, phase in enumerate(phases):
        source = route / f"phase-{phase}.png" if f"phase-{phase}" in live else headings / f"studio-{phase}.png"
        still = ordered / f"{index + 1:02d}-{phase}.png"
        x, y, card_width, card_height = geometry[phase]
        if x < 0 or y < 0 or x + card_width > SIZE[0] or y + card_height > SIZE[1]:
            raise ValueError(f"Card outside the source image: {phase}")
        media.ffmpeg(["-i", source, "-vf", f"crop={card_width}:{card_height}:{x}:{y}:exact=1",
                      "-frames:v", "1", "-update", "1", still])
        inputs.extend(["-i", still])
        filters.append(f"[{index}:v]pad={width}:{height}[v{index}]")
        row, column = divmod(index, SHEET_COLUMNS)
        positions.append(f"{column * width}_{row * height}")
    stack = "".join(f"[v{index}]" for index in range(len(phases)))
    stack += f"xstack=inputs={len(phases)}:layout={'|'.join(positions)}"
    media.ffmpeg([*inputs, "-filter_complex", ";".join([*filters, stack]),
                  "-frames:v", "1", "-update", "1", output / "contact-sheet.png"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("worktree", type=Path)
    parser.add_argument("out_dir", type=Path)
    args = parser.parse_args()
    project = args.worktree.resolve()
    unit = project / "tools/fim01"
    output = args.out_dir.resolve()
    release = release_project(project)
    output.mkdir(parents=True, exist_ok=True)
    if any(output.iterdir()):
        raise ValueError("Use an empty capture directory.")
    environment = dict(os.environ, LABYRINTH_CEL_LOOK="all", LABYRINTH_PROBE_WINDOW="1")
    for key in ("LABYRINTH_TELEMETRY_ENDPOINT", "LABYRINTH_TELEMETRY_TOKEN", "LABYRINTH_DEMO"):
        environment.pop(key, None)
    raw = output / "route" / "movie.avi"
    probe(project, unit, output / "route", "route", "native_route.gd",
          dict(environment, FIM01_MOVIE_PATH=str(raw)), "--godot", str(unit / "movie_godot.sh"))
    receipt = json.loads((output / "route" / "route.json").read_text())
    encode(raw, output / "first-meeting-and-tutorial.mp4", receipt)
    probe(project, unit, output / "returning", "returning", "native_route.gd",
          environment, "--audio-driver", "Dummy",
          script_args=(f"--previous-user-dir={receipt['user_dir']}",))
    probe(project, unit, output / "headings", "heading", "heading_probe.gd",
          environment, "--audio-driver", "Dummy", script_args=("--shots=current",))
    probe(release, unit, output / "release", "release", "heading_probe.gd",
          environment, "--audio-driver", "Dummy", script_args=("--shots=release",))
    for folder in ("headings", "release"):
        for phase in COMPARISONS:
            if not (output / folder / f"heading-{phase}-3x.png").is_file():
                raise ValueError(f"Missing 3x heading crop for {folder}/{phase}")
    contact_sheet(unit, output)
    print(f"FIM01 NATIVE PASS output={output}")


if __name__ == "__main__":
    try:
        main()
    except (KeyError, OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        sys.exit(f"FIM01 NATIVE FAIL: {error}")
