#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
export PYTHONDONTWRITEBYTECODE=1 LABYRINTH_TASK_ID=drr-06 LABYRINTH_CEL_LOOK=off
run_godot() {
    python3 tools/godot_task_runner.py --task-id drr-06 --stream -- godot --headless --path . "$@"
}
if [ "${1:-}" = --dry-run ]; then
    run_godot --script tools/drr06/rebake.gd -- --dry-run
    run_godot --script tools/drr06/shadow.gd -- --dry-run
    run_godot --script tools/drr06/build_portrait.gd -- --verify-only
    printf '%s\n' 'DRR06 ADOPTION DRY RUN PASS (rig, shadow extraction and staged portrait)'
    exit 0
fi
out=${1:-"$PWD/output/drr06/adoption"}
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
python3 tools/visual_probe_runner.py tools/drr06/rebake.gd --task-id drr-06 \
    --no-headless --display-driver macos --audio-driver Dummy --expect-size 255x255 \
    --proof-contract tools/drr06/rebake_contract.json --result-manifest "$out/rests.json"
python3 tools/drr06/stage_assets.py install-rest --manifest "$out/rests.json"
python3 tools/process_board_density.py --record-rests --only vyraketh
run_godot --script tools/drr06/shadow.gd
python3 tools/process_board_density.py --check --only vyraketh
run_godot --script tools/drr06/build_portrait.gd
python3 tools/drr06/stage_assets.py repin
python3 tools/drr06/stage_assets.py art-records
python3 -m unittest -v tests.test_approved_content_manifest
