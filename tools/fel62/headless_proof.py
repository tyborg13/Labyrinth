#!/usr/bin/env python3
"""Sample the real resolver on release or fel-62 and compare HUD geometry."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
RELEASE = ROOT.parent / "release"
EVIDENCE = Path("/private/tmp/labyrinth_codex/fel62-proof")
RELEASE_REV = "10f7b126b"
PROOF_FPS = 60
FIXTURES = {
    "t3melee": (83, "warden,warden,crawler,crawler,harrier", "2:4,4:4,3:3,5:3,4:1", "3:6"),
    "pillar_guard": (83, "warden,crawler,harrier", "4:3,5:3,4:1", "3:6"),
    "flank": (83, "warden,harrier,crawler,warden", "2:4,6:3,3:3,5:5", "3:6"),
}
FIRST_INTENTS = {"pillar_guard": "bulwark"}


def capture(side):
    project = RELEASE if side == "release" else ROOT
    if side == "release":
        actual = subprocess.check_output(["git", "-C", project, "rev-parse", "HEAD"], text=True).strip()
        if not actual.startswith(RELEASE_REV):
            sys.exit(f"Expected release {RELEASE_REV}, got {actual}")
    for name, (seed, roster, positions, player) in FIXTURES.items():
        output = EVIDENCE / side / name
        output.mkdir(parents=True, exist_ok=True)
        evidence = Path(tempfile.mkdtemp(prefix="run-", dir=output))
        command = [
            sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-62", "--stream",
            "--", "godot", "--headless", "--max-fps", str(PROOF_FPS), "--path", str(project),
            "--script", str(ROOT / "tools/fel62/fight_probe.gd"), "--",
            "--validate-only", "--label", "fight", "--seed", str(seed), "--enemy-types", roster,
            "--enemy-positions", positions, "--player-position", player,
        ]
        if name in FIRST_INTENTS:
            command += ["--enemy-intents", FIRST_INTENTS[name]]
        env = dict(os.environ, LABYRINTH_REAL_FIGHT_CAPTURE_OUTPUT=str(evidence), LABYRINTH_CEL_LOOK="all")
        with (evidence / "godot.log").open("w") as log:
            subprocess.run(command, cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT, check=True)
        if not (evidence / "geometry.json").exists():
            sys.exit(f"Missing geometry from {name}. See {evidence / 'godot.log'}")
        shutil.copyfile(evidence / "geometry.json", output / "geometry.json")
        print(f"Sampled {side}/{name} in {evidence}", flush=True)


def read_side(side):
    return {name: json.loads((EVIDENCE / side / name / "geometry.json").read_text()) for name in FIXTURES}


def orphan_count(fights):
    return sum(fight["orphans"] for fight in fights.values())


def describe(fights):
    return "home={:.3f}px seat={:.3f}px hidden={}".format(
        max(fight["worst_home"] for fight in fights.values()),
        max(fight["worst_seat"] for fight in fights.values()),
        sum(fight["hidden"] for fight in fights.values()),
    )


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("side", choices=("release", "branch"))
    parser.add_argument("--from-recordings", action="store_true")
    args = parser.parse_args()
    if not args.from_recordings:
        capture(args.side)
    before = read_side("release")
    baseline = orphan_count(before)
    print(f"FEL62 DISTANCE release {describe(before)}")
    if args.side == "release":
        print(f"FEL62 ORPHAN release={baseline} {'FAIL' if baseline else 'PASS'}")
        return int(baseline > 0)
    after = read_side("branch")
    patched = orphan_count(after)
    print(f"FEL62 DISTANCE branch {describe(after)}")
    covered = all(before[name]["hidden"] and after[name]["hidden"] for name in FIXTURES)
    pillar_frames = after["pillar_guard"]["pillar_guard_frames"]
    print(f"FEL62 COVERAGE fights={len(after)} pillar_guard_frames={pillar_frames}")
    orphan_ok = baseline > 0 and patched == 0 and covered and pillar_frames > 0
    print(f"FEL62 ORPHAN before={baseline} after={patched} {'PASS' if orphan_ok else 'FAIL'}")
    differences = 0
    frames = 0
    for name in FIXTURES:
        if len(before[name]["shown"]) != len(after[name]["shown"]):
            differences += 1
        for old, new in zip(before[name]["shown"], after[name]["shown"]):
            frames += 1
            differences += sum(old.get(key) != new.get(key) for key in old.keys() | new.keys())
    shown_ok = frames > 0 and differences == 0
    print(f"FEL62 SHOWN_SAME frames={frames} diff={differences} {'PASS' if shown_ok else 'FAIL'}")
    return int(not (orphan_ok and shown_ok))


if __name__ == "__main__":
    sys.exit(main())
