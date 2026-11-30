#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 3 ]]; then
    echo "Usage: $0 <release_worktree> <branch_worktree> <out_dir>" >&2
    exit 2
fi

release="$(cd "$1" && pwd -P)"
branch="$(cd "$2" && pwd -P)"
mkdir -p "$3"
out="$(cd "$3" && pwd -P)"
if [[ "$release" == "$branch" ]]; then
    echo "FEL46 native proof requires distinct release and branch worktrees." >&2
    exit 2
fi

probe="$branch/tools/fel46/notice.gd"
contract="$branch/tools/fel46/native_contract.json"
edges="$out/release_edges.json"
capture_timeout_seconds=120
export LABYRINTH_CEL_LOOK=all

capture() (
    local worktree="$1" side="$2"
    shift 2
    cd "$worktree"
    python3 tools/visual_probe_runner.py \
        --no-headless --display-driver macos --audio-driver Dummy \
        --timeout "$capture_timeout_seconds" --task-id fel-46 \
        --proof-contract "$contract" --result-manifest "$out/${side}_manifest.json" \
        "$probe" -- --output "$out/$side" --bottoms "$edges" "$@" 2>&1 \
        | tee "$out/${side}.log"
)

capture "$release" release --baseline
capture "$branch" branch
