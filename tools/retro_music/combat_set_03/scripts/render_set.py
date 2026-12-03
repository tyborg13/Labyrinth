#!/usr/bin/env python3
"""Battle music set 3: render with the dragon-themes builder (approved Thorns v02 renderer family).

Usage (repository root, the music venv):
  "$HOME/.cache/umbra-music/venv/bin/python" -B tools/retro_music/combat_set_03/scripts/render_set.py \
      --output-dir /private/tmp/labyrinth_codex/mus03a/combat_set_03 --only 01_undercroft_embers
The output directory must not exist (auditions are never overwritten).
"""
from __future__ import annotations

import importlib.util
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import scores  # noqa: E402  (puts the dragon scripts on sys.path)

spec = importlib.util.spec_from_file_location("dragon_build", scores.DRAGON_SCRIPTS / "build.py")
dragon_build = importlib.util.module_from_spec(spec)
spec.loader.exec_module(dragon_build)
dragon_build.scores = scores
dragon_build.CASE = scores.CASE
dragon_build.SERIAL_SALT = "battle-music-set-03-v01"

if __name__ == "__main__":
    dragon_build.main()
