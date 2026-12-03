#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."

mode=native
if [ "${1:-}" = --headless ]; then
    mode=headless
    shift
elif [ "${1:-}" = --realtime ]; then
    mode=realtime
    shift
fi
if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
    echo "Usage: tools/fel77/native.sh [--headless|--realtime] NEW_OUTPUT_DIRECTORY [CASE_ID]" >&2
    exit 2
fi
mkdir "$1"
export FEL77_OUTPUT
FEL77_OUTPUT=$(cd "$1" && pwd -P)
export FEL77_CASE="${2:-}"
export LABYRINTH_CEL_LOOK=all
task_id=${LABYRINTH_PROBE_TASK_ID:-fel-78}

if [ "$mode" = headless ]; then
    status=0
    python3 tools/godot_task_runner.py --task-id "$task_id" --timeout 600 --stream -- godot \
        --headless --max-fps 60 --path . --script tools/fel77/probe.gd || status=$?
    if [ -f "$FEL77_OUTPUT/manifest.json" ]; then python3 -B tools/fel77/sheet.py "$FEL77_OUTPUT"; fi
    exit "$status"
else
    probe_godot="$PWD/tools/fel77/movie_godot.sh"
    if [ "$mode" = realtime ]; then
        export FEL78_REALTIME=1
        probe_godot="$PWD/tools/fel78/realtime_godot.sh"
    fi
    python3 tools/visual_probe_runner.py tools/fel77/probe.gd --task-id "$task_id" \
        --no-headless --display-driver macos --audio-driver Dummy \
        --godot "$probe_godot" --timeout 3600 \
        --expect-size 1920x1080 --proof-contract tools/fel77/proof_contract.json \
        --result-manifest "$FEL77_OUTPUT/runner.json"
    python3 -B tools/fel77/sheet.py "$FEL77_OUTPUT"
fi
