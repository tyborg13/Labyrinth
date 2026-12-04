#!/usr/bin/env python3
"""Replay the original fel-90 tapes without modifying the census or captures."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import subprocess
import sys

WORKERS = 4
TAPES = ("fixtures", *(f"seed-{seed:02}" for seed in range(1, 21)))
SCRIPTS = {
    "before": ("tools/fel90/measure.gd", "FEL90 MEASURE PASS"),
    "after": ("tools/fel94/single_target_check.gd", "FEL94 REPLAY PASS"),
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("phase", choices=SCRIPTS)
    parser.add_argument("--tapes", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--only", choices=TAPES, nargs="+")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    script, success = SCRIPTS[args.phase]

    def run(name):
        log = args.output / f"{name}.log"
        command = [
            sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-94", "--stream",
            "--", "godot", "--headless", "--path", ".", "--script", script, "--",
            "--input", str(args.tapes / f"{name}.bin"),
            "--output", str(args.output / f"{name}.jsonl"),
        ]
        with log.open("w") as handle:
            result = subprocess.run(command, stdout=handle, stderr=subprocess.STDOUT,
                                    env={**os.environ, "LABYRINTH_CEL_LOOK": "all"})
        evidence = next((line for line in log.read_text().splitlines() if line.startswith(success)), "")
        print(f"{name} {evidence or f'FAIL ({result.returncode}) {log}'}", flush=True)
        return result.returncode == 0 and bool(evidence)

    with ThreadPoolExecutor(max_workers=WORKERS) as pool:
        return 0 if all(list(pool.map(run, args.only or TAPES))) else 1


if __name__ == "__main__":
    raise SystemExit(main())
