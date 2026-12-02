#!/usr/bin/env python3
"""Run one QA163 framebuffer proof on a display-enabled Mac."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
SIZE = "1920x1080"
STARTUP_TIMEOUT = 90
REGION = {"rect": [300, 180, 1320, 700], "min_luma_range": 40, "min_luma_stdev": 3}
DEATH_CASES = (
    "melee", "capacitor_arc", "enemy_death_burst", "fire_start", "health_cost",
    "deferred_death", "wind", "title_continue",
)
PROOFS = {
    "shock": ("tools/qa163/shock.gd", 180, ("shock-waiting.png", "shock-waiting-details.png", "shock-due.png")),
    "deaths": ("tools/qa163/death_paths.gd", 240, tuple(
        f"{case}-{phase}.png" for case in DEATH_CASES for phase in ("impact", "held", "recap"))),
    "impacts": ("tools/qa163/impact_coverage.gd", 150, (
        "lob-empty-contact.png", "ice-empty-contact.png", "lob-burst-contact.png",
        "ice-burst-contact.png", "lob-burst-dissolve.png", "ice-burst-dissolve.png")),
    "fallback": ("tools/qa163/impact_tail.gd", 100, ("fallback-lob-arc-1.png", "fallback-lob-arc-2.png")),
    "chips": ("tools/qa163/chip_chain.gd", 180, tuple(
        f"chip-{label}.png" for label in ("normal-hit", "refraction", "meteorfall", "continue", "burst-chain"))),
    "opening": ("tools/qa159/opening_probe.gd", 240, (
        "dialogue-1.png", "dialogue-5.png", "map-title.png", "map-dragon.png", "map-return.png",
        "phase-select_player.png", "phase-complete.png")),
    "growth": ("tools/qa163/growth_tour.gd", 300, tuple(
        f"s{section}-*-{boundary}.png" for section in range(1, 7)
        for boundary in ("section-entry", "dragon-entry", "dragon-exit"))),
}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("case", choices=PROOFS)
    parser.add_argument("--output-dir", required=True, type=Path)
    args = parser.parse_args()
    output = args.output_dir.resolve()
    output.mkdir(parents=True, exist_ok=False)
    script, timeout, patterns = PROOFS[args.case]
    contract = output / "proof-contract.json"
    contract.write_text(json.dumps({
        "min_images": len(patterns), "expected_sizes": [SIZE],
        "required_images": [{"pattern": pattern, "regions": [REGION]} for pattern in patterns],
    }, indent=2) + "\n")
    environment = {**os.environ, "QA163_OUTPUT": str(output), "LABYRINTH_CEL_LOOK": "all"}
    if args.case == "opening":
        environment.update(QA159_OUTPUT=str(output), QA159_OPENING_CASE="guided", LABYRINTH_DEMO="1")
    command = [sys.executable, "-B", "tools/visual_probe_runner.py", script,
               "--task-id", "qa-163", "--no-headless", "--display-driver", "macos", "--audio-driver", "Dummy",
               "--startup-timeout", str(STARTUP_TIMEOUT), "--timeout", str(timeout), "--expect-size", SIZE,
               "--proof-contract", str(contract), "--result-manifest", str(output / "proof.json")]
    return subprocess.run(command, cwd=ROOT, env=environment, check=False).returncode

if __name__ == "__main__":
    raise SystemExit(main())
