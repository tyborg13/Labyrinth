#!/usr/bin/env python3
"""Run matched fresh-profile controls and a real two-process SIGKILL/Continue."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
PROBE = "tools/qa144/resume_probe.gd"
TIMEOUT_SECONDS = 240
FIXED_FPS = 120
CASES = {
    "card": ("control", "victory"),
    "turn_start": ("control", "reveal"),
    "enemy_turn": ("control", "crash"),
    "ooze_split": ("control",),
    "hero_move": ("control",),
    "hover": ("control",),
    "skill_receipt": ("control",),
}


def run(project, directory, case, cut):
    env = dict(os.environ, QA144_OUTPUT=str(directory), QA144_CASE=case, QA144_CUT=cut,
               LABYRINTH_DEMO="1", PYTHONDONTWRITEBYTECODE="1")
    command = [sys.executable, str(ROOT / "tools/godot_task_runner.py"), "--project", str(project),
               "--task-id", "qa-144", "--timeout", str(TIMEOUT_SECONDS), "--stream", "--",
               "godot", "--headless", "--fixed-fps", str(FIXED_FPS), "--path", str(project),
               "--script", PROBE]
    directory.mkdir(parents=True, exist_ok=True)
    (directory / f"command-{cut}.json").write_text(json.dumps({"argv": command, "cwd": str(ROOT),
        "env": {key: env[key] for key in ("QA144_OUTPUT", "QA144_CASE", "QA144_CUT", "LABYRINTH_DEMO")}}, indent=2) + "\n")
    with (directory / f"godot-{cut}.log").open("w") as log:
        status = subprocess.run(command, cwd=ROOT, env=env, stdout=log,
                                stderr=subprocess.STDOUT, check=False).returncode
    trace = directory / f"cut-{cut}.jsonl"
    events = [json.loads(line) for line in trace.read_text().splitlines()] if trace.exists() else []
    result = {"status": status, "events": [row["event"] for row in events]}
    print(f"QA144 CONTROL {case}/{cut} exit={status} events={','.join(result['events'])}", flush=True)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", type=Path, default=ROOT)
    parser.add_argument("--output-dir", type=Path, required=True)
    parser.add_argument("--only", choices=CASES, action="append")
    parser.add_argument("--cut", choices=("control", "victory", "reveal", "crash"))
    args = parser.parse_args()
    project = args.project.resolve()
    output = args.output_dir.resolve()
    output.mkdir(parents=True, exist_ok=False)
    if project != ROOT:
        shutil.copytree(ROOT / "tools/qa144", project / "tools/qa144", dirs_exist_ok=True)
    result = {}
    for case in args.only or CASES:
        for cut in CASES[case]:
            if args.cut and cut != args.cut:
                continue
            directory = output / f"{case}-{cut}"
            result[case, cut] = run(project, directory, case, cut)
            if not result[case, cut]["events"]:
                print("QA144 CONTROL did not reach fixture logging; inspect the runner log", flush=True)
                break
            if cut == "crash" and "kill_now" in result[case, cut]["events"]:
                for path in directory.glob("run.save*"):
                    shutil.copyfile(path, directory / f"killed-{path.name}")
                result[case, "continue"] = run(project, directory, case, "continue")
    (output / "results.json").write_text(json.dumps({f"{case}/{cut}": value
        for (case, cut), value in result.items()}, indent=2) + "\n")
    expected = {"control": {"control_reward", "ooze_split", "qa144_hover", "hover_play_ready"},
                "victory": {"continued_ready"}, "reveal": {"continued_ready"},
                "crash": {"kill_now"}, "continue": {"continued_ready"}}
    observed = all(expected[cut].intersection(value["events"])
                   and (value["status"] == 247 if cut == "crash" else value["status"] == 0)
                   for (_, cut), value in result.items())
    print(f"QA144 CONTROLS {'COMPLETE' if observed else 'CHECK LOGS'} ({len(result)} processes)")
    return 0 if observed else 1


if __name__ == "__main__":
    raise SystemExit(main())
