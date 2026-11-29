#!/usr/bin/env python3
"""Run the dossier replay and check Godot's exit log."""
import argparse
import os
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
SEED = 151101
FIXED_FPS = 120
MARKERS = ("ObjectDB instances leaked at exit", "resources still in use at exit")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", type=Path, default=ROOT)
    parser.add_argument("--output-dir", type=Path, required=True)
    parser.add_argument("--runs", type=int, choices=(1, 3), default=1)
    parser.add_argument("--expect-markers", type=int, choices=(0, 2), default=0)
    parser.add_argument("--force-miss", action="store_true", help="Verify failure when no pending turn is sampled.")
    args = parser.parse_args()
    project = args.project.resolve()
    output = args.output_dir.resolve()
    output.mkdir(parents=True, exist_ok=False)
    log_path = output / "godot.log"
    command = [
        sys.executable, str(ROOT / "tools/godot_task_runner.py"),
        "--project", str(project), "--task-id", "qa-152", "--stream", "--",
        "godot", "--headless", "--verbose", "--fixed-fps", str(FIXED_FPS), "--path", ".",
        "--script", "tools/qa152/lifetime.gd", "--", "--seed", str(SEED),
        "--output-dir", str(output), "--demo", "true", "--profile-runs", str(args.runs),
    ]
    with log_path.open("w") as log:
        result = subprocess.run(command, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT,
                                env={**os.environ, "LABYRINTH_CEL_LOOK": "off", "LABYRINTH_DEMO": "1",
                                     "QA152_FORCE_MISS": str(int(args.force_miss)),
                                     "QA152_PATCH6_CONTROL": str(int(args.expect_markers == 2))},
                                check=False)
    log = log_path.read_text()
    for line in log.splitlines():
        if (line.startswith(("QA152 LEAK", "Resource still in use:"))
                or any(marker in line for marker in MARKERS)):
            print(line)
    markers = sum(marker in log for marker in MARKERS)
    print(f"QA152 LEAK markers={markers}")
    print(f"QA152 LEAK log={log_path}")
    replayed = f"QA152 LEAK replay_complete runs={args.runs}" in log
    retired_counts = re.findall(r"^QA152 LEAK sample=\d+ retired_objects_live=(\d+) ", log, re.MULTILINE)
    expected_retention = (retired_counts == ["0"] * args.runs if args.expect_markers == 0
                          else len(retired_counts) == args.runs and int(retired_counts[-1]) > 0)
    pending = re.findall(r"^QA152 LEAK pending_turn run=(\d+) stage=(\w+) turn_pending=true$", log, re.MULTILINE)
    if args.expect_markers == 2:
        pending = re.findall(r"^QA152 LEAK legacy_cursor_local run=(\d+) stage=(\w+) turn_id=-?[1-9]\d*$",
                             log, re.MULTILINE)
    expected = [(str(run), stage) for run in range(1, args.runs + 1)
                for stage in ("before_resume", "after_resume")]
    witnessed = pending == expected
    if not witnessed and not result.returncode:
        missing = next((item for item in expected if item not in pending), None)
        if missing:
            run, stage = missing
            print(f"QA152 LEAK pending_turn_missing run={run} stage={stage} reason=invalid_witness")
    if result.returncode or not replayed or markers != args.expect_markers or not expected_retention or not witnessed:
        print("QA152 LEAK RESULT: FAIL", file=sys.stderr)
        return 1
    print("QA152 LEAK RESULT: PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
