#!/usr/bin/env python3
"""Native 1920×1080 contact clips and full-frame Kindle comparison."""
import json
import os
from pathlib import Path
import re
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
HOME_ROOT = Path("/private/tmp/labyrinth-godot-home")
FPS = 60
STRIP_FPS = 20
PRE_CONTACT_FRAMES = 9
POST_CONTACT_FRAMES = 60
CROP_WIDTH, CROP_HEIGHT = 420, 300
FIRE_CROP = (380, 330)
CELL_WIDTH = 300
COLUMNS = 6
ROWS = 4
CLIP_TIMEOUT_SECONDS = 280

FIRE = (
    "--seed", "83", "--biome", "vyraketh",
    "--enemy-types", "cinder_ooze,ash_hound,ember_tick,slag_mortar,ember_hoarder",
    "--enemy-positions", "3:2,2:3,5:3,4:4,6:2", "--player-position", "3:6",
)
ICE = (
    "--seed", "85", "--biome", "iskaldra", "--enemy-types", "hoarfrost_seer",
    "--enemy-positions", "2:6", "--player-position", "4:6", "--enemy-intents", "icefall",
)


def native(project, dest, script, options, env, rounds=False):
    dest.mkdir()
    movie = dest / "raw.avi"
    report = dest / "runner.json"
    wrapper = dest / "movie_godot.sh"
    wrapper.write_text(
        '#!/bin/sh\nexec godot --disable-vsync --fixed-fps '
        f'{FPS} --write-movie "$FEL72_MOVIE" --resolution 1920x1080 "$@"\n'
    )
    wrapper.chmod(0o755)
    result = subprocess.run(
        [
            sys.executable, str(ROOT / "tools/visual_probe_runner.py"), str(HERE / script),
            "--project", str(project), "--task-id", "fel-72-" + dest.name,
            "--no-headless", "--display-driver", "macos", "--audio-driver", "Dummy",
            "--godot", str(wrapper), "--timeout", str(CLIP_TIMEOUT_SECONDS),
            "--expect-size", "1920x1080", "--proof-contract", str(HERE / "proof_contract.json"),
            "--result-manifest", str(report), "--", *options,
        ],
        cwd=ROOT,
        env={**os.environ, **env, "FEL72_MOVIE": str(movie), "LABYRINTH_CEL_LOOK": "all"},
        check=False,
    )
    if not report.exists():
        raise RuntimeError(f"Native runner did not write {report}")
    manifest = json.loads(report.read_text())
    if not manifest["attempts"]:
        raise RuntimeError(f"No native attempt recorded in {report}")
    log_path = HOME_ROOT / manifest["attempts"][-1]["namespace"] / "godot.log"
    log = log_path.read_text()
    (dest / "godot.log").write_text(log)
    if rounds and not movie.exists():
        raise RuntimeError(f"Native movie missing in {dest}. See {report} and {log_path}")
    return movie, log, result.returncode


def ffmpeg(source, dest, *options):
    subprocess.run(
        ["ffmpeg", "-n", "-hide_banner", "-loglevel", "error", "-i", str(source), *options, str(dest)],
        check=True,
    )


def clip(project, dest, kind, recipe, rounds):
    movie, log, rc = native(
        project, dest, "clip.gd", ("--label", "clip", *recipe),
        {
            "LABYRINTH_REAL_FIGHT_CAPTURE_OUTPUT": str(dest),
            "FEL72_CLIP_IMPACT": kind,
            "FEL72_CLIP_ROUNDS": str(rounds),
        },
        rounds=True,
    )
    contact = re.search(r"^FEL72 CLIP CONTACT_FRAME=(\d+) x=(\d+) y=(\d+)$", log, re.M)
    start = re.search(r"^FEL72 CLIP START_FRAME=(\d+)$", log, re.M)
    end = re.search(r"^FEL72 CLIP END_FRAME=(\d+)$", log, re.M)
    if not (contact and start and end):
        raise RuntimeError(f"Missing clip/contact markers in {dest / 'godot.log'}")
    contact_frame, x, y = map(int, contact.groups())
    first, last = int(start[1]), int(end[1])
    left, top = (
        FIRE_CROP if kind == "lob" else
        (min(1920 - CROP_WIDTH, max(0, x - CROP_WIDTH // 2)),
         min(1080 - CROP_HEIGHT, max(0, y - CROP_HEIGHT // 2)))
    )
    step = FPS // STRIP_FPS
    strip_first = contact_frame - PRE_CONTACT_FRAMES
    if strip_first < first or contact_frame + POST_CONTACT_FRAMES >= last:
        raise RuntimeError(f"Movie does not contain the whole contact interval in {dest}")
    ffmpeg(
        movie, dest / "fight.mp4", "-an",
        "-vf", f"trim=start_frame={first}:end_frame={last},setpts=PTS-STARTPTS",
        "-c:v", "libx264", "-crf", "24", "-pix_fmt", "yuv420p",
    )
    ffmpeg(
        movie, dest / "contact_strip.png", "-an", "-vf",
        f"trim=start_frame={strip_first}:end_frame={contact_frame + POST_CONTACT_FRAMES + 1},"
        f"select=not(mod(n\\,{step})),setpts=N/({STRIP_FPS}*TB),"
        f"crop={CROP_WIDTH}:{CROP_HEIGHT}:{left}:{top},scale={CELL_WIDTH}:-1,"
        f"tile={COLUMNS}x{ROWS}",
        "-frames:v", "1",
    )
    movie.unlink()
    print(f"FEL72 {kind} contact {(contact_frame - first) / FPS:.3f}s {dest / 'contact_strip.png'} runner_exit={rc}", flush=True)
    return rc


def hero(project, dest, expected=""):
    movie, log, rc = native(
        project, dest, "check.gd", ("--hero-pixels",),
        {"FEL72_HERO_SHA256": expected, "FEL72_HERO_OUTPUT": str(dest / "hero.png")},
    )
    digest = re.search(r"^FEL72 HERO PIXELS samples=18 sha256=([a-f0-9]+)$", log, re.M)
    if movie.exists():
        movie.unlink()
    if not digest:
        raise RuntimeError(f"Missing the 18 Kindle framebuffer samples in {dest}")
    return digest[1], rc


def main():
    release, output = (Path(arg).resolve() for arg in sys.argv[1:])
    if release == ROOT or not (release / "project.godot").is_file():
        raise SystemExit("Supply a separate release worktree")
    output.mkdir(parents=True, exist_ok=True)
    if any(output.iterdir()):
        raise SystemExit(f"Choose an empty output directory: {output}")
    results = []
    for project, name, kind, recipe, rounds in (
        (release, "release-lob", "lob", FIRE, 3),
        (ROOT, "branch-lob", "lob", FIRE, 3),
        (release, "release-icefall", "icefall", ICE, 2),
        (ROOT, "branch-icefall", "icefall", ICE, 2),
    ):
        try:
            results.append(clip(project, output / name, kind, recipe, rounds))
        except (RuntimeError, subprocess.CalledProcessError) as error:
            print(f"FEL72 {name}: {error}", file=sys.stderr)
            results.append(1)
    expected = ""
    actual = ""
    try:
        expected, earlier = hero(release, output / "release-hero")
        results.append(earlier)
    except RuntimeError as error:
        print(f"FEL72 release-hero: {error}", file=sys.stderr)
        results.append(1)
    try:
        actual, later = hero(ROOT, output / "branch-hero", expected)
        results.append(later)
    except RuntimeError as error:
        print(f"FEL72 branch-hero: {error}", file=sys.stderr)
        results.append(1)
    identical = bool(expected) and expected == actual
    print(f"FEL72 HERO PIXEL COMPARISON: {'PASS' if identical else 'FAIL'} release={expected} branch={actual}")
    return int(any(results) or not identical)


if __name__ == "__main__":
    sys.exit(main())
