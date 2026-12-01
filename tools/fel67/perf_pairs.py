"""Measure the four-Rubble Craghide board in A/B, B/A and A/B order."""
import argparse
import json
import math
import os
from pathlib import Path
import statistics
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
ORDERS = ("AB", "BA", "AB")
PROBE_TIMEOUT_SECONDS = 120
MATCH_FIELDS = ("engine", "renderer", "size", "ui_scale", "seed", "rubble_tiles", "ground_mode")
METRICS = ("frame_us", "submit_us")
ENV = {**os.environ, "LABYRINTH_CEL_LOOK": "all"}


def run_arm(project, output, candidate):
    output.mkdir()
    command = [
        sys.executable, str(ROOT / "tools/visual_probe_runner.py"), "--project", str(project),
        "--task-id", "fel-67", "--no-headless", "--display-driver", "macos", "--audio-driver", "Dummy",
        "--timeout", str(PROBE_TIMEOUT_SECONDS), "--min-images", "0",
        "--result-manifest", str(output / "runner.json"), str(ROOT / "tools/fel67/capture.gd"),
        "--", "--perf", f"--output={output}",
    ]
    if candidate:
        command.append("--candidate")
    subprocess.run(command, cwd=ROOT, env=ENV, check=True)
    return json.loads((output / "perf.json").read_text())


def summarize(samples):
    ordered = sorted(samples)
    if not ordered:
        raise ValueError("Empty performance sample")
    return {
        "samples": len(ordered),
        "p50": statistics.median(ordered),
        "p95": ordered[math.ceil(len(ordered) * 0.95) - 1],
        "p99": ordered[math.ceil(len(ordered) * 0.99) - 1],
    }


def summarize_pair(arms):
    for field in MATCH_FIELDS:
        if arms["A"][field] != arms["B"][field]:
            raise ValueError(f"Incompatible arms for {field}")
    if arms["A"]["size"] != [1920, 1080] or arms["A"]["ui_scale"] != 1.0 or len(arms["A"]["rubble_tiles"]) != 4:
        raise ValueError("Expected four Rubble tiles at 1920×1080 and 100% UI scale")
    summary = {arm: {metric: summarize(receipt["samples"][metric]) for metric in METRICS}
               for arm, receipt in arms.items()}
    if any(summary["A"][metric]["samples"] != summary["B"][metric]["samples"] for metric in METRICS):
        raise ValueError("Incompatible sample counts")
    return summary


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("release", type=Path, help="Separate release worktree")
    parser.add_argument("output", type=Path, help="Fresh result directory")
    args = parser.parse_args()
    release, output = args.release.resolve(), args.output.resolve()
    if release == ROOT or not (release / "project.godot").is_file():
        parser.error("Supply a separate release worktree")
    revision = subprocess.check_output(["git", "-C", str(release), "rev-parse", "HEAD"], text=True).strip()
    output.mkdir(parents=True)
    for project in (release, ROOT):
        subprocess.run([sys.executable, "tools/cel_look.py", "build", "--if-stale"], cwd=project, env=ENV, check=True)

    pairs = []
    for index, order in enumerate(ORDERS, 1):
        arms = {arm: run_arm(release if arm == "A" else ROOT, output / f"{index:02d}-{order}-{arm}", arm == "B") for arm in order}
        summary = summarize_pair(arms)
        pairs.append({"order": order, "arms": summary})
        print(f"FEL67 PAIR {index} {order} {json.dumps(summary, sort_keys=True)}", flush=True)
    (output / "pairs.json").write_text(json.dumps({"release": revision, "pairs": pairs}, indent=2) + "\n")


if __name__ == "__main__":
    main()
