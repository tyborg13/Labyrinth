#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
export LABYRINTH_TASK_ID=drr-19 LABYRINTH_CEL_LOOK=off PYTHONDONTWRITEBYTECODE=1
. tools/drr19/claim.sh
godot_headless() {
    python3 tools/godot_task_runner.py --task-id drr-19 --stream -- godot --headless --path . "$@"
}
if [ "${1:-}" = --dry-run ]; then
    godot_headless --script tools/drr19/rebake.gd -- --dry-run
    godot_headless --script tools/drr19/shadow.gd -- --dry-run
    if density_check=$(python3 tools/process_board_density.py --check --only vyraketh 2>&1); then
        printf '%s\n' "$density_check"
    else
        printf '%s\n' "$density_check"
        unexpected=$(printf '%s\n' "$density_check" | sed -E '\@^rest rebake needed: assets/units/vyraketh_cutout/(front|rear)/rest\.png: (rest pixels|rig part pixels) changed since recorded rebake$@d')
        if [ -n "$unexpected" ] || [ -z "$density_check" ]; then exit 1; fi
        printf '%s\n' 'DRR19 ADOPTION DRY RUN density receipts require native rebake and the existing cross-facing digest resolution'
    fi
    python3 -m unittest -v tests.test_approved_content_manifest
    printf '%s\n' 'DRR19 ADOPTION DRY RUN PASS (rear rig, shadow extraction and approved content)'
    exit 0
fi
out=${1:?"Pass a fresh output directory or --dry-run"}
claim_output "$out"
out=$(CDPATH= cd -- "$out" && pwd)
python3 tools/visual_probe_runner.py tools/drr19/rebake.gd --task-id drr-19 \
    --no-headless --display-driver macos --audio-driver Dummy --expect-size 255x255 \
    --proof-contract tools/drr19/rebake_contract.json --result-manifest "$out/rests.json"
python3 tools/drr19/stage.py install-rest --manifest "$out/rests.json"
# The CLI currently records both views. Preserve the certified front record
# and retain only the rear certificate from the same density implementation.
python3 tools/drr19/stage.py record-rear-rest
godot_headless --script tools/drr19/shadow.gd
status=0
python3 tools/process_board_density.py --check --only vyraketh || status=1
python3 tools/drr19/stage.py check-rear-rest || status=1
python3 tools/drr19/stage.py repin
python3 -m unittest -v tests.test_approved_content_manifest
python3 tools/drr19/stage.py review
exit "$status"
