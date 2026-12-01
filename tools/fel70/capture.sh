#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
    echo "Usage: $0 <release-worktree> <out>" >&2
    exit 2
fi
task_dir="$(cd "$(dirname "$0")/../.." && pwd -P)"
release_dir="$(cd "$1" && pwd -P)"
if [[ "$task_dir" == "$release_dir" || ! -f "$release_dir/project.godot" ]]; then
    echo "Supply a separate release Godot worktree." >&2
    exit 2
fi
mkdir -p "$2"
output_dir="$(cd "$2" && pwd -P)"
if [[ -n "$(ls -A "$output_dir")" ]]; then
    echo "Supply an empty output directory." >&2
    exit 2
fi
cd "$task_dir"

# Use the runner's engine override to give both native arms the same clock.
engine_wrapper="$output_dir/fixed-godot.sh"
cat > "$engine_wrapper" <<'WRAPPER'
#!/bin/sh
if [ "$#" -eq 1 ] && [ "$1" = "--version" ]; then exec godot "$@"; fi
exec godot --windowed --resolution 1920x1080 --fixed-fps 60 "$@"
WRAPPER
chmod +x "$engine_wrapper"
capture_timeout_seconds=90

capture() {
    local revision="$1"
    local project="$2"
    mkdir "$output_dir/$revision"
    LABYRINTH_CEL_LOOK=all LABYRINTH_DEMO=1 python3 tools/visual_probe_runner.py \
        --project "$project" --task-id fel-70 --godot "$engine_wrapper" \
        --no-headless --display-driver macos --audio-driver Dummy \
        --timeout "$capture_timeout_seconds" --expect-size 1920x1080 \
        --proof-contract tools/fel70/proof_contract.json \
        --result-manifest "$output_dir/$revision.json" \
        "$task_dir/tools/fel70/capture.gd" -- "--out=$output_dir/$revision"
}

capture release "$release_dir"
capture branch "$task_dir"
