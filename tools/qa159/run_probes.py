#!/usr/bin/env python3
"""Run QA159 probes serially, preserving exact launcher provenance and logs."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = Path("/private/tmp/labyrinth_codex/qa-159")
TASK = "fim-05"
OPENING_CASES = (
    "guided", "meeting_resume", "map_resume", "lesson_resume",
    "skip_start", "skip_gate", "skip_middle", "skip_end", "reduced",
    "equip_pointer", "equip_keep", "equip_keyboard", "equip_controller", "equip_resume",
)
DRAGONS = ("noctyrax", "vyraketh", "zekarion", "tharokh", "vaeloryx", "iskaldra")
FACING = ("front_l", "front_r", "rear_l", "rear_r")
VIEWPORT = "1920x1080"
DRAGON_SECONDS = 900
OPENING_SECONDS = 150
NATIVE_DRAGON_SECONDS = 1800
NATIVE_START_SECONDS = 100
MIN_SCREENSHOT_LUMA_RANGE = 40


def launch(command, directory, environment, log_name="godot.log"):
    directory.mkdir(parents=True, exist_ok=True)
    (directory / (log_name + ".command.json")).write_text(json.dumps({
        "argv": command, "cwd": str(ROOT), "env": environment,
    }, indent=2) + "\n")
    with (directory / log_name).open("w") as log:
        result = subprocess.run(command, cwd=ROOT, env={**os.environ, **environment},
                                stdout=log, stderr=subprocess.STDOUT, check=False)
    print(f"QA159 PROBE {directory.name}/{log_name} exit={result.returncode}", flush=True)
    return result.returncode


def headless(project, script, directory, **environment):
    timeout = DRAGON_SECONDS if script.endswith("dragon_hunt.gd") else OPENING_SECONDS
    command = [sys.executable, str(ROOT / "tools/godot_task_runner.py"), "--project", str(project),
               "--task-id", TASK, "--timeout", str(timeout), "--stream", "--", "godot",
               "--headless", "--path", str(project), "--script", script]
    log_name = "continue.log" if environment.get("QA159_DRAGON_PHASE") == "continue" else "godot.log"
    return launch(command, directory, {"QA159_OUTPUT": str(directory),
                  "LABYRINTH_CEL_LOOK": "off", **environment}, log_name)


def native(project, case, directory, dragon):
    if dragon:
        script = "dragon_hunt.gd"
        patterns = [f"{case}-*-victory-{view}-.png" for view in FACING]
        extra = {"QA159_DRAGON": case}
    else:
        script = "opening_probe.gd"
        patterns = {
            "guided": ["dialogue-1.png", "map-title.png", "map-dragon.png",
                       "phase-select_player.png", "equip-prompt.png"],
            "skip_start": ["map-title.png", "map-dragon.png", "map-return.png"],
            "skip_gate": ["map-return.png"],
            "skip_middle": ["map-title.png", "map-return.png"],
            "skip_end": ["map-title.png", "map-dragon.png", "map-return.png"],
            "reduced": ["map-title.png", "map-dragon.png", "map-return.png"],
        }.get(case, ["continued.png"] if case.endswith("resume") else ["equip-prompt.png"])
        extra = {"QA159_OPENING_CASE": case, "LABYRINTH_DEMO": "1"}
    directory.mkdir(parents=True, exist_ok=True)
    contract = directory / "proof-contract.json"
    contract.write_text(json.dumps({"min_images": len(patterns), "expected_sizes": [VIEWPORT],
        "required_images": [{"pattern": pattern, "regions": [
            {"rect": [0, 0, 1920, 1080], "min_luma_range": MIN_SCREENSHOT_LUMA_RANGE},
        ]} for pattern in patterns]}, indent=2) + "\n")
    command = [sys.executable, str(ROOT / "tools/visual_probe_runner.py"), f"tools/qa159/{script}",
               "--project", str(project), "--task-id", TASK, "--no-headless",
               "--display-driver", "macos", "--audio-driver", "Dummy",
               "--startup-timeout", str(NATIVE_START_SECONDS),
               "--timeout", str(NATIVE_DRAGON_SECONDS if dragon else OPENING_SECONDS),
               "--expect-size", VIEWPORT, "--proof-contract", str(contract),
               "--result-manifest", str(directory / "manifest.json")]
    return launch(command, directory, {"QA159_OUTPUT": str(directory), "LABYRINTH_CEL_LOOK": "all",
                                      **extra}, "visual.log")


def run_checks(project, output):
    transition = subprocess.check_output(
        ["git", "show", "0f0f74df9:scripts/section_transition.gd"], cwd=ROOT)
    digest = hashlib.sha256(transition).hexdigest()
    prefix = [sys.executable, str(ROOT / "tools/godot_task_runner.py"), "--project", str(project),
              "--task-id", TASK, "--timeout", str(OPENING_SECONDS), "--stream",
              "--", "godot", "--headless", "--path", str(project), "--script"]
    checks = {
        "map": (["tools/fim02/headless.gd", "--", digest], {}),
        "dialogue": (["tests/combat_hud_dialogue_input_test.gd"], {}),
        "headings": (["tools/fim01/heading_probe.gd"], {}),
        "intent-feet": (["tests/pt15_01_owner_feet_check.gd"], {}),
        "threats": (["tests/threats_at_rest_test.gd"], {}),
        "undo": (["tools/qa152/undo.gd"], {}),
        "forecast-quit": (["tools/qa152/committed_lifetime.gd"], {"QA152_DEPARTURE": "save_quit"}),
    }
    for case in range(1, 6):
        checks[f"hud-{case}"] = ([f"tools/qa153/case{case}.gd"], {})
    return [launch([*prefix, *argv], output / case, {"LABYRINTH_CEL_LOOK": "off", **env})
            for case, (argv, env) in checks.items()]



def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("group", choices=("opening", "dragons", "hud", "walk", "retention", "resume", "checks", "native-opening", "native-dragons"))
    parser.add_argument("--project", type=Path, default=ROOT)
    parser.add_argument("--output", type=Path, default=OUTPUT)
    parser.add_argument("--case", action="append")
    parser.add_argument("--depth", type=int, default=0)
    args = parser.parse_args()
    project = args.project.resolve()
    output = args.output.resolve()
    results = []
    if args.group in ("opening", "native-opening"):
        for case in args.case or OPENING_CASES:
            if case not in OPENING_CASES:
                parser.error(f"Unknown opening case: {case}")
            directory = output / case
            if args.group == "native-opening":
                results.append(native(project, case, directory, False))
            else:
                results.append(headless(project, "tools/qa159/opening_probe.gd", directory,
                                        QA159_OPENING_CASE=case, LABYRINTH_DEMO="1"))
    elif args.group in ("dragons", "hud", "walk", "retention", "native-dragons"):
        for dragon in args.case or DRAGONS:
            if dragon not in DRAGONS:
                parser.error(f"Unknown dragon: {dragon}")
            directory = output / dragon
            if args.group == "native-dragons":
                results.append(native(project, dragon, directory, True))
            else:
                results.append(headless(project, "tools/qa159/dragon_hunt.gd", directory,
                                        QA159_DRAGON=dragon, QA159_DEPTH=str(args.depth),
                                        QA159_DRAGON_PHASE=args.group if args.group in ("hud", "walk", "retention") else ""))
    elif args.group == "resume":
        for phase in args.case or ("rear", "mirrored", "kill"):
            if phase not in ("rear", "mirrored", "kill"):
                parser.error(f"Unknown resume case: {phase}")
            directory = output / phase
            environment = {"QA159_DRAGON": "noctyrax", "QA159_DEPTH": "24"}
            result = headless(project, "tools/qa159/dragon_hunt.gd", directory,
                              QA159_DRAGON_PHASE=phase, **environment)
            if phase == "kill" and result in (-9, 247, 137):
                result = headless(project, "tools/qa159/dragon_hunt.gd", directory,
                                  QA159_DRAGON_PHASE="continue", **environment)
            elif phase == "kill":
                print(f"QA159 expected SIGKILL; observed exit {result}", flush=True)
                result = 1
            results.append(result)
    else:
        results = run_checks(project, output)
    print(f"QA159 GROUP {args.group} processes={len(results)} nonzero={sum(bool(code) for code in results)}", flush=True)
    return int(any(results))


if __name__ == "__main__":
    raise SystemExit(main())
