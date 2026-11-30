#!/bin/sh
# Rebuild the rear's renderer-dependent records after the art adoption.
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
export LABYRINTH_TASK_ID=drr-18 LABYRINTH_CEL_LOOK=off PYTHONDONTWRITEBYTECODE=1
run_godot() {
    python3 tools/godot_task_runner.py --task-id drr-18 --stream -- godot --headless --path . "$@"
}
if [ "${1:-}" = --dry-run ]; then
    run_godot --script tools/drr18/rebake.gd -- --dry-run
    run_godot --script tools/drr18/shadow.gd -- --dry-run
    python3 tools/drr18/stage.py check-density --staged
    python3 -m unittest -v tests.test_approved_content_manifest
    printf '%s\n' 'DRR18 ADOPTION DRY RUN PASS (rear rig, shadow extraction and approved content)'
    exit 0
fi
out=${1:?"Pass a fresh output directory or --dry-run"}
mkdir -p "$(dirname -- "$out")"
# An atomic directory claim preserves the original capture and its receipts.
mkdir "$out"
out=$(CDPATH= cd -- "$out" && pwd)
python3 tools/visual_probe_runner.py tools/drr18/rebake.gd --task-id drr-18 \
    --no-headless --display-driver macos --audio-driver Dummy --expect-size 255x255 \
    --proof-contract tools/drr18/rebake_contract.json --result-manifest "$out/rests.json"
python3 tools/drr18/stage.py install-rest --manifest "$out/rests.json"
python3 tools/drr18/stage.py record-rear-rest
git show d4397ee6ad88615d674c6ea2a6fed1854ec11bcd:assets/generated/unit_shadow_cache.res > "$out/base-shadow.res"
run_godot --script tools/drr18/shadow.gd -- --baseline "$out/base-shadow.res"
python3 tools/drr18/stage.py check-density
python3 tools/drr18/stage.py repin
python3 -m unittest -v tests.test_approved_content_manifest
python3 tools/drr18/stage.py review
