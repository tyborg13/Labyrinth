#!/usr/bin/env python3
"""Run identical perf-173 instrumentation on either imported worktree.

Only the named sources are copied into an ignored, disposable project.
Imported data is borrowed read-only; the shader cache and runner HOME are fresh.
"""
import argparse
from contextlib import contextmanager, nullcontext
import json
import os
from pathlib import Path
import re
import shutil
import statistics
import subprocess
import sys
import tempfile

from metal_bundle import godot_bundle
from instrumentation import applies, witnesses

HERE = Path(__file__).resolve().parent
TASK = "perf-173"
SIZE = "1920x1080"
ENTRY_RUNS = 5
SCOPE = 'preload("res://tools/perf173/spans.gd").begin'

METHODS = {
    "board_ground_fx_sheet.gd": ("setup", "prepare_textures"),
    "board_pixel_surface_field.gd": ("rebuild",),
    "combat_board_view.gd": ("set_combat_state", "_load_board_effect_assets"),
    "board_pixel_surface_layer.gd": ("_create_floor", "_rebuild_regions", "_sync_atlas"),
    "board_pixel_surface_decals.gd": ("load_atlases", "rebuild"),
    "board_pixel_surface_atlas_motion.gd": ("prepare",),
    "board_ground_fx_stamp.gd": ("_draw",),
    "board_pixel_surface_stamp.gd": ("_ready", "_draw"),
    "board_pixel_contact_shadow.gd": ("_ready", "_draw"),
    "tile_burst_fx.gd": ("sync_size", "_use_sheet", "_spawn_stamp"),
    "board_status_plates.gd": ("icon_visible_bounds",),
    "combat_engine.gd": ("_trigger_trap_at_index",),
    "run_scene.gd": ("_refresh_stage_view", "_render_board_state"),
    "board_occlusion_alpha.gd": ("_sheet_mask", "floor_mask"),
    "board_occlusion_silhouettes.gd": (
        "_content_material", "_sync_content_pixels", "_sync_content", "_sync_hidden_mask", "_collect_sources",
    ),

}
STATEMENTS = {
    "board_occlusion_silhouettes.gd": {
        "shader.code = code": "masked content shader source assignment",
    },

    "board_pixel_surface_decals.gd": {
        "texture = load(path) as Texture2D": "decal atlas imported texture",
    },
    "board_pixel_surface_atlas_motion.gd": {
        "var image: Image = source.get_image()": "atlas source image readback",
        'atlas["texture"] = ImageTexture.create_from_image(indexed)': "indexed Ice texture",
    },
    "board_pixel_surface_layer.gd": {
        "_tile_data = ImageTexture.create_from_image(field.image)": "tile-data image texture",
        '_material.set_shader_parameter("decal_data", ImageTexture.create_from_image(decals.image))': "decal-data image texture",
        "_shape = ImageTexture.create_from_image(shape)": "region-shape image texture",
        ("material = ShaderMaterial.new()", "_material = ShaderMaterial.new()"): "floor ShaderMaterial.new",
        ("material.shader = SHADER", "_material.shader = SHADER"): "floor shader assignment",
    },
    "board_ground_fx_sheet.gd": {
        "ink = ShaderMaterial.new()": "sheet ShaderMaterial.new",
        "ink.shader = SHADER": "sheet shader assignment",
    },
    "tile_burst_fx.gd": {
        "var texture: Texture2D = ResourceLoader.load(path) if ResourceLoader.exists(path) else ImageTexture.create_from_image(Image.load_from_file(path))": "first burst sheet load",
    },
    "board_status_plates.gd": {
        "var image: Image = Assets.texture_source_image(texture)": "status icon source read",
    },
}


def instrument(path: Path):
    lines = path.read_text().splitlines(keepends=True)
    starts = {}
    ends = {}
    for name in METHODS.get(path.name, ()):
        hits = [i for i, line in enumerate(lines) if re.match(rf"^(?:static )?func {name}\(", line)]
        if len(hits) != 1:
            raise ValueError(f"{path}: expected one function named {name}")
        start = hits[0]
        body = next(i + 1 for i in range(start, len(lines)) if lines[i].rstrip().endswith(":"))
        starts[body] = [f"\tvar _perf173_{start} := {SCOPE}({json.dumps(f'{path.name}:{start + 1} {name}')})\n"]
    for statement, label in STATEMENTS.get(path.name, {}).items():
        options = statement if isinstance(statement, tuple) else (statement,)
        hits = [i for i, line in enumerate(lines) if line.strip() in options]
        if len(hits) != 1:
            raise ValueError(f"{path}: expected one match for {statement}")
        index = hits[0]
        indent = lines[index][:len(lines[index]) - len(lines[index].lstrip())]
        name = f"_perf173_line_{index}"
        starts.setdefault(index, []).append(f"{indent}var {name} := {SCOPE}({json.dumps(f'{path.name}:{index + 1} {label}')})\n")
        ends[index] = f"{indent}{name} = null\n"
    result = []
    for i, line in enumerate(lines):
        before, source, after = witnesses(path, i + 1, line)
        result.extend(("".join(starts.get(i, ())), before, source, after, ends.get(i, "")))
    return "".join(result)


def link(source, destination):
    destination.symlink_to(source, target_is_directory=source.is_dir())


@contextmanager
def overlay(project, capture):
    imported = project / ".godot"
    if not (imported / "imported").is_dir():
        raise ValueError(f"{project}: prepared Godot imports are required")
    with tempfile.TemporaryDirectory(prefix="perf173-overlay-", dir=HERE.parents[1] / ".godot") as scratch:
        root = Path(scratch)
        for asset in project.iterdir():
            if asset.name.startswith(".") or asset.name in {"scripts", "tools", "override.cfg"}:
                continue
            if asset.name == "project.godot":
                shutil.copyfile(asset, root / asset.name)
            else:
                link(asset, root / asset.name)
        cache = root / ".godot"
        cache.mkdir()
        for name in ("global_script_class_cache.cfg", "imported", "uid_cache.bin", "extension_list.cfg"):
            link(imported / name, cache / name)
        scripts = root / "scripts"
        scripts.mkdir()
        for source in (project / "scripts").iterdir():
            destination = scripts / source.name
            if source.name in METHODS or source.name in STATEMENTS or applies(source.name):
                destination.write_text(instrument(source))
            elif capture and source.name == "presentation_clock.gd":
                text = source.read_text()
                text = text.replace('if not Engine.get_write_movie_path().is_empty() else 0',
                                    'if not Engine.get_write_movie_path().is_empty() else 60', 1)
                text = text.replace(
                    'return ticks_usec(scaled) / 1000',
                    'return preload("res://tools/perf173/capture_clock.gd").visual_msec(ticks_usec(scaled) / 1000)',
                    1,
                )
                destination.write_text(text)
            else:
                link(source, destination)
        tools = root / "tools"
        tools.mkdir()
        for source in (project / "tools").iterdir():
            if source.name != HERE.name:
                link(source, tools / source.name)
        shutil.copytree(HERE, tools / HERE.name, ignore=shutil.ignore_patterns("__pycache__"))
        yield root


def run_one(args, output, project, arm):
    output.mkdir(parents=True, exist_ok=False)
    capture = args.mode == "capture"
    env = os.environ.copy()
    env.update(LABYRINTH_DISABLE_STEAM="1", LABYRINTH_CEL_LOOK="all",
               LABYRINTH_GROUND_FX="pixel", PERF173_PROJECT=str(project), PERF173_REVISION=subprocess.check_output(
                   ["git", "-C", str(project), "rev-parse", "HEAD"], text=True).strip())
    bundle = godot_bundle(output, arm) if args.fresh_metal_bundle else nullcontext(("godot", ""))
    with bundle as (binary, bundle_id), overlay(project, capture or args.mode == "capture-dry-run") as scratch:
        env["PERF173_METAL_BUNDLE"] = bundle_id
        probe = ["--output=" + str(output)]
        if args.mode == "room-entry":
            probe.append("--room-entry")
        elif args.mode == "capture-dry-run":
            probe.append("--capture-dry-run")
        if args.reduced_motion:
            probe.append("--reduced-motion")
        script = str(scratch / "tools/perf173/probe.gd")
        if capture:
            wrapper = scratch / "fixed-godot"
            wrapper.write_text('#!/bin/sh\nexec godot --fixed-fps 60 "$@"\n')
            wrapper.chmod(0o755)
            command = [
                sys.executable, str(project / "tools/visual_probe_runner.py"), script,
                "--project", str(scratch), "--godot", str(wrapper), "--task-id", TASK,
                "--no-headless", "--display-driver", "macos", "--audio-driver", "Dummy",
                "--rendering-method", "mobile", "--rendering-driver", "metal",
                "--timeout", "120", "--expect-size", SIZE, "--proof-contract",
                str(HERE / "capture_contract.json"), "--result-manifest", str(output / "capture-result.json"),
                "--", "--capture", *probe,
            ]
        else:
            display = ["--headless"] if not args.native else [
                "--windowed", "--display-driver", "macos", "--audio-driver", "Dummy",
                "--rendering-method", "mobile", "--rendering-driver", "metal",
            ]
            if args.mode == "capture-dry-run":
                display.extend(["--fixed-fps", "60"])
            command = [
                sys.executable, str(project / "tools/godot_task_runner.py"), "--project", str(scratch), "--task-id", TASK,
                "--stream", "--", str(binary), *display, "--path", str(scratch), "--script", script, "--", *probe,
            ]
        with (output / "runner.log").open("w") as log:
            with subprocess.Popen(command, cwd=scratch, env=env, stdout=subprocess.PIPE,
                                  stderr=subprocess.STDOUT, text=True) as process:
                for line in process.stdout:
                    log.write(line)
                    log.flush()
                    print(line, end="", flush=True)
                if process.wait():
                    raise RuntimeError(f"probe runner failed; see {log.name}")
    return json.loads((output / "receipt.json").read_text())


def summarize_entry(runs):
    summary = {}
    for phase in ("title", "cover", "entry"):
        values = [{key: row[phase][key] for key in (
            "elapsed_us", "longest_us", "longest_by_visibility_us", "canvas_pipelines",
            "compilation_frames", "window_focused", "new_shader_cache_files",
        )} for row in runs]
        summary[phase] = {
            "samples": values,
            "median_elapsed_us": statistics.median(row["elapsed_us"] for row in values),
            "max_longest_us": max(row["longest_us"] for row in values),
        }
    summary["preparation_spans"] = [row["preparation_spans"] for row in runs]
    return summary


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("trace", "capture", "capture-dry-run", "room-entry", "bundle-dry-run"))
    parser.add_argument("--project", type=Path, default=Path.cwd())
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--baseline", type=Path, help="interleave a second worktree for room-entry")
    parser.add_argument("--native", action="store_true", help="Metal timing on macOS")
    parser.add_argument("--reduced-motion", action="store_true")
    parser.add_argument("--fresh-metal-bundle", action="store_true")
    parser.add_argument("--arm", choices=("before", "after"), default="after")
    parser.add_argument("--samples", type=int, default=ENTRY_RUNS, help="processes per room-entry arm")
    args = parser.parse_args()
    if args.mode == "capture-dry-run" and args.native:
        parser.error("capture-dry-run requires the dummy renderer")
    if args.baseline and args.mode != "room-entry":
        parser.error("--baseline applies only to room-entry")
    if args.samples < 1:
        parser.error("--samples must be positive")
    args.project = args.project.resolve()
    args.output = args.output.resolve()
    if args.mode == "bundle-dry-run":
        args.output.mkdir(parents=True, exist_ok=False)
        with godot_bundle(args.output, args.arm, dry_run=True):
            print("PERF173 METAL BUNDLE DRY RUN: PASS")
        return
    if args.fresh_metal_bundle and (not args.native or args.mode not in ("trace", "room-entry")):
        parser.error("--fresh-metal-bundle requires a native trace or room-entry run")
    if args.mode != "room-entry":
        run_one(args, args.output, args.project, args.arm)
        return
    args.output.mkdir(parents=True, exist_ok=False)
    if args.baseline:
        projects = {"before": args.baseline.resolve(), "after": args.project}
    else:
        projects = {args.arm: args.project}
    runs = {arm: [] for arm in projects}
    for index in range(args.samples):
        arms = list(projects) if index % 2 == 0 else list(reversed(projects))
        for arm in arms:
            path = args.output / arm / f"run-{index + 1}"
            runs[arm].append(run_one(args, path, projects[arm], arm)["trials"]["cold"])
    summary = {arm: summarize_entry(samples) for arm, samples in runs.items()}
    (args.output / "room-entry.json").write_text(json.dumps(summary, indent=2) + "\n")
    compact = {arm: {phase: value["median_elapsed_us"]
                     for phase, value in report.items() if phase != "preparation_spans"}
               for arm, report in summary.items()}
    print("PERF173 ENTRY SERIES: " + json.dumps(compact))


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, RuntimeError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
