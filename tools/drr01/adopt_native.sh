#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
export PYTHONDONTWRITEBYTECODE=1 LABYRINTH_TASK_ID=${LABYRINTH_TASK_ID:-drr-01} LABYRINTH_CEL_LOOK=off
if [ "${1:-}" = --dry-run ]; then
    python3 tools/godot_task_runner.py --task-id "$LABYRINTH_TASK_ID" --stream -- godot --headless --path . --script tools/drr01/rebake.gd -- --dry-run
    python3 tools/godot_task_runner.py --task-id "$LABYRINTH_TASK_ID" --stream -- godot --headless --path . --script tools/drr01/shadow.gd -- --dry-run
    printf '%s\n' 'DRR01 ADOPTION DRY RUN PASS (production rigs and shadow extraction; native writes skipped)'
    exit 0
fi
out=${1:-"$PWD/output/drr01/adoption"}
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
python3 tools/visual_probe_runner.py tools/drr01/rebake.gd --task-id "$LABYRINTH_TASK_ID" \
    --no-headless --display-driver macos --audio-driver Dummy --expect-size 255x255 \
    --proof-contract tools/drr01/rebake_contract.json --result-manifest "$out/rests.json"
python3 tools/drr01/stage_assets.py install-rests --manifest "$out/rests.json"
python3 tools/process_board_density.py --record-rests --only iskaldra
python3 tools/godot_task_runner.py --task-id "$LABYRINTH_TASK_ID" --stream -- godot --headless --path . --script tools/drr01/shadow.gd
python3 tools/process_board_density.py --check --only iskaldra
python3 tools/drr01/stage_assets.py repin
python3 -m unittest -v tests.test_approved_content_manifest
