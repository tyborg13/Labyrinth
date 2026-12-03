"""Battle music set 3: score registry.

Each track lives in its own ``track_NN_<slug>.py`` exposing ``compose() -> score dict``.
Tracks are authored with the helpers of ``dragon_scores.py`` (same token grammar:
``beat:pitch:duration[:vNN][:tr]`` per 4/4 bar), so they render with the approved
Thorns in the Dark v02 string-ensemble renderer family through ``render_set.py``.
"""
from __future__ import annotations

import importlib
from pathlib import Path
import sys

CASE = Path(__file__).resolve().parents[1]
DRAGON_SCRIPTS = CASE.parent / "dragon_themes_and_stingers" / "scripts"
sys.path.insert(0, str(DRAGON_SCRIPTS))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import dragon_scores as ds  # noqa: E402  (helpers: new_score, line, progression, pad, groove, terrace, seq, finish, mix_plan, cello_patch, bell_patch)

ROOT = ds.ROOT
thorns = ds.thorns

TRACKS = [
    "01_undercroft_embers",
    "02_rime_on_the_blade",
    "03_stormbreak",
    "04_the_lightless_mile",
]


def compositions(only=None):
    out = []
    for slug in TRACKS:
        if only and slug not in only:
            continue
        module = importlib.import_module("track_" + slug)
        out.append(module.compose())
    return out
