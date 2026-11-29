#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
export LABYRINTH_TASK_ID=drr-13 LABYRINTH_CEL_LOOK=off PYTHONDONTWRITEBYTECODE=1
run_godot() {
    python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless --path . "$@"
}
if [ "${1:-}" = --dry-run ]; then
    run_godot --script tools/drr13/rebake.gd -- --dry-run
    run_godot --script tools/drr13/shadow.gd -- --dry-run
    python3 -m unittest -v tests.test_approved_content_manifest
    printf '%s\n' 'DRR13 ADOPTION DRY RUN PASS (rear rig, cache extraction and staged pins)'
    exit 0
fi
out=${1:?"Pass a fresh output directory or --dry-run"}
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
python3 tools/visual_probe_runner.py tools/drr13/rebake.gd --task-id drr-13 \
    --no-headless --display-driver macos --audio-driver Dummy --expect-size 255x255 \
    --proof-contract tools/drr13/rebake_contract.json --result-manifest "$out/rests.json"
python3 tools/drr13/stage.py install-rest --manifest "$out/rests.json"
python3 tools/process_board_density.py --record-rests --only tharokh
run_godot --script tools/drr13/shadow.gd
python3 tools/process_board_density.py --check --only tharokh
python3 tools/drr13/stage.py repin
python3 -m unittest -v tests.test_approved_content_manifest
python3 tools/drr13/stage.py review
