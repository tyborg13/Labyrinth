"""Mount temporary projects for the round-3 regressions and dry motion control."""
import argparse
import json
import os
from pathlib import Path
from statistics import mean
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True

import counts
import cpu_probe
import smoke_probe

ROOT = counts.ROOT
RUNNER = (sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-43", "--stream", "--", "godot", "--headless")
REV = "12d6b2c04"
MOTION_CONTROL = '''extends RefCounted

const Clock = preload("res://tools/fel43/smoke_clock.gd")

func begin() -> void:
	Clock.totals = {}

func before_predraw() -> void:
	pass

func ordinary_draw(_root: Window) -> void:
	pass

func finish(_board: Control) -> Dictionary:
	return Clock.totals
'''


def run(project, probe, log):
    command = (*RUNNER, "--path", str(project), "--script", "res://tools/fel43/" + probe)
    with log.open("w") as output:
        result = subprocess.run(command, cwd=ROOT, stdout=output, stderr=subprocess.STDOUT)
    for line in log.read_text().splitlines():
        if line.startswith("FEL43 "):
            print(line, flush=True)
    return result.returncode


def hardening(root, output):
    for side, revision in (("r3", REV), ("v2", None)):
        project = root / side
        cpu_probe.mount(project, revision)
        config = project / "project.godot"
        config.unlink()
        config.write_text((ROOT / "project.godot").read_text() + "\n[threading]\n\nworker_pool/max_threads=1\n")
        for script in smoke_probe.SCRIPTS:
            data = (subprocess.check_output(["git", "show", f"{revision}:{script}"], cwd=ROOT)
                    if revision else (ROOT / script).read_bytes())
            (project / script).write_bytes(data)
        log = output / f"hardening-{side}.log"
        exit_code = run(project, "v2_hardening.gd", log)
        failures = 0 if side == "v2" else 3
        if exit_code != (failures > 0) or f"checks=3 failures={failures}" not in log.read_text():
            raise SystemExit(f"Unexpected hardening result in {log}")


def fix_repros(root, output):
    for side, revision, failures in (("v2", "a9542871e", 3), ("v2r1", None, 0)):
        project = root / side
        cpu_probe.mount(project, revision)
        for path in smoke_probe.SCRIPTS:
            code = (subprocess.check_output(["git", "show", f"{revision}:{path}"], cwd=ROOT)
                    if revision else (ROOT / path).read_bytes())
            (project / path).write_bytes(code)
        log = output / f"repros-{side}.log"
        code = run(project, "v2r1_repros.gd", log)
        if code != int(failures > 0) or f"checks=3 failures={failures}" not in log.read_text():
            raise SystemExit(f"Unexpected repro result in {log}")


def regressions(root, output):
    project = root / "regressions"
    counts.mount(project, "branch")
    for round_number in (1, 2):
        log = output / f"round{round_number}.log"
        if run(project, f"round{round_number}_probe.gd", log):
            raise SystemExit(f"Check failed, see {log}")


def motion_control(root, output, fixture):
    project = root / "base"
    smoke_probe.mount(project, ROOT.with_name("qa-151"))
    (project / "fel43_motion_control.gd").write_text(MOTION_CONTROL)
    archive = output / "motion-base.json"
    command = (*RUNNER, "--fixed-fps", "60", "--path", str(project), "--script", "res://tools/fel43/motion.gd",
               "--", str(fixture), str(archive), str(ROOT / "tools/fel37/encounter.gd"), "res://fel43_motion_control.gd")
    log = output / "motion-base.log"
    env = {**os.environ, "LABYRINTH_FEL43_PROFILE": "1", "LABYRINTH_CEL_LOOK": "all", "LABYRINTH_FEL43_SMOKE_CPU": "1"}
    with log.open("w") as output_file:
        subprocess.run(command, cwd=ROOT, env=env, stdout=output_file, stderr=subprocess.STDOUT, check=True)
    for name, case in json.loads(archive.read_text())["cases"].items():
        elapsed = mean(sum(frame.get(label, 0) for label in smoke_probe.TOP_LEVEL) for frame in case["counts"])
        print(f"FEL43 MOTION_BASE {name} frames={case['frames']} total_ms/frame={elapsed / 1000:.3f}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--motion-control", type=Path, metavar="FIXTURE")
    parser.add_argument("--fix-repros", action="store_true")
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    smoke_probe.SCRATCH.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="checks-", dir=smoke_probe.SCRATCH) as scratch:
        root = Path(scratch)
        if args.motion_control:
            motion_control(root, output, args.motion_control.resolve())
        elif args.fix_repros:
            fix_repros(root, output)
        else:
            hardening(root, output)
            regressions(root, output)


if __name__ == "__main__":
    main()
