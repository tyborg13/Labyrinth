#!/usr/bin/env bash
set -euo pipefail
tool_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$tool_dir/../.."
source "$tool_dir/replay.sh"
base="$(cd "${1:?fel-26 worktree required}" && pwd)"
out="${2:?output directory required}"
reference="${FEL31_REFERENCE:-/private/tmp/labyrinth_codex/fel-30}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
prepare_inputs "$reference" "$out" headless

for side in base branch; do
    project="$PWD"
    if [[ "$side" == base ]]; then project="$base"; fi
    prepare_pack "$project" "$out/$side-pack"
done

run_pair() {
    local suffix="$1" side project dest pid result=0
    local pids=()
    for side in base branch; do
        project="$PWD"
        if [[ "$side" == base ]]; then project="$base"; fi
        dest="$out/$side$suffix/all"
        mkdir -p "$dest"
        FEL31_SIDE="$side" FEL30_OUTPUT="$dest" \
            "${runner[@]}" --timeout "$replay_timeout" -- godot --headless --fixed-fps "$replay_fps" --path "$project" \
            --main-pack "$out/$side-pack/probe.pck" --script res://tools/fel30/census.gd > "$dest/runner.log" 2>&1 &
        pids+=("$!")
    done
    for pid in "${pids[@]}"; do wait "$pid" || result=1; done
    if (( result )); then
        tail -15 "$out/base$suffix/all/runner.log" "$out/branch$suffix/all/runner.log"
    fi
    return "$result"
}
run_pair ""
census_result=0
python3 "$tool_dir/proof.py" census "$out" || census_result=1
run_pair "-repeat"
python3 "$tool_dir/proof.py" replay-parity "$out"
exit "$census_result"
