#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."

mode=native
if [ "${1:-}" = --headless ]; then
    mode=headless
    shift
fi
if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
    echo "Usage: tools/fel75/native.sh [--headless] NEW_OUTPUT_DIRECTORY [STRIKE_ID]" >&2
    exit 2
fi
mkdir "$1"
export FEL75_OUTPUT
FEL75_OUTPUT=$(cd "$1" && pwd -P)
export FEL75_STRIKE="${2:-}"
export LABYRINTH_CEL_LOOK=all

if [ "$mode" = headless ]; then
    python3 tools/godot_task_runner.py --task-id fel-75 --timeout 600 --stream -- godot \
        --headless --max-fps 60 --path . --script tools/fel75/probe.gd
else
    python3 tools/visual_probe_runner.py tools/fel75/probe.gd --task-id fel-75 \
        --no-headless --display-driver macos --audio-driver Dummy \
        --godot "$PWD/tools/fel75/movie_godot.sh" --timeout 3600 \
        --expect-size 1920x1080 --proof-contract tools/fel75/proof_contract.json \
        --result-manifest "$FEL75_OUTPUT/runner.json"
    python3 -B tools/fel75/sheet.py "$FEL75_OUTPUT"
fi
