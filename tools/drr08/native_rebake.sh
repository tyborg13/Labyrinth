#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
export PYTHONDONTWRITEBYTECODE=1 LABYRINTH_TASK_ID=drr-08 LABYRINTH_CEL_LOOK=off
run_godot() {
    python3 tools/godot_task_runner.py --task-id drr-08 --stream -- godot --headless --path . "$@"
}
if [ "${1:-}" = --dry-run ]; then
    run_godot --script tools/drr08/rebake.gd -- --dry-run
    run_godot --script tools/drr08/shadow.gd -- --dry-run
    run_godot --script tools/drr08/build_portrait.gd -- --verify-only
    printf '%s\n' 'DRR08 NATIVE REBAKE DRY RUN PASS (rig, shadow extraction and staged portrait)'
    exit 0
fi
out=${1:-"$PWD/output/drr08/adoption"}
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
python3 tools/visual_probe_runner.py tools/drr08/rebake.gd --task-id drr-08 \
    --no-headless --display-driver macos --audio-driver Dummy --expect-size 255x255 \
    --proof-contract tools/drr08/rebake_contract.json --result-manifest "$out/rests.json"
python3 tools/drr08/stage_assets.py install-rest --manifest "$out/rests.json"
run_godot --script tools/drr08/shadow.gd
python3 tools/process_board_density.py --check --only vaeloryx
run_godot --script tools/drr08/build_portrait.gd
python3 tools/drr08/stage_assets.py repin
python3 tools/drr08/stage_assets.py art-records
python3 tools/drr08/cel_accents.py "$out"
cmp assets/units/vaeloryx_cutout/front/rest.png assets/art/enemies/vaeloryx.png
python3 -m unittest -v tests.test_approved_content_manifest
