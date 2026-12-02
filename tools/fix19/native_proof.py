#!/usr/bin/env python3
"""Capture the four fix-19 intent cases in the real run scene."""
import argparse
import os
from pathlib import Path
import subprocess
import sys
from proof import HERE, ROOT

SIZE = "1920x1080"
STARTUP_TIMEOUT = 90
CAPTURE_TIMEOUT = 180


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("case", choices=("shock",))
    parser.add_argument("--output-dir", type=Path, required=True)
    args = parser.parse_args()
    output = args.output_dir.resolve()
    output.mkdir(parents=True, exist_ok=False)
    env = {**os.environ, "FIX19_CAPTURE_OUTPUT": str(output), "LABYRINTH_CEL_LOOK": "all"}
    command = [
        sys.executable, "-B", "tools/visual_probe_runner.py", "tools/fix19/intent_capture.gd",
        "--task-id", "fix-19", "--no-headless", "--display-driver", "macos",
        "--audio-driver", "Dummy", "--startup-timeout", str(STARTUP_TIMEOUT),
        "--timeout", str(CAPTURE_TIMEOUT), "--expect-size", SIZE,
        "--proof-contract", str(HERE / "shock_proof_contract.json"),
        "--result-manifest", str(output / "proof.json"),
    ]
    return subprocess.run(command, cwd=ROOT, env=env, check=False).returncode


if __name__ == "__main__":
    sys.exit(main())
