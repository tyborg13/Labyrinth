#!/usr/bin/env python3
"""Collect and measure the best-policy ladder through Section II."""
from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import shlex
import subprocess
import sys
import time

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from run_curve import ROOT, policy_hash, write_scores

TASK = "fel-90"
UNIT = ROOT / "tools/fel90"
WORKERS = 3
WORKER_TIMEOUT_SECONDS = 900
FULL_SAMPLE = 20
FALLBACK_SAMPLE = 10
CAPTURE_COUNT = 12


def run_probe(script: str, log: Path, *args: str) -> str:
    command = [
        sys.executable, "tools/godot_task_runner.py", "--task-id", TASK,
        "--timeout", str(WORKER_TIMEOUT_SECONDS), "--stream", "--", "godot",
        "--headless", "--path", ".", "--script", f"tools/fel90/{script}.gd", "--", *args,
    ]
    with log.open("w") as stream:
        completed = subprocess.run(command, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT,
                                   env={**os.environ, "LABYRINTH_CEL_LOOK": "all"})
    if completed.returncode:
        raise RuntimeError(f"{script} exited {completed.returncode}; see {log}")
    return log.read_text()


def collect(seed: int, scratch: Path, scores: Path) -> Path:
    name = f"seed-{seed:02}" if seed else "fixtures"
    raw = scratch / f"{name}.bin"
    log = scratch / f"{name}-collect.log"
    output = run_probe("collect", log, "--seed", str(seed), "--scores", str(scores),
                       "--output", str(raw))
    line = next((row for row in output.splitlines() if row.startswith(f"FEL90 COLLECT seed={seed} ")), None)
    if not line or not raw.stat().st_size:
        raise RuntimeError(f"Incomplete collection in {log}")
    print(line, flush=True)
    return raw


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ladder", action="store_true", required=True)
    parser.add_argument("--scratch", required=True, type=Path)
    parser.add_argument("--last-seed", type=int, choices=[FALLBACK_SAMPLE, FULL_SAMPLE], default=FULL_SAMPLE)
    parser.add_argument("--collect-only", action="store_true", help="Retain native turn snapshots for a later measurement")
    parser.add_argument("--measure-existing", action="store_true", help="Measure snapshots retained by --collect-only")
    args = parser.parse_args()
    scratch = args.scratch.resolve()
    started = time.monotonic()
    print("FEL90 COMMAND " + shlex.join(["python3", *sys.argv]), flush=True)
    seeds = range(1, args.last_seed + 1)
    if args.measure_existing:
        manifest = json.loads((scratch / "collection.json").read_text())
        if manifest["seeds"] != list(seeds) or manifest["policy_sha256"] != policy_hash():
            raise RuntimeError("Requested sample differs from the retained collection")
    else:
        scratch.mkdir(parents=True, exist_ok=False)
        frozen = policy_hash()
        scores = scratch / "card_scores.json"
        write_scores(scores)
        with ThreadPoolExecutor(max_workers=WORKERS) as pool:
            list(pool.map(lambda seed: collect(seed, scratch, scores), [0, *seeds]))
        if policy_hash() != frozen:
            raise RuntimeError("Frozen bot changed during collection")
        manifest = {"seeds": list(seeds), "policy_sha256": frozen,
                    "collection_wall_seconds": time.monotonic() - started}
        (scratch / "collection.json").write_text(json.dumps(manifest) + "\n")
    if args.collect_only:
        print(f"FEL90 COLLECTION PASS seeds=1–{args.last_seed} section_end=II "
              f"wall_seconds={manifest['collection_wall_seconds']:.3f}", flush=True)
        return
    from summarize import measure_and_publish
    count, fights = measure_and_publish(scratch, manifest, run_probe, WORKERS, CAPTURE_COUNT)
    wall = time.monotonic() - started
    if args.measure_existing:
        wall += manifest["collection_wall_seconds"]
    print(f"FEL90 CENSUS PASS seeds=1–{args.last_seed} section_end=II "
          f"fights={fights} states={count} wall_seconds={wall:.3f}", flush=True)


if __name__ == "__main__":
    main()
