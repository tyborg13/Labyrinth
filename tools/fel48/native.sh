#!/usr/bin/env bash
set -euo pipefail

usage() {
    printf 'Usage: %s <out dir> --release-checkout <path> [--dry-run]\n' "$0" >&2
    exit 2
}

[[ $# == 3 || $# == 4 ]] || usage
[[ "$2" == --release-checkout && ( $# == 3 || "$4" == --dry-run ) ]] || usage
release="$(cd "$3" && pwd -P)"
mkdir -p "$1"
out="$(cd "$1" && pwd -P)"
if [[ -n "$(find "$out" -mindepth 1 -maxdepth 1 -print -quit)" ]]; then
    printf 'FEL48 refuses nonempty output directory %s\n' "$out" >&2
    exit 2
fi

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
tool_dir="$PWD/tools/fel48"
capture_timeout=120
export LABYRINTH_CEL_LOOK=all
runner=(python3 tools/godot_task_runner.py --task-id fel-48 --timeout "$capture_timeout" --stream)
probe="$tool_dir/native.gd"
release_project="$release"

if [[ "${4:-}" != --dry-run ]]; then
    # The visual runner writes temporary window overrides and its import index.
    # Use an APFS copy-on-write project so the release checkout stays read-only.
    release_stage="$(mktemp -d "${TMPDIR:-/tmp}/fel48-release.XXXXXX")"
    trap 'rm -rf -- "$release_stage"' EXIT
    release_project="$release_stage/project"
    cp -cRp "$release" "$release_project"
fi

capture() {
    local side="$1" project="$2" mode="${3:-}"
    export FEL48_OUTPUT="$out/$side"
    export FEL48_BASELINE=0
    [[ "$side" != release ]] || export FEL48_BASELINE=1
    mkdir "$FEL48_OUTPUT"
    if [[ "$mode" == --dry-run ]]; then
        "${runner[@]}" -- godot --headless --path "$project" --script "$probe" 2>&1 | tee "$FEL48_OUTPUT/probe.log"
    else
        python3 tools/visual_probe_runner.py --project "$project" --task-id fel-48 \
            --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --attempts 1 \
            --timeout "$capture_timeout" --proof-contract "$tool_dir/proof_contract.json" \
            --result-manifest "$FEL48_OUTPUT/captures.json" "$probe" 2>&1 | tee "$FEL48_OUTPUT/probe.log"
    fi
}
capture release "$release_project" "${4:-}"
capture branch "$PWD" "${4:-}"
"${runner[@]}" -- godot --headless --path . --script "$tool_dir/crops.gd" -- "$out" "${4:-}" 2>&1 | tee "$out/pairs.log"
