#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
export LABYRINTH_TASK_ID=drr-16 LABYRINTH_CEL_LOOK=off PYTHONDONTWRITEBYTECODE=1
run_godot() {
    python3 tools/godot_task_runner.py --task-id drr-16 --stream -- godot --headless --path . "$@"
}
if [ "${1:-}" = --dry-run ]; then
    run_godot --script tools/drr16/rebake.gd -- --dry-run
    run_godot --script tools/drr16/shadow.gd -- --dry-run
    # A rear rest can be pending readback. The certified front must pass.
    if density_check=$(python3 tools/process_board_density.py --check --only vaeloryx 2>&1); then
        printf '%s\n' "$density_check"
    else
        printf '%s\n' "$density_check"
        unexpected=$(printf '%s\n' "$density_check" | sed -E '\@^rest rebake needed: assets/units/vaeloryx_cutout/rear/rest\.png: (rest pixels|rig part pixels) changed since recorded rebake$@d')
        if [ -n "$unexpected" ] || [ -z "$density_check" ]; then exit 1; fi
        printf '%s\n' 'DRR16 ADOPTION DRY RUN density check deferred to native rebake (see diagnostics)'
    fi
    python3 -m unittest -v tests.test_approved_content_manifest
    printf '%s\n' 'DRR16 ADOPTION DRY RUN PASS (rear rig, shadow extraction and approved content)'
    exit 0
fi
out=${1:?"Pass a fresh output directory or --dry-run"}
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
python3 tools/visual_probe_runner.py tools/drr16/rebake.gd --task-id drr-16 \
    --no-headless --display-driver macos --audio-driver Dummy --expect-size 255x255 \
    --proof-contract tools/drr16/rebake_contract.json --result-manifest "$out/rests.json"
python3 tools/drr16/stage.py install-rest --manifest "$out/rests.json"
python3 tools/drr16/stage.py record-rear-rest
run_godot --script tools/drr16/shadow.gd
python3 tools/process_board_density.py --check --only vaeloryx
python3 tools/drr16/stage.py repin
python3 -m unittest -v tests.test_approved_content_manifest
python3 tools/drr16/stage.py review
