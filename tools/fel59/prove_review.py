#!/usr/bin/env python3
"""Compare round-one replays against release, the reviewed commit, and the working tree."""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
from itertools import zip_longest
import json
import os
from pathlib import Path
import subprocess
import sys

from prove import BASELINE_SCRIPTS, FPS, RELEASE, ROOT, SIZE, fight_args


REVISIONS = {"release": RELEASE, "base": "81477ce1f", "branch": ""}
ARRIVALS = ("arrival_reinforcement", "arrival_summon", "arrival_split")


def record(output: Path, name: str, revision: str) -> dict:
    run_dir = output / name
    env = {
        **os.environ, "LABYRINTH_CEL_LOOK": "off",
        "LABYRINTH_REAL_FIGHT_CAPTURE_OUTPUT": str(run_dir),
        "FEL59_BASELINE_SOURCES": "", "FEL59_REDUCED": "0", "FEL59_OPEN": "0",
    }
    if revision:
        sources = output / f"{name}-sources"
        sources.mkdir()
        for filename in BASELINE_SCRIPTS:
            source = subprocess.check_output(["git", "show", f"{revision}:scripts/{filename}"], cwd=ROOT)
            (sources / filename).write_bytes(source)
        env["FEL59_BASELINE_SOURCES"] = str(sources)
    command = [
        sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-59", "--stream", "--",
        "godot", "--headless", "--fixed-fps", str(FPS), "--resolution", SIZE, "--path", ".",
        "--script", "tools/fel59/review_replay.gd", "--", "--validate-only", *fight_args("earth"),
    ]
    log = run_dir.with_suffix(".log")
    with log.open("w") as stream:
        result = subprocess.run(command, env=env, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT)
    print(f"FEL59 R1 RUN mode={name} rc={result.returncode} log={log}", flush=True)
    if result.returncode:
        raise RuntimeError(f"{name} replay failed; see {log}")
    return json.loads((run_dir / "earth.json").read_text())["fel59_r1"]


def match_count(old: list, new: list) -> tuple[int, int]:
    return sum(a == b for a, b in zip_longest(old, new, fillvalue=object())), max(len(old), len(new))


def count_text(rows: list[dict], arrival: bool) -> int:
    return sum("text" in row and (not arrival or row["arrival"]) for row in rows)


def verify(data: dict) -> bool:
    passed = True
    for case in (*ARRIVALS, "hidden_death"):
        release, base, branch = (data[mode][case]["bars"] for mode in REVISIONS)
        arrival = case in ARRIVALS
        old_text, base_text, new_text = (count_text(rows, arrival) for rows in (release, base, branch))
        # Hidden frames were blank on release. Compare text per frame and enforce
        # the explicit round-one requirement that the hidden frame itself be absent.
        if arrival:
            identical, count = match_count(release, branch)
            intended = any(r.get("arrival") and "frame_alpha" in r for r in release)
            intended &= any(not r.get("arrival") and "text" in r for r in branch)
            rim_identical, rim_frames = match_count(data["release"][case]["rim"], data["branch"][case]["rim"])
            intended &= rim_identical == rim_frames
            print(f"FEL59 R1 ARRIVAL RIM case={case} rim_identical={rim_identical}/{rim_frames}")
        else:
            identical, count = match_count([r.get("text") for r in release], [r.get("text") for r in branch])
            intended = not any(branch) and not any(data["branch"][case]["rim"])
        base_failed = old_text == 0 and base_text > 0
        branch_passed = new_text == 0 and identical == count and intended
        print(f"FEL59 R1 case={case} text_samples={new_text} release_identical={identical}/{count}"
              f" base={'FAIL' if base_failed else 'PASS'} branch={'PASS' if branch_passed else 'FAIL'}")
        print(f"FEL59 R1 COUNTS case={case} release_text={old_text} base_text={base_text} branch_text={new_text}"
              f" release_bar={sum('frame_alpha' in r for r in release)}"
              f" base_bar={sum('frame_alpha' in r for r in base)}"
              f" branch_bar={sum('frame_alpha' in r for r in branch)}")
        passed &= base_failed and branch_passed

    for case in ("live_summon", "live_split"):
        old, new = (data[mode][case] for mode in ("release", "branch"))
        identical, count = match_count(old["bars"], new["bars"])
        rims, frames = match_count(old["rim"], new["rim"])
        print(f"FEL59 R1 LIVE case={case} bar_identical={identical}/{count} rim_identical={rims}/{frames}")
        passed &= identical == count and rims == frames and count_text(new["bars"], False) > 0

    visible = data["branch"]["visible_eclipse_death"]
    text_samples = count_text(visible["bars"], False)
    rim_samples = sum(alpha > 0.0 for alpha in visible["rim"])
    print(f"FEL59 R1 VISIBLE ECLIPSE text_samples={text_samples} rim_samples={rim_samples}")
    passed &= text_samples > 0 and rim_samples > 10 and visible["rim"][-1] == 0.0

    old, base, new = (data[mode]["rim_arrival"]["rim"] for mode in REVISIONS)
    for frame, (release, reviewed, branch) in enumerate(zip_longest(old, base, new)):
        print(f"FEL59 R1 RIM frame={frame} release_alpha={release} base_alpha={reviewed} branch_alpha={branch}")
    identical, count = match_count(old, new)
    print(f"FEL59 R1 RIM SUMMARY rim_identical={identical}/{count}")
    passed &= identical == count and old != base and any(old)
    print(f"FEL59 R1 {'PASS' if passed else 'FAIL'}")
    return passed


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output_dir", type=Path)
    parser.add_argument("--analyze-only", action="store_true")
    args = parser.parse_args()
    output = args.output_dir.resolve()
    if not output.is_relative_to(ROOT / "output"):
        parser.error("use an evidence directory under the project's output/")
    if args.analyze_only:
        data = {name: json.loads((output / name / "earth.json").read_text())["fel59_r1"] for name in REVISIONS}
    else:
        output.mkdir(parents=True)
        with ThreadPoolExecutor(max_workers=len(REVISIONS)) as pool:
            runs = {name: pool.submit(record, output, name, revision) for name, revision in REVISIONS.items()}
            data = {name: run.result() for name, run in runs.items()}
    return int(not verify(data))


if __name__ == "__main__":
    sys.exit(main())
