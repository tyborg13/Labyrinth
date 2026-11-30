#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
export LABYRINTH_TASK_ID=drr-15 LABYRINTH_CEL_LOOK=off PYTHONDONTWRITEBYTECODE=1
run_godot() {
    python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . "$@"
}
if [ "${1:-}" = --dry-run ]; then
    run_godot --script tools/drr15/rebake.gd -- --dry-run
    run_godot --script tools/drr15/shadow.gd -- --dry-run
    # Only known native-rest digest failures are expected before readback.
    if density_check=$(python3 tools/process_board_density.py --check --only zekarion 2>&1); then
        printf '%s\n' "$density_check"
    else
        printf '%s\n' "$density_check"
        unexpected=$(printf '%s\n' "$density_check" | sed -E '\@^rest rebake needed: assets/units/zekarion_cutout/rear/rest\.png: (rest pixels|rig part pixels) changed since recorded rebake$@d')
        if [ -n "$unexpected" ] || [ -z "$density_check" ]; then exit 1; fi
        printf '%s\n' 'DRR15 ADOPTION DRY RUN density check deferred to native rebake (see diagnostics)'
    fi
    python3 -m unittest -v tests.test_approved_content_manifest
    printf '%s\n' 'DRR15 ADOPTION DRY RUN PASS (rear rig, shadow extraction and approved content)'
    exit 0
fi
capture_only=
if [ "${1:-}" = --capture-only ]; then
    capture_only=1
    shift
fi
out=${1:?"Pass a fresh output directory or --dry-run"}
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
python3 tools/visual_probe_runner.py tools/drr15/rebake.gd --task-id drr-15 \
    --no-headless --display-driver macos --audio-driver Dummy --expect-size 255x255 \
    --proof-contract tools/drr15/rebake_contract.json --result-manifest "$out/rests.json"
if [ -n "$capture_only" ]; then exit 0; fi
python3 tools/drr15/stage.py install-rest --manifest "$out/rests.json"
python3 tools/process_board_density.py --record-rests --only zekarion
run_godot --script tools/drr15/shadow.gd
python3 tools/process_board_density.py --check --only zekarion
python3 tools/drr15/stage.py repin
python3 -m unittest -v tests.test_approved_content_manifest
python3 tools/drr15/stage.py review
