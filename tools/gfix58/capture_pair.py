#!/usr/bin/env python3
"""Capture the crowded dragon with the release and candidate solvers."""

import argparse
import os
from pathlib import Path
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[2]
BASELINE = "c809793e4"
SOLVER = Path("scripts/intent_chip_placement.gd")
PROBE = "res://tools/gfix58/dragon_crowded_probe.gd"
CONTRACT = "tools/gfix58/capture_contract.json"


def stage_baseline(project):
    # Both runs use current production assets and import artifacts. Only the
    # baseline solver is a private copy, recovered from its committed blob.
    for entry in ROOT.iterdir():
        if entry.name not in {".git", ".godot", "override.cfg", "scripts"}:
            (project / entry.name).symlink_to(entry)
    for directory, omit in [
        ("scripts", {SOLVER.name}),
        (".godot", {"editor", "program_suite_imports.json"}),
    ]:
        (project / directory).mkdir()
        for entry in (ROOT / directory).iterdir():
            if entry.name not in omit:
                (project / directory / entry.name).symlink_to(entry)
    (project / SOLVER).write_bytes(
        subprocess.check_output(["git", "show", f"{BASELINE}:{SOLVER.as_posix()}"], cwd=ROOT)
    )


def run(project, label, output, check_only):
    image = output / f"dragon_crowded_{label}_1920x1080.png"
    if check_only:
        command = [
            "python3", "tools/godot_task_runner.py", "--task-id", "gfix-58", "--stream",
            "--project", str(project), "--", "godot", "--headless", "--path", str(project),
            "--script", PROBE, "--", label, str(image), "--check-only",
        ]
    else:
        command = [
            "python3", "tools/visual_probe_runner.py", "--task-id", "gfix-58",
            "--project", str(project), "--no-headless", "--display-driver", "macos",
            "--audio-driver", "Dummy", "--expect-size", "1920x1080", "--proof-contract", CONTRACT,
            "--result-manifest", str(output / f"{label}-runner.json"),
            PROBE, "--", label, str(image),
        ]
    subprocess.run(command, cwd=ROOT, env={**os.environ, "LABYRINTH_CEL_LOOK": "all"}, check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, required=True)
    parser.add_argument("--check-only", action="store_true")
    args = parser.parse_args()
    destination = args.output_dir.resolve()
    destination.mkdir(parents=True, exist_ok=False)
    with tempfile.TemporaryDirectory(prefix="gfix58-capture-") as scratch:
        baseline = Path(scratch)
        stage_baseline(baseline)
        run(baseline, "before", destination, args.check_only)
    run(ROOT, "after", destination, args.check_only)
