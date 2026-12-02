#!/usr/bin/env python3
"""Run the owner-provided QA163 probes with their local title helper restored."""
import argparse
import os
from pathlib import Path
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
QA = ROOT / "tools/qa163"
TEARDOWN_ERRORS = ("Lambda capture at index", "after await, but class instance is gone")
DEPARTURE_OFFSETS = (0, 1, 6, 12, 24, 36, 48)
DEPARTURE_FPS = "60"


def stage_probe(case, directory):
    source = (QA / f"{case}.gd").read_text()
    for old, new in (
        ('preload("title_flow.gd")', 'preload("res://tools/fix19/title_flow.gd")'),
        ('preload("storm_rooms.gd")', 'preload("res://tools/qa163/storm_rooms.gd")'),
    ):
        source = source.replace(old, new)
    if case == "shock":
        marker = '\tvar promise: Dictionary = _promise(state, index)'
        sample = ('\tpreload("res://tools/fix19/compass_witness.gd").sample(state, owner, label)\n')
        source = insert_before(source, marker, sample)
        source = insert_before(source, '\tvar image: Image = root.get_texture().get_image()',
                               '\tif label == "shock-waiting-details" and not '
                               'preload("res://tools/fix19/compass_witness.gd").verify_details_capture(current_scene):\n'
                               '\t\tquit(1)\n'
                               '\t\treturn\n')
    else:
        marker = '\tvar deadline: int = Time.get_ticks_msec() + WaitMsec'
        source = insert_before(source, marker,
                               '\tvar sample := preload("res://tools/fix19/departure_sample.gd").new()\n')
        source = replace_once(source,
                              'bool(scene.get("_reward_reveal_pending")) and not bool(scene.get("_frame_sliced_ui_refresh_active")) and alpha > 0.0 and alpha < 1.0',
                              'sample.reached(scene, alpha)')
        source = insert_before(source, '\t\t\tif save_quit:',
                               '\t\t\tif sample.request_window_close(self, scene): return\n')
    script = directory / f"{case}.gd"
    script.write_text(source)
    return str(script.relative_to(ROOT))


def replace_once(source, marker, new):
    if source.count(marker) != 1:
        raise ValueError(f"Expected one QA163 probe marker: {marker!r}")
    return source.replace(marker, new)


def insert_before(source, marker, addition):
    return replace_once(source, marker, addition + marker)


def verify_departure(command, output, env, save_quit, sweep, offsets, window_close):
    cases = [("save-quit", ["--save-quit"], "same_offer=true")] if save_quit else [
        ("free-0", [], "QA163 REWARD DEPARTURE freed=true"),
    ]
    if sweep:
        cases = [(f"{mode}-{offset}", [f"--frame-offset={offset}", *flags], result)
                 for mode, flags, result in (
                     ("free", [], "QA163 REWARD DEPARTURE freed=true"),
                     ("close", ["--window-close"], "FIX19 WINDOW CLOSE drained=true same_offer=true"),
                 ) for offset in offsets]
    elif not save_quit:
        mode = "close" if window_close else "free"
        marker = ("FIX19 WINDOW CLOSE drained=true same_offer=true" if window_close
                  else "QA163 REWARD DEPARTURE freed=true")
        cases = [(f"{mode}-{offset}", [f"--frame-offset={offset}", *(["--window-close"] if window_close else [])], marker)
                 for offset in offsets]
    failed = False
    for name, arguments, result in cases:
        log = output / f"{name}.log"
        with log.open("w") as stream:
            run = subprocess.run(command + ["--", *arguments], cwd=ROOT, env=env,
                                 stdout=stream, stderr=subprocess.STDOUT, check=False)
        trace = log.read_text()
        errors = [error for error in TEARDOWN_ERRORS if error in trace]
        passed = run.returncode == 0 and not errors and result in trace
        failed |= not passed
        for line in trace.splitlines():
            if line.startswith(("QA163 REWARD", "FIX19 REVEAL", "FIX19 WINDOW CLOSE")):
                print(line, flush=True)
        print(f"FIX19 DEPARTURE {name}: {'PASS' if passed else 'FAIL'} "
              f"(exit={run.returncode}, callback_errors={len(errors)}) {log}", flush=True)
    return int(failed)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("case", choices=("shock", "departure"))
    parser.add_argument("--output-dir", type=Path, required=True)
    parser.add_argument("--save-quit", action="store_true")
    parser.add_argument("--sweep", action="store_true")
    parser.add_argument("--frame-offset", type=int, action="append")
    parser.add_argument("--window-close", action="store_true")
    args = parser.parse_args()
    if (args.save_quit or args.sweep or args.frame_offset or args.window_close) and args.case != "departure":
        parser.error("Teardown options apply to departure.")
    if args.save_quit and (args.sweep or args.frame_offset or args.window_close):
        parser.error("Run the Save & Quit control separately from the teardown sweep.")
    output = args.output_dir.resolve()
    output.mkdir(parents=True, exist_ok=False)
    env = {**os.environ, "QA163_OUTPUT": str(output), "LABYRINTH_CEL_LOOK": "off"}
    with tempfile.TemporaryDirectory(prefix="probe_", dir=HERE) as temporary:
        script = stage_probe(args.case, Path(temporary))
        command = [sys.executable, "-B", "tools/godot_task_runner.py", "--task-id", "fix-19",
                   "--stream", "--", "godot", "--headless", "--max-fps", "60"]
        if args.case == "departure":
            offsets = args.frame_offset or (DEPARTURE_OFFSETS if args.sweep else [0])
            command += ["--fixed-fps", DEPARTURE_FPS]
            return verify_departure(command + ["--path", ".", "--script", script],
                                    output, env, args.save_quit, args.sweep, offsets, args.window_close)
        return subprocess.run(command + ["--path", ".", "--script", script],
                              cwd=ROOT, env=env, check=False).returncode


if __name__ == "__main__":
    sys.exit(main())
