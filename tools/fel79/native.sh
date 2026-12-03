#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."

mode=native
if [ "${1:-}" = --headless ]; then
    mode=headless
    shift
fi
if [ "$#" -ne 1 ]; then
    echo "Usage: tools/fel79/native.sh [--headless] NEW_OUTPUT_DIRECTORY" >&2
    exit 2
fi
mkdir "$1"
proof=$(cd "$1" && pwd -P)
export FEL79_OUTPUT
export LABYRINTH_CEL_LOOK=all
task_id=${LABYRINTH_PROBE_TASK_ID:-fel-80}

if [ "$mode" = headless ]; then
    FEL79_OUTPUT=$proof
    python3 tools/godot_task_runner.py --task-id "$task_id" --timeout 1200 --stream -- godot \
        --headless --fixed-fps 60 --path . --script tools/fel79/probe.gd
else
    # Short MovieWriter files keep the 1920x1080 MJPEG capture bounded.
    unset FEL79_CASE FEL79_ONCE
    export FEL79_BOARD FEL79_BATCH
    mkdir "$proof/parts"
    for FEL79_BOARD in light crowded; do
        for FEL79_BATCH in hand aim hit self-cards self-keys movement pass grimoire character cancel follow-preview follow-commits follow-menus reduced; do
            FEL79_OUTPUT="$proof/parts/$FEL79_BOARD-$FEL79_BATCH"
            mkdir "$FEL79_OUTPUT"
            python3 tools/visual_probe_runner.py tools/fel79/probe.gd --task-id "$task_id" \
                --no-headless --display-driver macos --audio-driver Dummy --attempts 1 \
                --godot "$PWD/tools/fel79/movie_godot.sh" --timeout 900 \
                --expect-size 1920x1080 --proof-contract tools/fel79/proof_contract.json \
                --result-manifest "$FEL79_OUTPUT/runner.json"
        done
    done
    report_status=0
    python3 -B tools/fel79/report.py "$proof" --bundle-native || report_status=$?
    if [ -f "$proof/manifest.json" ]; then
        python3 -B tools/fel79/sheet.py "$proof"
    fi
    exit "$report_status"
fi
python3 -B tools/fel79/report.py "$proof"
