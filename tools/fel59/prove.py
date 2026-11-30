#!/usr/bin/env python3
"""Replay the release and working-tree fights headlessly and verify their draw traces."""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import subprocess
import sys

from verify_trace import analyze


ROOT = Path(__file__).resolve().parents[2]
RELEASE = "4936e0cae"
PROBE = "tools/fel59/replay.gd"
FPS = 60
SIZE = "1920x1080"
SEED = 83
POSITIONS = "3:2,2:3,5:3,4:4,6:2"
HERO_POSITION = "3:6"
FIXTURES = {
    "earth": ("tharokh", "bile_bloomer,burrow_grub,briar_weaver,stoneback_mite,crawler", "stoneback_mite"),
    "lightning": ("zekarion", "lightning_wisp,arc_thrall,storm_capacitor,harrier,acolyte", "lightning_wisp"),
}
BASELINE_SCRIPTS = ["board_occlusion_silhouettes.gd", "combat_board_view.gd"]
MODES = (
    ("release", "earth"), ("branch", "earth"),
    ("release", "lightning"), ("branch", "lightning"),
    ("reduced", "earth"), ("open", "lightning"),
)


def fight_args(fixture: str) -> list[str]:
    biome, roster, _ = FIXTURES[fixture]
    return [
        "--label", fixture, "--seed", str(SEED), "--biome", biome,
        "--enemy-types", roster, "--enemy-positions", POSITIONS, "--player-position", HERO_POSITION,
    ]


def record(output: Path, mode: str, fixture: str) -> tuple[Path, int]:
    evidence = output / f"{mode}-{fixture}"
    env = {
        **os.environ,
        "LABYRINTH_CEL_LOOK": "all",
        "LABYRINTH_REAL_FIGHT_CAPTURE_OUTPUT": str(evidence),
        "FEL59_BASELINE_SOURCES": str(output / "release-sources") if mode == "release" else "",
        "FEL59_REDUCED": str(int(mode == "reduced")),
        "FEL59_OPEN": str(int(mode == "open")),
    }
    command = [
        sys.executable, "tools/godot_task_runner.py", "--task-id", "fel-59", "--stream", "--",
        "godot", "--headless", "--fixed-fps", str(FPS), "--resolution", SIZE, "--path", ".",
        "--script", PROBE, "--", "--validate-only", *fight_args(fixture),
    ]
    log = evidence.with_suffix(".log")
    with log.open("w") as stream:
        result = subprocess.run(command, env=env, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT)
    print(f"FEL59 RUN mode={mode} fixture={fixture} rc={result.returncode} log={log}", flush=True)
    return evidence / f"{fixture}.json", result.returncode


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output_dir", type=Path, help="Fresh evidence directory under output/")
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--analyze-only", action="store_true", help="Verify an existing replay's manifests")
    args = parser.parse_args()
    output = args.output_dir.resolve()
    if not output.is_relative_to(ROOT / "output"):
        parser.error("use an evidence directory under the project's output/")
    if not args.analyze_only:
        output.mkdir(parents=True)
        sources = output / "release-sources"
        sources.mkdir()
        for filename in BASELINE_SCRIPTS:
            source = subprocess.check_output(["git", "show", f"{RELEASE}:scripts/{filename}"], cwd=ROOT)
            (sources / filename).write_bytes(source)
        with ThreadPoolExecutor(max_workers=args.jobs) as pool:
            futures = [pool.submit(record, output, mode, fixture) for mode, fixture in MODES]
            if any(code for _, code in [future.result() for future in futures]):
                return 1
    return analyze(output, {fixture: values[2] for fixture, values in FIXTURES.items()})


if __name__ == "__main__":
    sys.exit(main())
