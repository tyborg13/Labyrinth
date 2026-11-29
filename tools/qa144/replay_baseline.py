#!/usr/bin/env python3
"""Replay a saved campaign command against an archived patch-4 project."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", type=Path, required=True)
    parser.add_argument("--command", type=Path, required=True)
    parser.add_argument("--stop-after", type=int, default=0)
    parser.add_argument("--output-dir", type=Path, required=True)
    args = parser.parse_args()
    project = args.project.resolve()
    output = args.output_dir.resolve()
    output.mkdir(parents=True, exist_ok=False)
    shutil.copytree(ROOT / "tools/qa144", project / "tools/qa144", dirs_exist_ok=True)
    recorded = json.loads(args.command.read_text())
    command = recorded["argv"].copy()
    command[1] = str(ROOT / "tools/godot_task_runner.py")
    command[2:2] = ["--project", str(project)]
    command[command.index("--path") + 1] = str(project)
    command[command.index("--output-dir") + 1] = str(output)
    if args.stop_after:
        command.extend(("--stop-after", str(args.stop_after)))
    provenance = {"argv": command, "cwd": str(ROOT), "env": recorded["env"],
                  "production_revision": "e028832ed"}
    (output / "command.json").write_text(json.dumps(provenance, indent=2) + "\n")
    env = {**os.environ, **recorded["env"], "PYTHONDONTWRITEBYTECODE": "1"}
    with (output / "godot.log").open("w") as log:
        code = subprocess.run(command, cwd=ROOT, env=env, stdout=log,
                              stderr=subprocess.STDOUT, check=False).returncode
    summary = output / "summary.json"
    outcome = json.loads(summary.read_text()).get("outcome") if summary.exists() else None
    print(f"QA144 PATCH 4 REPLAY exit={code} outcome={outcome}")
    return code


if __name__ == "__main__":
    raise SystemExit(main())
