#!/usr/bin/env python3
"""Record the director's t3melee comparison and validate both native captures."""
import json
from pathlib import Path
import subprocess
import sys

from headless_proof import FIXTURES, RELEASE, RELEASE_REV, ROOT

sys.path.insert(0, str(ROOT / "tools"))
from visual_probe_runner import load_proof_contract, validate_pngs

OUTPUT = Path("/private/tmp/labyrinth_codex/fel62-clips")
DIRECTOR_CLIP = ROOT / "spec/peer_benchmark/director_tools/real_fight_clip.py"
CONTRACT = Path(__file__).with_name("native_contract.json")
ROUNDS = 3


def main():
    release_head = subprocess.check_output(["git", "-C", RELEASE, "rev-parse", "HEAD"], text=True).strip()
    if not release_head.startswith(RELEASE_REV):
        sys.exit(f"Expected release {RELEASE_REV}, got {release_head}")
    seed, roster, positions, player = FIXTURES["t3melee"]
    for side, project in (("release", RELEASE), ("branch", ROOT)):
        clip = OUTPUT / side / "t3melee.mp4"
        clip.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(
            [
                sys.executable, str(DIRECTOR_CLIP), str(project), str(clip), str(ROUNDS),
                "--", "--seed", str(seed), "--enemy-types", roster,
                "--enemy-positions", positions, "--player-position", player,
            ],
            cwd=ROOT,
            check=True,
        )
        report = json.loads(clip.with_suffix(".json").read_text())
        if not report["ok"]:
            sys.exit(f"Native runner did not accept {clip}")
        frame = clip.parent / "t3melee_frames" / "clip.png"
        validate_pngs([frame], 1, [(1920, 1080)], load_proof_contract(str(CONTRACT)))
        fixture = json.loads(frame.with_suffix(".json").read_text())
        if not fixture["native_renderer"] or fixture["ui_scale"] != 1.0 or fixture["content_scale_factor"] != 1.0:
            sys.exit(f"Expected native 100% UI scale for {clip}")
        print(f"FEL62 NATIVE {side} 1920x1080 100% {clip}", flush=True)


if __name__ == "__main__":
    main()
