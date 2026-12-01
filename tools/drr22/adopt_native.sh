#!/bin/sh
# Render and record only Vaeloryx's changed rear rest before the fight run.
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
out=${1:?Supply a fresh rebake output directory}
mkdir -p "$(dirname -- "$out")"
mkdir "$out"
out=$(CDPATH= cd -- "$out" && pwd)
export LABYRINTH_CEL_LOOK=off PYTHONDONTWRITEBYTECODE=1
python3 tools/visual_probe_runner.py tools/drr16/rebake.gd --task-id drr-22 \
    --no-headless --display-driver macos --audio-driver Dummy --expect-size 255x255 \
    --proof-contract tools/drr16/rebake_contract.json --result-manifest "$out/rests.json"
python3 tools/drr22/round1/adoption.py --install "$out/rests.json"
python3 tools/process_board_density.py --record-rests --only vaeloryx
git show 7f55e1d3f:assets/generated/unit_shadow_cache.res > "$out/baseline-shadow.res"
python3 tools/godot_task_runner.py --task-id drr-22 --stream -- godot --headless --path . \
    --script tools/drr16/shadow.gd -- --baseline "$out/baseline-shadow.res"
python3 tools/drr22/round1/adoption.py
python3 tools/process_board_density.py --check --only vaeloryx
python3 tools/art_identity_gate.py check --strict --id vaeloryx
