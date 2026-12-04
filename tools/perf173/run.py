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
import shlex
import statistics
import subprocess
import sys
import tempfile

if __package__:
    from .metal_bundle import godot_bundle
    from .instrumentation import applies, witnesses
else:
    from metal_bundle import godot_bundle
    from instrumentation import applies, witnesses

HERE = Path(__file__).resolve().parent
TASK = "perf-173"
SIZE = "1920x1080"
ENTRY_RUNS = 5
FIRST_FRAMES_TASK = "perf-174b"
RELEASE_REF = "codex/release"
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


def instrument(path: Path, first_session=False, first_frames=False):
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
        before, source, after = witnesses(path, i + 1, line, first_session=first_session)
        if first_frames and path.name == "menu_run_transition.gd":
            block_indent = line[:len(line) - len(line.lstrip())]
            if line.strip() == "_input_locked = true":
                after += block_indent + 'preload("res://tools/perf173/capture_clock.gd").first_room_load_phase(&"loading")\n'
            if line.strip() == "phase_changed.emit(value)":
                after += block_indent + 'preload("res://tools/perf173/capture_clock.gd").first_room_load_phase(value, _performance_timings.get("first_run_canvas_usec", 0))\n'
        if first_frames and path.name == "run_scene.gd" and line.strip() == "_sfx_router.begin_enemy_action(animated_state, step, dragon_actor)":
            after += ('\t\tif get_tree().root.has_meta("perf174_capture_enemy_attack") and not bool(step.get("hidden_by_umbra", false)) and step.get("kind") in ["melee", "ranged", "aoe"]:\n'
                      '\t\t\tget_tree().root.set_meta("perf174_enemy_attack_tick", Engine.get_process_frames())\n')
        if first_frames and path.name == "menu_run_transition.gd" and line.strip() == 'transition.destination.call("initial_presentation_revealed")':
            before += ('\t\tif tree.root.has_meta("perf174_capture_first_room"):\n'
                       '\t\t\ttree.root.remove_meta("perf174_capture_first_room")\n'
                       '\t\t\tpreload("res://tools/perf173/capture_clock.gd").begin_first_room(transition.destination)\n')
        if (first_frames and path.name == "combat_board_view.gd" and i > 0
                and lines[i - 1].strip() == "func _draw_exit_tile_pulse(tile: Vector2i) -> void:"):
            source = source.replace(
                'float(preload("res://scripts/presentation_clock.gd").ticks_msec())',
                'float(preload("res://tools/perf173/capture_clock.gd").exit_pulse_msec(preload("res://scripts/presentation_clock.gd").ticks_msec()))')
        if first_frames and path.name == "combat_board_view.gd" and 'presentation.get("torch_mote_proof_seconds"' in line:
            clock = 'preload("res://tools/perf173/capture_clock.gd")'
            source = source.rstrip().replace(
                'var time_seconds: float = ', f'var time_seconds: float = {clock}.torch_mote_seconds(') + ')\n'
        if first_frames and path.name == "custom_cursor_glyph.gd" and line.strip() == "var turn: float = animation_phase * TAU":
            source = source.replace("animation_phase * TAU",
                'preload("res://tools/perf173/capture_clock.gd").cursor_loading_phase(animation_phase, 1.42) * TAU')
        result.extend(("".join(starts.get(i, ())), before, source, after, ends.get(i, "")))
    return "".join(result)


def link(source, destination):
    source = Path(source)
    Path(destination).symlink_to(source, target_is_directory=source.is_dir())


@contextmanager
def overlay(project, capture, *, first_session=False, window_override=None, first_frames=False,
            shipping_revision=None):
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
        sources = {source.name: source for source in (project / "scripts").iterdir()}
        if shipping_revision:
            # Both arms borrow the same unchanged game assets and imports.
            # Test and evidence changes do not ship in these probes.
            git = ["git", "-C", str(project)]
            changed = subprocess.check_output(
                [*git, "diff", "--name-only", "-z", shipping_revision, "--"], text=True).split("\0")
            if any(path and path != "result.md" and not path.startswith(("scripts/", "tools/", "tests/"))
                   for path in changed):
                raise ValueError("release census requires unchanged project assets and settings")
            untracked = subprocess.check_output(
                [*git, "ls-files", "--others", "--exclude-standard", "-z", "scripts"], text=True).split("\0")
            restored = root / ".release-scripts"
            restored.mkdir()
            restored_directories = set()
            for relative in {*changed, *untracked}:
                if not relative.startswith("scripts/"):
                    continue
                name = relative.removeprefix("scripts/")
                if "/" in name:
                    parent = name.split("/", 1)[0]
                    if parent not in restored_directories:
                        directory = restored / parent
                        if parent in sources:
                            shutil.copytree(sources[parent], directory, symlinks=True, copy_function=link)
                        else:
                            directory.mkdir()
                        sources[parent] = directory
                        restored_directories.add(parent)
                else:
                    sources.pop(name, None)
                blob = subprocess.run([*git, "show", f"{shipping_revision}:{relative}"],
                                      capture_output=True, check=False)
                source = restored / name
                if source.is_symlink():
                    source.unlink()
                if blob.returncode == 0:
                    source.parent.mkdir(parents=True, exist_ok=True)
                    source.write_bytes(blob.stdout)
                    if "/" not in name:
                        sources[name] = source
        for name, source in sources.items():
            destination = scripts / name
            if source.name in METHODS or source.name in STATEMENTS or applies(source.name, first_session) or (
                    first_frames and source.name == "custom_cursor_glyph.gd"):
                destination.write_text(instrument(source, first_session, first_frames))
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
            if first_session and source.name == "hitch_census":
                shutil.copytree(source, tools / source.name, ignore=shutil.ignore_patterns("__pycache__"))
            elif source.name != HERE.name:
                link(source, tools / source.name)
        shutil.copytree(HERE, tools / HERE.name, ignore=shutil.ignore_patterns("__pycache__"))
        if window_override is not None:
            (root / "override.cfg").write_text(window_override)
        yield root


def run_one(args, output, project, arm, *, shipping_revision=None):
    output.mkdir(parents=True, exist_ok=False)
    first_frames = args.mode in ("first-frames", "first-frames-dry-run")
    capture = args.mode in ("capture", "first-frames")
    dry = args.mode in ("capture-dry-run", "first-frames-dry-run")
    env = os.environ.copy()
    env.update(LABYRINTH_DISABLE_STEAM="1", LABYRINTH_CEL_LOOK="all",
               LABYRINTH_GROUND_FX="pixel", PERF173_PROJECT=str(project), PERF173_REVISION=shipping_revision or subprocess.check_output(
                   ["git", "-C", str(project), "rev-parse", "HEAD"], text=True).strip())
    fresh = args.fresh_metal_bundle or (first_frames and capture)
    bundle = godot_bundle(output, arm) if fresh else nullcontext(("godot", ""))
    with bundle as (binary, bundle_id), overlay(project, capture or dry, first_frames=first_frames,
                                                shipping_revision=shipping_revision) as scratch:
        env["PERF173_METAL_BUNDLE"] = bundle_id
        probe = ["--output=" + str(output)]
        if args.mode == "room-entry":
            probe.append("--room-entry")
        elif dry:
            probe.append("--capture-dry-run")
        if first_frames:
            probe.append("--first-session-frames")
        if args.reduced_motion:
            probe.append("--reduced-motion")
        script = str(scratch / "tools/perf173/probe.gd")
        task = args.task_id or (FIRST_FRAMES_TASK if first_frames else TASK)
        if capture:
            proof = HERE / "capture_contract.json"
            if first_frames:
                proof = scratch / "first-frames-contract.json"
                proof.write_text(json.dumps({"min_images": 5, "expected_sizes": [SIZE],
                    "required_images": [{"pattern": name + ".png", "width": 1920, "height": 1080}
                                        for name in ("first-room", "first-pre-battle", "first-begin", "first-enemy-attack", "first-fire-trap")]}))
            wrapper = scratch / "fixed-godot"
            wrapper.write_text(f'#!/bin/sh\nexec {shlex.quote(str(binary))} --fixed-fps 60 "$@"\n')
            wrapper.chmod(0o755)
            command = [
                sys.executable, str(project / "tools/visual_probe_runner.py"), script,
                "--project", str(scratch), "--godot", str(wrapper), "--task-id", task,
                "--no-headless", "--display-driver", "macos", "--audio-driver", "Dummy",
                "--rendering-method", "mobile", "--rendering-driver", "metal",
                "--timeout", "120", "--expect-size", SIZE, "--proof-contract",
                str(proof), "--result-manifest", str(output / "capture-result.json"),
                "--", "--capture", *probe,
            ]
        else:
            display = ["--headless"] if not args.native else [
                "--windowed", "--display-driver", "macos", "--audio-driver", "Dummy",
                "--rendering-method", "mobile", "--rendering-driver", "metal",
            ]
            if dry:
                display.extend(["--fixed-fps", "60"])
            command = [
                sys.executable, str(project / "tools/godot_task_runner.py"), "--project", str(scratch), "--task-id", task,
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


def release_revision(project, baseline_rev=None):
    git = ["git", "-C", str(project)]
    command = [*git, "rev-parse", "--verify", f"{baseline_rev}^{{commit}}"] if baseline_rev else [
        *git, "merge-base", "HEAD", RELEASE_REF]
    return subprocess.check_output(command, text=True).strip()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("trace", "capture", "capture-dry-run", "first-frames", "first-frames-dry-run", "room-entry", "bundle-dry-run"))
    parser.add_argument("--project", type=Path, default=Path.cwd())
    parser.add_argument("--task-id", help="override the runner task ID")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--baseline", type=Path, help="imported worktree for the before arm")
    parser.add_argument("--baseline-rev", help="first-frames release revision (default: merge base with codex/release)")
    parser.add_argument("--native", action="store_true", help="Metal timing on macOS")
    parser.add_argument("--reduced-motion", action="store_true")
    parser.add_argument("--fresh-metal-bundle", action="store_true")
    parser.add_argument("--arm", choices=("before", "after"), default="after")
    parser.add_argument("--samples", type=int, default=ENTRY_RUNS, help="processes per room-entry arm")
    args = parser.parse_args()
    if args.mode in ("capture-dry-run", "first-frames-dry-run") and args.native:
        parser.error("capture-dry-run requires the dummy renderer")
    if args.baseline and args.mode not in ("room-entry", "first-frames", "first-frames-dry-run"):
        parser.error("--baseline applies to room-entry or first-frames")
    if args.baseline_rev and args.mode not in ("first-frames", "first-frames-dry-run"):
        parser.error("--baseline-rev applies to first-frames")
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
    if args.mode in ("first-frames", "first-frames-dry-run"):
        baseline = args.baseline.resolve() if args.baseline else args.project
        expected = release_revision(args.project, args.baseline_rev)
        if args.baseline:
            revision = subprocess.check_output(["git", "-C", str(baseline), "rev-parse", "HEAD"], text=True).strip()
            if revision != expected or subprocess.check_output(
                    ["git", "-C", str(baseline), "diff", "--name-only", "HEAD"]):
                parser.error(f"first-frames baseline must be a clean imported worktree at {expected}")
        args.output.mkdir(parents=True, exist_ok=False)
        release = run_one(args, args.output / "release", baseline, "before",
                          shipping_revision=None if args.baseline else expected)
        candidate = run_one(args, args.output / "candidate", args.project, "after")
        zero_trap_pipelines = True
        for arm, receipt in (("release", release), ("candidate", candidate)):
            trap = receipt["trials"]["cold"]["pass"]
            pipelines = trap["canvas_pipelines"]
            files = len(trap["new_shader_cache_files"])
            print(f"PERF174 FIRST FRAMES FIRE-TRAP: arm={arm} canvas_pipelines={pipelines} new_cache_files={files}",
                  flush=True)
            zero_trap_pipelines &= pipelines == files == 0
        a, b = release["first_frames"], candidate["first_frames"]
        cursor_mismatches = [name for name in a if name not in b or a[name]["cursor"] != b[name]["cursor"]]
        if cursor_mismatches:
            parser.exit(1, f"PERF174 FIRST FRAME CURSOR: MISMATCH {cursor_mismatches}\n")
        print("PERF174 FIRST FRAME CURSOR: PASS (both arms, five cues)")
        if args.mode == "first-frames-dry-run":
            if len(a) != 5 or a.keys() != b.keys():
                parser.exit(1, "PERF174 FIRST FRAMES DRY RUN: incomplete capture cues\n")
            before, after = release["first_room_loading"], candidate["first_room_loading"]
            expected = ["loading", "preparing", "revealing", "complete"]
            if before["phases"] != expected or after["phases"] != expected or before["extra_usec"] or after["extra_usec"]:
                parser.exit(1, f"PERF174C BASELINE COVER: FAIL release={before} candidate={after}\n")
            print(f"PERF174C BASELINE COVER: PASS phases={'/'.join(expected)} added_wait_usec=0 "
                  f"release_begin_to_reveal_ms={before['begin_to_reveal_usec']/1000:.3f} "
                  f"candidate_begin_to_reveal_ms={after['begin_to_reveal_usec']/1000:.3f}")
            print("PERF174 FIRST FRAMES DRY RUN: PASS (5 cues in both arms, renderer unavailable)")
            return
        mismatches = [name for name in a if name not in b or a[name]["rgba_sha256"] != b[name]["rgba_sha256"]]
        if mismatches or len(a) != 5 or a.keys() != b.keys():
            parser.exit(1, f"PERF174 FIRST FRAMES: MISMATCH {mismatches}\n")
        print("PERF174 FIRST FRAMES: PASS (5 byte-identical RGBA frames)")
        if not zero_trap_pipelines:
            parser.exit(1, "PERF174 FIRST FRAMES FIRE-TRAP: expected zero pipelines and new cache files in both arms\n")
        return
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
