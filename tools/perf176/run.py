#!/usr/bin/env python3
"""Run matched perf-176 probes in disposable overlays of imported projects."""

import argparse
from contextlib import contextmanager, nullcontext
import hashlib
import importlib.util
import os
from pathlib import Path
import subprocess
import sys

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
spec = importlib.util.spec_from_file_location("perf175_run", HERE.parent / "perf175/run.py")
perf175 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(perf175)

CASES = ("campfire", "door", "battle", "scavenger")
BASE_REVISION = "2cbb5355c1a326058e0e10a6d7dce76ced0c01df"
BONFIRE = "res://assets/art/tiles/campfire_bonfire_idle.png"
LEDGER = perf175.LEDGER
PINNED_IDLE_SECONDS = 0.0


def replace_once(source, old, new):
    if source.count(old) != 1:
        raise ValueError(f"Probe hook changed: {old}")
    return source.replace(old, new)


def edited_link(path, transform):
    source = path.read_text()
    path.unlink()
    path.write_text(transform(source))


def instrument_alpha(source):
    old = "\t\tpixels = decode(path_for(texture), imported_for(texture))"
    source = replace_once(source, old, f"""\t\tvar _perf176_path: String = path_for(texture)
\t\tvar _perf176_decode: RefCounted
\t\tif _perf176_path == "{BONFIRE}":
\t\t\t_perf176_decode = {LEDGER}.begin("bonfire_sync_decode", "SourceImages.image_for")
\t\tpixels = decode(_perf176_path, imported_for(texture))
\t\t_perf176_decode = null""")
    return source


def adapt_probe(source):
    source = replace_once(source, 'res://tools/perf175/identity.gd', 'res://tools/perf176/identity.gd')
    source = replace_once(source, 'Cel.mode != "all" or Cel._files.is_empty()', '(Cel.mode == "all" and Cel._files.is_empty())')
    source = replace_once(source, '\thost.board_view.tile_clicked.emit(door)\n\tif not await _wait_mode(expected, dest): return false',
                          '''\tif kind == "campfire" and trial.get("map", false):
\t\tif OS.get_environment("PERF176_RESELECT_MAP") == "1":
\t\t\tif not await CAPTURE.reselect_campfire(self, dest): return false
\t\telse:
\t\t\thost._large_map_view.activate_room(dest)
\telse:
\t\thost.board_view.tile_clicked.emit(door)
\tif not await _wait_mode(expected, dest, identity != null and kind == "campfire"): return false''')
    source = replace_once(source, '''func _wait_mode(mode: String, room: Vector2i) -> bool:
\tvar until: int = Time.get_ticks_msec() + READY_MS
\twhile Time.get_ticks_msec() < until:
\t\tawait boundary()''', '''func _wait_mode(mode: String, room: Vector2i, pace_map: bool = false) -> bool:
\tvar until: int = Time.get_ticks_msec() + READY_MS
\twhile Time.get_ticks_msec() < until:
\t\t# Fixed simulation FPS can run travel faster than real time. Give both
\t\t# identity arms the same wall-clock cadence, independent of readiness.
\t\tif pace_map: OS.delay_usec(CAPTURE.MAP_FRAME_WALL_USEC)
\t\tawait boundary()''')
    source = replace_once(source, '\t_start(label)\n', '''\tif kind == "campfire" and trial.get("map", false):
\t\thost._open_large_map()
\t\tawait settle()
\t\tif not host._large_map_view.can_activate_room(dest): return reject("Campfire map exit is unavailable")
\tif kind == "campfire" and identity != null: await identity.align_campfire()
\t_start(label)
''')
    source = replace_once(source, '\t\tif not await _route(kind, route):',
                          '''\t\ttrial["map"] = kind == "campfire" and (arm == "warm" or OS.get_environment("PERF176_COLD_MAP") == "1")
\t\tif not await _route(kind, route):''')
    source = replace_once(source, '\t_finish(label)\n', '''\t_finish(label)
\tif kind == "campfire" and identity == null:
\t\ttrial[label]["sheet"] = CAPTURE.campfire_sheet(host.board_view._occlusion_silhouettes)
\t\tif OS.get_environment("PERF176_SUSPEND_MAP") == "1" and trial.get("map", false):
\t\t\tvar sheet: Dictionary = trial[label]["sheet"]
\t\t\tif not host.get_meta(&"perf176_suspend_released_sheet", false) or sheet.get("adopted") != 1 or sheet.get("fallback_crops") != 0:
\t\t\t\treturn reject("Suspended map transition did not resume from the loader record: %s" % sheet)
\t\t\tprint("PERF176 SUSPENDED SHEET PASS: covered transition held no whole sheet; resume used one loader crop")
\t\telif OS.get_environment("PERF176_COLD_MAP") == "1" and trial[label]["sheet"].get("available", false):
\t\t\tvar sheet: Dictionary = trial[label]["sheet"]
\t\t\tif sheet.get("adopted") != 1:
\t\t\t\treturn reject("Map check did not adopt the sheet: %s" % sheet)
\t\t\tif Cel.mode == "off" and (sheet.get("backing") != "ImageTexture" or not str(sheet.get("loader_file")).ends_with(".ctex") or sheet.get("loader_file") != sheet.get("adopted_file")):
\t\t\t\treturn reject("Cold cel-off map check did not exercise uploaded room art: %s" % sheet)
\t\t\tprint("PERF176 MAP SHEET PASS cel=%s %s" % [Cel.mode, JSON.stringify(sheet)])
''')
    source = replace_once(source, '\tif identity != null and not await identity.xrays():', '''\tif identity != null:
\t\ttrial = {"map": true}
\t\tvar campfire: Dictionary = Routes.find("campfire")
\t\tif campfire.is_empty() or not await _route("campfire", campfire):
\t\t\t_fail("Campfire capture route failed: " + error)
\t\t\treturn
\t\tawait identity.align_campfire()
\t\tif not identity.record("campfire"):
\t\t\t_fail(error)
\t\t\treturn
\t\tawait close_host()
\tif identity != null and not await identity.xrays():''')
    return source


@contextmanager
def overlay(project, mode, suspend_map):
    with perf175.overlay(project, mode != "trace") as scratch:
        local_tools = scratch / "tools/perf176"
        if not local_tools.is_symlink():
            local_tools.symlink_to(HERE, target_is_directory=True)
        (scratch / "tools/perf176_probe.gd").write_text(adapt_probe((HERE.parent / "perf175/probe.gd").read_text()))
        if mode == "trace":
            edited_link(scratch / "scripts/board_occlusion_alpha.gd", instrument_alpha)
            entry = '\tvar file := FileAccess.open(imported, FileAccess.READ)'
            edited_link(scratch / "scripts/room_import_image.gd", lambda source: source.replace(
                entry, f'''\tvar _perf176_import: RefCounted
\tif OS.get_thread_caller_id() == OS.get_main_thread_id():
\t\t_perf176_import = {LEDGER}.begin("room_import_decode", imported)
{entry}''', 1))
        if suspend_map:
            old = '\t\tawait _room_entry.presented_frame(self)\n\nfunc _reveal_room_entry'
            prefix = '\t\tif destination.get("mode") == "campfire":\n\t\t\tawait preload("res://tools/perf176/identity.gd").suspend_before_draw(self)\n'
            edited_link(scratch / "scripts/run_scene.gd", lambda source: replace_once(source, old, prefix + old))
        if mode != "trace":
            # Both bonfire selection and the door scene's ambient props use
            # this board clock. Pin it before any collection or retained draw.
            edited_link(scratch / "scripts/combat_board_view.gd", lambda source: replace_once(
                source, "_idle_elapsed = wrapf(_idle_elapsed + delta, 0.0, 3600.0)",
                f"_idle_elapsed = {PINNED_IDLE_SECONDS}"))
        yield scratch


def run_probe(project, output, case, mode, native, arm, reduced, cel_look, cold_map, reselect_map, suspend_map):
    output = output / case
    output.mkdir(parents=True, exist_ok=False)
    env = dict(os.environ, LABYRINTH_DISABLE_STEAM="1", LABYRINTH_CEL_LOOK=cel_look,
               LABYRINTH_GROUND_FX="pixel", LABYRINTH_PROBE_WINDOW="1",
               PYTHONDONTWRITEBYTECODE="1", PERF176_COLD_MAP="1" if cold_map else "0",
               PERF176_RESELECT_MAP="1" if reselect_map else "0",
               PERF176_SUSPEND_MAP="1" if suspend_map else "0")
    env["PERF175_SOURCE_SHA256"] = hashlib.sha256(
        (project / "scripts" / perf175.MANAGER).read_bytes()).hexdigest()
    bundle = perf175.godot_bundle(output, f"perf176-{arm}-{case}") if native and mode == "trace" else nullcontext(("godot", ""))
    renderer = ["--display-driver", "macos", "--audio-driver", "Dummy",
                "--rendering-method", "mobile", "--rendering-driver", "metal"]
    probe = [f"--output={output}", f"--case={case}", f"--mode={mode}"]
    if reduced:
        probe.append("--reduced-motion")
    with bundle as (binary, bundle_id), overlay(project, mode, suspend_map) as scratch:
        env["PERF175_BUNDLE"] = bundle_id
        script = str(scratch / "tools/perf176_probe.gd")
        command = [sys.executable]
        if mode == "capture":
            wrapper = scratch / "fixed-godot"
            wrapper.write_text(f'#!/bin/sh\nexec godot --fixed-fps {perf175.CAPTURE_FPS} "$@"\n')
            wrapper.chmod(0o755)
            command += [str(ROOT / "tools/visual_probe_runner.py"), script,
                        "--project", str(scratch), "--godot", str(wrapper), "--task-id", "perf-176b",
                        "--no-headless", *renderer, "--timeout", str(perf175.CAPTURE_TIMEOUT_SECONDS),
                        "--expect-size", perf175.SIZE, "--proof-contract", str(HERE / "capture_contract.json"),
                        "--result-manifest", str(output / "capture-result.json"), "--", *probe]
        else:
            display = ["--windowed", *renderer] if native else ["--headless"]
            fixed = ["--fixed-fps", str(perf175.CAPTURE_FPS)] if mode != "trace" else []
            command += [str(ROOT / "tools/godot_task_runner.py"),
                        "--project", str(scratch), "--task-id", "perf-176b", "--stream", "--",
                        binary, *display, *fixed, "--path", str(scratch), "--script", script, "--", *probe]
        with (output / "runner.log").open("w") as log:
            result = subprocess.run(command, cwd=scratch, env=env, stdout=log, stderr=subprocess.STDOUT)
        if result.returncode or not (output / "receipt.json").is_file():
            raise RuntimeError(f"{case} {mode} failed (exit {result.returncode}). See {log.name}")
    print(f"perf-176 {arm} {mode} {case}: {output / 'receipt.json'}", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("trace", "capture", "capture-dry-run"))
    parser.add_argument("--project", type=Path, default=ROOT)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--native", action="store_true")
    parser.add_argument("--arm", choices=("before", "after"), default="after")
    parser.add_argument("--case", choices=CASES)
    parser.add_argument("--reduced-motion", action="store_true")
    parser.add_argument("--cel-look", choices=("all", "off"), default="all")
    parser.add_argument("--cold-map", action="store_true")
    parser.add_argument("--reselect-map", action="store_true")
    parser.add_argument("--suspend-map", action="store_true")
    args = parser.parse_args()
    project = args.project.resolve()
    if args.arm == "before":
        revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=project, text=True).strip()
        if revision != BASE_REVISION:
            parser.error(f"Release must be {BASE_REVISION}, got {revision}")
    cases = (args.case,) if args.case else CASES
    if args.mode != "trace":
        if args.case or args.native:
            parser.error("Capture chooses its own cases and renderer")
        cases = ("identity",)
    for case in cases:
        run_probe(project, args.output.resolve(), case, args.mode,
                  args.native or args.mode == "capture", args.arm, args.reduced_motion,
                  args.cel_look, args.cold_map, args.reselect_map, args.suspend_map)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RuntimeError) as error:
        sys.exit(str(error))
