#!/usr/bin/env python3
"""Run the FIM05 opening cuts through the isolated Godot or visual runner."""

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
TASK_ID = "fim-05"
SCRIPT = "tools/fim05/opening_probe.gd"
VIEWPORT = "1920x1080"
MIN_LUMA_RANGE = 40
EARLY_CUT_TIMEOUT_SECONDS = 150
GUIDED_CUT_TIMEOUT_SECONDS = 300
NATIVE_STARTUP_TIMEOUT_SECONDS = 100
CASES = {
    "meeting-1": "meeting_resume",
    "meeting-3": "meeting_resume",
    "meeting-5": "meeting_resume",
    "map-0.50": "map_resume",
    "map-2.10": "map_resume",
    "map-4.00": "map_resume",
    "map-ended": "map_resume",
    "choose-path": "equip_keep",
    "old-save": "meeting_resume",
}


def run_case(case, directory, native, old_save):
    directory.mkdir(parents=True, exist_ok=False)
    env = {
        "FIM05_CUT": case,
        "QA159_OPENING_CASE": CASES[case],
        "QA159_OUTPUT": str(directory),
        "LABYRINTH_DEMO": "1",
        "LABYRINTH_CEL_LOOK": "all" if native else "off",
    }
    if case == "old-save":
        env["FIM05_OLD_SAVE"] = str(old_save)
    timeout = GUIDED_CUT_TIMEOUT_SECONDS if case == "choose-path" else EARLY_CUT_TIMEOUT_SECONDS
    if native:
        captures = ["before-quit.png", "continued.png"]
        if case.startswith("map-"):
            captures.append("map-closed.png")
        contract = directory / "proof-contract.json"
        contract.write_text(json.dumps({
            "expected_sizes": [VIEWPORT],
            "min_images": len(captures),
            "required_images": [
                {"pattern": name, "regions": [{
                    "rect": [0, 0, 1920, 1080],
                    "min_luma_range": MIN_LUMA_RANGE,
                }]} for name in captures
            ],
        }, indent=2) + "\n")
        command = [
            sys.executable, "tools/visual_probe_runner.py", SCRIPT,
            "--task-id", TASK_ID, "--no-headless", "--display-driver", "macos",
            "--audio-driver", "Dummy", "--expect-size", VIEWPORT,
            "--startup-timeout", str(NATIVE_STARTUP_TIMEOUT_SECONDS),
            "--timeout", str(timeout), "--proof-contract", str(contract),
            "--result-manifest", str(directory / "manifest.json"),
        ]
    else:
        command = [
            sys.executable, "tools/godot_task_runner.py",
            "--task-id", TASK_ID, "--timeout", str(timeout), "--stream", "--",
            "godot", "--headless", "--path", ".", "--script", SCRIPT,
        ]
    (directory / "command.json").write_text(
        json.dumps({"argv": command, "cwd": str(ROOT), "env": env}, indent=2) + "\n"
    )
    log_path = directory / ("visual.log" if native else "godot.log")
    with log_path.open("w") as log:
        run = subprocess.run(command, cwd=ROOT, env={**os.environ, **env},
                             stdout=log, stderr=subprocess.STDOUT, check=False)
    print(f"FIM05 PROBE {case} exit={run.returncode} log={log_path}", flush=True)
    for line in log_path.read_text(errors="replace").splitlines():
        if line.startswith("FIM05 "):
            print(line, flush=True)
    return run.returncode


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--native", action="store_true")
    parser.add_argument("--case", action="append", choices=CASES)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--old-save", type=Path)
    args = parser.parse_args()
    cases = args.case or [case for case in CASES if case != "old-save" or args.old_save]
    if "old-save" in cases and (args.old_save is None or not args.old_save.is_file()):
        parser.error("old-save requires --old-save pointing to the baseline run.save")
    if any((args.output / case).exists() for case in cases):
        parser.error("--output must have no existing directories for the selected cases")
    results = [
        run_case(case, args.output.resolve() / case, args.native,
                 args.old_save.resolve() if args.old_save else None)
        for case in cases
    ]
    return int(any(results))


if __name__ == "__main__":
    sys.exit(main())
