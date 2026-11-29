#!/usr/bin/env python3
"""Run the three release suites under concurrent headless load."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
SUITES = {
    "empower": ("tests/suites/full_scene_empower_feedback_program.gd", "TEST RESULT: PASS"),
    "hand_flow": ("tests/card_draw_hand_flow_test.gd", "CARD DRAW HAND FLOW TEST RESULT: PASS"),
    "warband": ("tests/warband_ui_test.gd", "Warband UI semantics: 0 failures"),
}
REPETITIONS = 5
WORKERS = 2


def run(name, attempt, output):
    script, expected = SUITES[name]
    log_path = output / f"{name}-{attempt}.log"
    env = os.environ.copy()
    if name == "hand_flow":
        env["HOV_01_PROOF_DIR"] = str(output / f"hover-{attempt}")
    command = [
        sys.executable, "tools/godot_task_runner.py", "--task-id", "qa-150", "--stream", "--",
        "godot", "--headless", "--path", ".", "--script", script,
    ]
    with log_path.open("w") as log:
        result = subprocess.run(command, cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT)
    passed = result.returncode == 0 and expected in log_path.read_text().splitlines()
    print(f"QA150 RUN {name} {attempt}/{REPETITIONS} {'PASS' if passed else 'FAIL'} {log_path}", flush=True)
    return name, passed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="fresh directory for suite logs and hover traces")
    output = parser.parse_args().output.resolve()
    output.mkdir(parents=True)
    (output / ".gdignore").touch()
    counts = dict.fromkeys(SUITES, 0)
    with ThreadPoolExecutor(max_workers=WORKERS) as pool:
        jobs = [
            pool.submit(run, name, attempt, output)
            for attempt in range(1, REPETITIONS + 1)
            for name in SUITES
        ]
        for job in jobs:
            name, passed = job.result()
            counts[name] += passed
    passed = all(count == REPETITIONS for count in counts.values())
    summary = " ".join(f"{name}={count}/{REPETITIONS}" for name, count in counts.items())
    print(f"QA150 SUITES {summary} {'PASS' if passed else 'FAIL'}")
    return 0 if passed else 1


if __name__ == "__main__":
    raise SystemExit(main())
