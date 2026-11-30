#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 3 || "$2" != --release-checkout ]]; then
    printf 'Usage: %s <out dir> --release-checkout <path>\n' "$0" >&2
    exit 2
fi
release="$(cd "$3" && pwd -P)"
mkdir -p "$1"
out="$(cd "$1" && pwd -P)"
if [[ -n "$(find "$out" -mindepth 1 -maxdepth 1 -print -quit)" ]]; then
    printf 'FEL48 refuses nonempty output directory %s\n' "$out" >&2
    exit 2
fi
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
probe="$PWD/tools/fel48/table.gd"
runner=(python3 tools/godot_task_runner.py --task-id fel-48 --stream -- godot --headless)
FEL48_TABLE="$out/release.json" "${runner[@]}" --path "$release" --script "$probe" 2>&1 | tee "$out/release.log"
FEL48_TABLE="$out/branch.json" "${runner[@]}" --path . --script "$probe" 2>&1 | tee "$out/branch.log"
python3 tools/fel48/compare.py "$out/release.json" "$out/branch.json" | tee "$out/table.log"
