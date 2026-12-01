"""Measure the same Craghide playback in A/B, B/A and A/B order."""
import argparse
import json
import math
import os
from pathlib import Path
import statistics
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
BASE = "c2e7774fc"
ORDERS = ("AB", "BA", "AB")
PROBE_TIMEOUT_SECONDS = 120


def run_arm(project, arm, output):
    output.mkdir(parents=True)
    command = [
        sys.executable, str(ROOT / "tools/visual_probe_runner.py"),
        "--project", str(project), "--task-id", "fel-66",
        "--no-headless", "--display-driver", "macos", "--audio-driver", "Dummy",
        "--timeout", str(PROBE_TIMEOUT_SECONDS), "--min-images", "0",
        "--result-manifest", str(output / "runner.json"),
        str(ROOT / "tools/fel66/capture.gd"), "--", "--perf", f"--output={output}",
    ]
    if arm == "A":
        command.append("--baseline")
    subprocess.run(command, cwd=ROOT, env={**os.environ, "LABYRINTH_CEL_LOOK": "all"}, check=True)
    return json.loads((output / "perf.json").read_text())


def summarize(receipt):
    summaries = {}
    for metric, samples in receipt["samples"].items():
        samples = sorted(samples)
        summaries[metric] = {
            "samples": len(samples),
            "p50": statistics.median(samples),
            "p95": samples[math.ceil(len(samples) * .95) - 1],
            "p99": samples[math.ceil(len(samples) * .99) - 1],
        }
    return summaries


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--release", required=True, type=Path, help=f"Clean release checkout at {BASE}")
    parser.add_argument("--output", required=True, type=Path, help="Fresh result directory")
    args = parser.parse_args()
    release, output = args.release.resolve(), args.output.resolve()
    revision = subprocess.check_output(["git", "-C", str(release), "rev-parse", "HEAD"], text=True).strip()
    dirty = subprocess.check_output(["git", "-C", str(release), "status", "--porcelain"], text=True)
    if release == ROOT or not revision.startswith(BASE) or dirty.strip():
        parser.error(f"--release must be a separate clean checkout at {BASE}")
    output.mkdir(parents=True)
    for project in (release, ROOT):
        subprocess.run([sys.executable, str(project / "tools/cel_look.py"), "build", "--if-stale"], cwd=project, check=True)

    pairs = []
    for index, order in enumerate(ORDERS, 1):
        arms = {}
        for arm in order:
            arms[arm] = run_arm(release if arm == "A" else ROOT, arm, output / f"{index:02d}-{order}-{arm}")
        for field in ("engine", "renderer", "size", "ui_scale"):
            if arms["A"][field] != arms["B"][field]:
                raise SystemExit(f"Incompatible pair {index} ({order}): {field}")
        summary = {arm: summarize(receipt) for arm, receipt in arms.items()}
        if any(row["samples"] != summary["B"][metric]["samples"] for metric, row in summary["A"].items()):
            raise SystemExit(f"Incompatible pair {index} ({order}): sample counts")
        pairs.append({"order": order, "arms": summary})
        print(f"FEL66 PAIR {index} {order} {json.dumps(summary, sort_keys=True)}", flush=True)
    (output / "pairs.json").write_text(json.dumps({"release": revision, "pairs": pairs}, indent=2) + "\n")


if __name__ == "__main__":
    main()
