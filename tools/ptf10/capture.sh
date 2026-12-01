#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
    echo "Usage: $0 <release worktree> <output dir>" >&2
    exit 2
fi

task_dir="$(cd "$(dirname "$0")/../.." && pwd -P)"
release_dir="$(cd "$1" && pwd -P)"
mkdir -p "$2"
output_dir="$(cd "$2" && pwd -P)"
capture_timeout_seconds=120

if [[ "$release_dir" == "$task_dir" || ! -f "$release_dir/project.godot" ]]; then
    echo "Supply a separate release Godot worktree." >&2
    exit 2
fi
for revision in release branch; do
    if [[ -e "$output_dir/$revision" || -e "$output_dir/$revision.json" ]]; then
        echo "Capture already exists for $revision. Supply a fresh output directory." >&2
        exit 2
    fi
done

capture() {
    local revision="$1"
    local project="$2"
    shift 2
    # Keep the probe's working directory task-local even for the release project.
    LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py \
        --project "$project" --task-id ptf-10 \
        --no-headless --display-driver macos --audio-driver Dummy \
        --timeout "$capture_timeout_seconds" \
        --expect-size 1920x1080 --proof-contract tools/ptf10/proof_contract.json \
        --result-manifest "$output_dir/$revision.json" \
        "$task_dir/tools/ptf10/probe.gd" -- --capture "$output_dir/$revision" "$@"
}

cd "$task_dir"
capture release "$release_dir" --baseline
capture branch "$task_dir"
