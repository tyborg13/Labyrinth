#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 2 ]]; then
    echo "Usage: $0 <release worktree> <fresh out dir>" >&2
    exit 2
fi

root="$(cd "$(dirname "$0")/../.." && pwd -P)"
release="$(cd "$1" && pwd -P)"
if [[ "$release" == "$root" || ! -f "$release/project.godot" ]]; then
    echo "Supply a separate release worktree." >&2
    exit 2
fi
mkdir -p "$(dirname "$2")"
output="$(cd "$(dirname "$2")" && pwd -P)/$(basename "$2")"
mkdir "$output"

export LABYRINTH_CEL_LOOK=all
cd "$root"
for arm in release branch; do
    project="$root"
    if [[ "$arm" == release ]]; then
        project="$release"
        set --
    else
        set -- --candidate
    fi
    (cd "$project" && python3 tools/cel_look.py build --if-stale)
    mkdir "$output/$arm"
    python3 tools/visual_probe_runner.py --project "$project" --task-id fel-67 \
        --no-headless --display-driver macos --audio-driver Dummy --timeout 60 \
        --proof-contract tools/fel67/proof_contract.json --result-manifest "$output/$arm.json" \
        "$root/tools/fel67/capture.gd" -- --output="$output/$arm" "$@"
done
