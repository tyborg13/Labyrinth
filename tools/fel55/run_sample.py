#!/usr/bin/env python3
"""Run the same three-round director fixtures against either source revision."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
FIXTURES = json.loads((HERE / "fixtures.json").read_text())
PROBE = "tools/fel55/sample.gd"
FPS = "60"
ROUNDS = "3"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("fixture", choices=FIXTURES)
    parser.add_argument("output", type=Path)
    parser.add_argument("--windowed", action="store_true")
    parser.add_argument("--reduced-motion", action="store_true")
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    env = {
        **os.environ, "CLIP_ROUNDS": ROUNDS, "LABYRINTH_CEL_LOOK": "all",
        "LABYRINTH_REAL_FIGHT_CAPTURE_OUTPUT": str(output),
        "FEL55_REDUCED_MOTION": "1" if args.reduced_motion else "0",
    }
    flags = ["--label", args.fixture, "--seed", "83", *FIXTURES[args.fixture], "--player-position", "3:6"]
    if args.windowed:
        command = [
            sys.executable, "tools/visual_probe_runner.py", "--no-headless", "--display-driver", "macos",
            "--audio-driver", "Dummy", "--timeout", "280", "--task-id", "fel-55",
            "--proof-contract", "tools/fel55/proof.json", "--result-manifest", str(output / "visual.json"),
            PROBE, "--", *flags,
        ]
        return subprocess.call(command, cwd=ROOT, env=env)
    command = [
        sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-55", "--stream", "--",
        "godot", "--headless", "--max-fps", FPS,
        "--path", ".", "--script", PROBE, "--", "--validate-only", *flags,
    ]
    return subprocess.call(command, cwd=ROOT, env=env)


if __name__ == "__main__":
    sys.exit(main())
