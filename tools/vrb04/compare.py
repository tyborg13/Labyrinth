"""Run the same headless witnesses on the release snapshot and task worktree."""

from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import runpy
import shutil
import sys
import tempfile


ROOT = Path(__file__).resolve().parents[2]
BASELINE = "3d6478f26"
TASK_BASE = "48be175fa"
PROBE_DIR = Path("tools/vrb04")
PROBES = {
    "expend": PROBE_DIR / "expend_digest.gd",
    "dial": PROBE_DIR / "dial_receipts.gd",
    "outcomes": Path("tools/vrb03/outcomes.gd"),
    "presentation": PROBE_DIR / "presentation.gd",
}
PARALLEL_RUNS = 4
MATCH_PREFIXES = {
    "expend": ("EXPEND ",),
    "dial": ("DIAL ",),
    "outcomes": ("AB digest ",),
}


def main():
    before_fix = sys.argv[1:] == ["--before-fix"]
    if sys.argv[1:] and not before_fix:
        raise SystemExit("usage: compare.py [--before-fix]")
    # Reuse vrb-03's runner and snapshot overlay. The snapshot reads tracked
    # release bytes for each difference, and borrows the task's import cache.
    sys.dont_write_bytecode = True
    helpers = runpy.run_path(str(ROOT / "tools/vrb03/compare.py"))
    settings = helpers["release_project"].__globals__
    settings.update(RELEASE=BASELINE, TASK_ID="vrb-04")
    directory = Path(tempfile.mkdtemp(prefix="vrb04-proof-", dir=ROOT / ".godot"))
    print(f"Proof logs at {directory}", flush=True)
    release = directory / "release"
    helpers["release_project"](release)
    outcomes = PROBES["outcomes"]
    shutil.copyfile(ROOT / outcomes, release / outcomes)
    paths = {"release": release, "branch": ROOT}
    if before_fix:
        paths["branch"] = directory / "task-base"
        settings["RELEASE"] = TASK_BASE
        helpers["release_project"](paths["branch"])
    with ThreadPoolExecutor(max_workers=PARALLEL_RUNS) as jobs:
        pending = {
            (label, probe): jobs.submit(
                helpers["godot"], project, directory, f"{label}-{probe}", script,
                expected_exit=int(before_fix and label == "branch" and probe in {"expend", "dial"}),
            )
            for label, project in paths.items()
            for probe, script in PROBES.items()
        }
        outputs = {key: job.result().splitlines() for key, job in pending.items()}
    mismatches = []
    for probe, prefixes in MATCH_PREFIXES.items():
        release_lines = [line for line in outputs["release", probe] if line.startswith(prefixes)]
        branch_lines = [line for line in outputs["branch", probe] if line.startswith(prefixes)]
        if probe == "outcomes":
            # vrb-03 fingerprints approved presentation logs separately.
            release_lines = [line.split(" log_steps=")[0] for line in release_lines]
            branch_lines = [line.split(" log_steps=")[0] for line in branch_lines]
        for label in paths:
            for line in outputs[label, probe]:
                if line.startswith(("EXPEND digest ", "DIAL ", "AB digest ")):
                    print(f"{label} {line}")
        if not release_lines or release_lines != branch_lines:
            mismatches.append(probe)
    for label in paths:
        for line in outputs[label, "presentation"]:
            if line.startswith(("PANELS ", "ABILITY ", "RELIC COPY ", "TEXT TERMS ", "CATALOG ")):
                print(f"{label} {line}")
    expected = ["expend", "dial"] if before_fix else []
    if mismatches != expected:
        raise SystemExit(f"VRB04 comparison failed: mismatches={mismatches}, expected={expected}")
    print(f"VRB04 comparison PASS mismatches={mismatches}")


if __name__ == "__main__":
    main()
