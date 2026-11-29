#!/usr/bin/env python3
"""Verify the retained Iskaldra source bindings and replay both approved paintings."""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
JOB = ROOT / "spec/art_identity/adoptions/iskaldra"
CASE = ROOT / "experiments/cutouts/iskaldra/v03"
GATE = ROOT / "tools/art_identity_gate.py"
SHOWCASE = ROOT / "tools/dfx03/showcase/fronts.json"


def gate(*args):
    subprocess.run([sys.executable, str(GATE), *map(str, args)], cwd=ROOT, check=True)


def main():
    for view in ("front", "rear"):
        gate("check", "--kit", JOB / view / "kit.json")


if __name__ == "__main__":
    main()
