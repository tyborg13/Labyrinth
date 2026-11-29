#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
project=$PWD
if [ "$#" -eq 0 ] || [ "$1" = --options ] || [ "$1" = --options-dry-run ]; then
    mode=${1:---options}
    out=${2:-"$project/output/drr05/round2/native"}
    mkdir -p "$out"
    out=$(CDPATH= cd -- "$out" && pwd)
    export LABYRINTH_TASK_ID=drr-05 LABYRINTH_CEL_LOOK=all PYTHONDONTWRITEBYTECODE=1
    python3 tools/inspection_fixture.py --task-id drr-05 --run-id drr-05-options \
        --manifest "$out/fixture.json" --scenario dragon --dragon-id iskaldra --dragon-case encounter --dragon-depth 4 \
        > "$out/fixture.log" 2>&1
    fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$out/fixture.log")
    set -- --take rest_front --fixture "$fixture" --take-result "$out/take.json" \
        --stills-script res://tools/drr05/rest_options.gd --fit "$project/tools/drr05/options.json"
    if [ "$mode" = --options-dry-run ]; then
        exec python3 tools/godot_task_runner.py --task-id drr-05 --stream -- godot --headless --fixed-fps 60 --path . \
            --script tools/drr01/fight.gd -- --dry-run "$@"
    fi
    python3 tools/cel_look.py build --project "$project" --if-stale
    python3 tools/visual_probe_runner.py tools/drr01/fight.gd --task-id drr-05 --no-headless \
        --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --timeout 120 \
        --proof-contract tools/drr05/rest_options_contract.json --result-manifest "$out/manifest.json" -- "$@"
    python3 tools/drr05/pack_rest_options.py "$out"
    exit 0
fi
release=$(CDPATH= cd -- "${1:-../drr-03}" && pwd)
out=${2:-"$project/output/drr05/native"}
baseline=c4cf6836ae1f894f4c69b5ef5fea983e3b99ad18
if [ "$(git -C "$release" rev-parse HEAD)" != "$baseline" ] || ! git -C "$release" diff --quiet "$baseline" --; then
    printf 'DRR05 native baseline must be a clean %s checkout: %s\n' "$baseline" "$release" >&2
    exit 2
fi
export LABYRINTH_TASK_ID=drr-05 PYTHONDONTWRITEBYTECODE=1
export DRR01_REST_PROOF_SCRIPT="$project/tools/drr05/contact.gd"
export DRR01_REST_PROOF_CONTRACT="$project/tools/drr05/contact_contract.json"
export DRR01_REST_MOVIES=1
export DRR01_REST_HOLD_FRAMES=60
tools/drr01/native.sh "$release" "$out" --takes     rest_front rest_back walk_front walk_rear lance storm mantle talon roar hit death held
status=0
python3 tools/drr05/native_metrics.py "$out" --release "$release" --project "$project" --dragon iskaldra || status=1
python3 - "$out/held_pixel_differences.json" <<'PY' || status=1
import json
import sys
from pathlib import Path

rows = json.loads(Path(sys.argv[1]).read_text())
sys.exit(any(row["mean_abs"] != 0 or row["max_abs"] != 0 for row in rows.values()))
PY
exit "$status"
