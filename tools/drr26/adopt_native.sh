#!/bin/sh
# Record the native rear rest before capturing the matched fights.
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
out=${1:?Supply a fresh rebake output directory}
mkdir -p "$(dirname -- "$out")"
mkdir "$out"
out=$(CDPATH= cd -- "$out" && pwd)
export LABYRINTH_CEL_LOOK=off PYTHONDONTWRITEBYTECODE=1
python3 tools/visual_probe_runner.py tools/drr26/rebake.gd --task-id drr-27 \
    --no-headless --display-driver macos --audio-driver Dummy --expect-size 255x255 \
    --proof-contract tools/drr26/rebake_contract.json --result-manifest "$out/rests.json"
python3 tools/drr26/adoption.py --install "$out/rests.json"
python3 tools/process_board_density.py --record-rests --only vaeloryx
cp assets/generated/unit_shadow_cache.res "$out/baseline-shadow.res"
# Both rear reflections use this source entry. The board mirrors it at draw time.
python3 tools/godot_task_runner.py --task-id drr-27 --stream -- godot --headless --path . \
    --script tools/drr26/shadow.gd -- --baseline "$out/baseline-shadow.res"
# adoption.py updates the review and tests/approved_asset_pins.json, which is
# both the rear pixel pin inventory and the approved-content manifest.
python3 tools/drr26/adoption.py --native
python3 tools/process_board_density.py --check --only vaeloryx
python3 tools/art_identity_gate.py check --strict --id vaeloryx
LABYRINTH_TASK_ID=drr-27 python3 -m unittest tests.test_approved_content_manifest
