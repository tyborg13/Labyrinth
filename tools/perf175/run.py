#!/usr/bin/env python3
"""Run the same perf-175 probe against either imported worktree."""

import argparse
from contextlib import contextmanager, nullcontext
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "perf173"))
from metal_bundle import godot_bundle

HERE = Path(__file__).resolve().parent
SIZE = "1920x1080"
CAPTURE_FPS = 60
CAPTURE_TIMEOUT_SECONDS = 120
MANAGER = "board_occlusion_silhouettes.gd"
LEDGER = 'preload("res://tools/perf175/ledger.gd")'
METHODS = {
    "sync_coverage", "_fill_sources", "_build_fill_atlas", "_sync_edge_atlas",
    "_pack_atlas", "_procedural_mask", "_sync_content", "_sync_hidden_mask",
    "_collect_sources", "_sync_rims", "_sync_unit_attacks", "_fill_texture_image",
    "_refresh_door_atlases", "_update_atlas_region", "_edge_pixels",
}
REQUIRED_METHODS = {"_fill_sources", "_build_fill_atlas", "_pack_atlas"}


def instrument(source):
    """Instrument the disposable copy and preserve original file/line numbers."""
    result = []
    seen = set()
    for number, line in enumerate(source.splitlines(keepends=True), 1):
        site = json.dumps(f"scripts/{MANAGER}:{number}")
        match = re.match(r"^(?:static )?func (\w+)\(.*\) -> .*:$", line.rstrip())
        if match and match[1] in METHODS:
            name = match[1]
            seen.add(name)
            result.append(line)
            result.append(f"\tvar _perf175_scope := {LEDGER}.begin({json.dumps(name)}, {site})\n")
            if name == "_build_fill_atlas":
                result.append(f"\t{LEDGER}.note_build(_fill_room, assets)\n")
            continue
        if "ImageTexture.create_from_image(" in line:
            line, count = re.subn(
                r"ImageTexture\.create_from_image\((\w+)\)",
                rf"{LEDGER}.upload(\1, {site})", line,
            )
            if count != 1:
                raise ValueError(f"Unexpected ImageTexture call at {site}")
        if line.strip() == "_build_fill_atlas(assets)":
            indent = line[:len(line) - len(line.lstrip())]
            result.append(f"{indent}{LEDGER}.note_trigger(_fill_room, board.presentation, {site})\n")
        result.append(line)
    if missing := REQUIRED_METHODS - seen:
        raise ValueError(f"Missing instrumented methods: {sorted(missing)}")
    return "".join(result)


def link(source, target):
    target.symlink_to(source, target_is_directory=source.is_dir())


@contextmanager
def overlay(project, capture):
    cache = project / ".godot"
    if not (cache / "imported").is_dir():
        raise ValueError(f"Prepared imports required in {cache}")
    with tempfile.TemporaryDirectory(prefix="perf175-", dir=HERE.parents[1] / ".godot") as directory:
        scratch = Path(directory)
        for source in project.iterdir():
            if source.name.startswith(".") or source.name in {"scripts", "tools", "override.cfg"}:
                continue
            if source.name == "project.godot":
                shutil.copyfile(source, scratch / source.name)
            else:
                link(source, scratch / source.name)
        (scratch / ".godot").mkdir()
        for name in ("global_script_class_cache.cfg", "imported", "uid_cache.bin", "extension_list.cfg"):
            link(cache / name, scratch / ".godot" / name)
        (scratch / "scripts").mkdir()
        manager = project / "scripts" / MANAGER
        for source in manager.parent.iterdir():
            target = scratch / "scripts" / source.name
            if source == manager and not capture:
                target.write_text(instrument(source.read_text()))
            elif source.name == "presentation_clock.gd" and capture:
                # Keep visual timestamps identical at matched fixed-rate frames.
                content = source.read_text()
                old = "return ticks_usec(scaled) / 1000"
                clock_fallback = "if not Engine.get_write_movie_path().is_empty() else 0"
                if content.count(old) != 1 or content.count(clock_fallback) != 1:
                    raise ValueError("Presentation clock changed")
                content = content.replace(clock_fallback, f"if not Engine.get_write_movie_path().is_empty() else {CAPTURE_FPS}")
                clock = 'preload("res://tools/perf173/capture_clock.gd")'
                target.write_text(content.replace(old, f"return {clock}.visual_msec(ticks_usec(scaled) / 1000)"))
            else:
                link(source, target)
        (scratch / "tools").mkdir()
        for source in (project / "tools").iterdir():
            if source.name != HERE.name:
                link(source, scratch / "tools" / source.name)
        link(HERE, scratch / "tools" / HERE.name)
        yield scratch


def run(args, case):
    output = args.output / case
    output.mkdir(parents=True, exist_ok=False)
    env = dict(os.environ, LABYRINTH_DISABLE_STEAM="1", LABYRINTH_CEL_LOOK="all",
               LABYRINTH_GROUND_FX="pixel", LABYRINTH_PROBE_WINDOW="1",
               PYTHONDONTWRITEBYTECODE="1")
    capture = args.mode != "trace"
    native = args.native or args.mode == "capture"
    renderer = ["--display-driver", "macos", "--audio-driver", "Dummy",
                "--rendering-method", "mobile", "--rendering-driver", "metal"]
    probe = [f"--output={output}", f"--case={case}", f"--mode={args.mode}"]
    if args.reduced_motion:
        probe.append("--reduced-motion")
    bundle = godot_bundle(output, f"perf175-{args.arm}-{case}") if args.fresh_metal_bundle else nullcontext(("godot", ""))
    with bundle as (binary, bundle_id), overlay(args.project, capture) as scratch:
        env["PERF175_BUNDLE"] = bundle_id
        env["PERF175_SOURCE_SHA256"] = hashlib.sha256((args.project / "scripts" / MANAGER).read_bytes()).hexdigest()
        script = str(scratch / "tools/perf175/probe.gd")
        if args.mode == "capture":
            wrapper = scratch / "fixed-godot"
            wrapper.write_text(f'#!/bin/sh\nexec godot --fixed-fps {CAPTURE_FPS} "$@"\n')
            wrapper.chmod(0o755)
            command = [
                sys.executable, str(args.project / "tools/visual_probe_runner.py"), script,
                "--project", str(scratch), "--godot", str(wrapper), "--task-id", "perf-175",
                "--no-headless", *renderer, "--timeout", str(CAPTURE_TIMEOUT_SECONDS), "--expect-size", SIZE,
                "--proof-contract", str(HERE / "capture_contract.json"), "--result-manifest",
                str(output / "capture-result.json"), "--", *probe,
            ]
        else:
            display = ["--windowed", *renderer] if native else ["--headless"]
            fixed = ["--fixed-fps", str(CAPTURE_FPS)] if capture else []
            command = [
                sys.executable, str(args.project / "tools/godot_task_runner.py"),
                "--project", str(scratch), "--task-id", "perf-175", "--stream", "--",
                binary, *display, *fixed, "--path", str(scratch), "--script", script, "--", *probe,
            ]
        with (output / "runner.log").open("w") as log:
            with subprocess.Popen(command, cwd=scratch, env=env, stdout=subprocess.PIPE,
                                  stderr=subprocess.STDOUT, text=True) as process:
                for line in process.stdout:
                    print(line, end="", flush=True)
                    log.write(line)
                    log.flush()
                if process.wait():
                    raise RuntimeError(f"probe failed; see {log.name}")
    if not (output / "receipt.json").is_file():
        raise RuntimeError(f"Missing probe receipt in {output}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("trace", "capture", "capture-dry-run"))
    parser.add_argument("--project", type=Path, default=Path.cwd())
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--case", choices=("door", "battle", "campfire", "scavenger"))
    parser.add_argument("--native", action="store_true")
    parser.add_argument("--fresh-metal-bundle", action="store_true")
    parser.add_argument("--reduced-motion", action="store_true")
    parser.add_argument("--arm", default="after", choices=("before", "after"))
    args = parser.parse_args()
    if args.mode != "trace" and (args.case or args.native or args.fresh_metal_bundle):
        parser.error("Capture modes use the matched identity sequence and choose their own renderer")
    if args.fresh_metal_bundle and not args.native:
        parser.error("--fresh-metal-bundle requires --native")
    args.project = args.project.resolve()
    args.output = args.output.resolve()
    cases = (args.case,) if args.case else ("door", "battle", "campfire", "scavenger")
    if args.mode != "trace":
        cases = ("identity",)
    for case in cases:
        run(args, case)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RuntimeError) as error:
        sys.exit(str(error))
