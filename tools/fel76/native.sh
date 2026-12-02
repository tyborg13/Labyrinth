#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."

mode=native
if [ "${1:-}" = --headless ]; then
    mode=headless
    shift
fi
if [ "$#" -ne 1 ]; then
    echo "Usage: tools/fel76/native.sh [--headless] NEW_OUTPUT_DIRECTORY" >&2
    exit 2
fi
mkdir "$1"
export FEL76_OUTPUT
FEL76_OUTPUT=$(cd "$1" && pwd -P)
# Reuse the fel-75 MovieWriter wrapper and its output convention.
export FEL75_OUTPUT="$FEL76_OUTPUT"
export LABYRINTH_CEL_LOOK=all

if [ "$mode" = headless ]; then
    python3 tools/godot_task_runner.py --task-id fel-76 --timeout 600 --stream -- godot \
        --headless --max-fps 60 --path . --script tools/fel76/probe.gd
else
    python3 tools/visual_probe_runner.py tools/fel76/probe.gd --task-id fel-76 \
        --no-headless --display-driver macos --audio-driver Dummy \
        --godot "$PWD/tools/fel75/movie_godot.sh" --timeout 3600 \
        --expect-size 1920x1080 --proof-contract tools/fel75/proof_contract.json \
        --result-manifest "$FEL76_OUTPUT/runner.json"
    python3 -B tools/fel76/sheet.py "$FEL76_OUTPUT"
fi
