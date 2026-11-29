#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
export LABYRINTH_TASK_ID=drr-09 LABYRINTH_CEL_LOOK=off PYTHONDONTWRITEBYTECODE=1
mode=${1:?"Pass --dry-run or a fresh output directory"}
if [ "$mode" != --dry-run ]; then mkdir -p "$mode"; fi
run_godot() {
    python3 tools/godot_task_runner.py --task-id drr-09 --stream -- godot --headless --path . "$@"
}
for dragon in tharokh noctyrax; do
    case "$dragon" in
        tharokh) tool=tools/drr02 ;;
        noctyrax) tool=tools/drr04 ;;
    esac
    if [ "$mode" = --dry-run ]; then
        run_godot --script "$tool/rebake.gd" -- --dry-run
        run_godot --script "$tool/shadow.gd" -- --dry-run
    else
        manifest="$mode/$dragon-rest.json"
        python3 tools/visual_probe_runner.py "$tool/rebake.gd" --task-id drr-09 \
            --no-headless --display-driver macos --audio-driver Dummy --expect-size 255x255 \
            --proof-contract "$tool/rebake_contract.json" --result-manifest "$manifest"
        python3 tools/drr09/stage.py verify-rest "$dragon" --manifest "$manifest"
        python3 tools/process_board_density.py --record-rests --only "$dragon"
        run_godot --script "$tool/shadow.gd"
    fi
    python3 tools/process_board_density.py --check --only "$dragon"
    if [ "$mode" != --dry-run ]; then python3 tools/drr09/stage.py repin "$dragon"; fi
done
if [ "$mode" != --dry-run ]; then
    python3 -m unittest tests.test_approved_content_manifest
fi
