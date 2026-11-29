#!/usr/bin/env bash
set -euo pipefail
tool_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$tool_dir/../.."
source "$tool_dir/replay.sh"
base="$(cd "${1:?fel-26 worktree required}" && pwd)"
fixture="${2:?timing fixture required}"
out="${3:?output directory required}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
export LABYRINTH_CEL_LOOK=all LABYRINTH_OCCLUDER_EDGE=window
for side in base branch; do
    project="$PWD"
    if [[ "$side" == base ]]; then project="$base"; fi
    prepare_pack "$project" "$out/$side-pack" --timing
done
run_sample() {
    local sample="$1" barrier="$2" side="${1#*-}" project="$PWD"
    if [[ "$side" == base ]]; then project="$base"; fi
    FEL31_SIDE="$side" FEL31_TIMING_BARRIER="$barrier" \
        "${runner[@]}" -- godot --headless --fixed-fps "$replay_fps" --path "$project" \
        --main-pack "$out/$side-pack/probe.pck" --script res://tools/fel31/timing.gd -- "$fixture" \
        2>&1 | tee "$out/$sample.log"
}

# Load both matched boards and run their idle witnesses before starting either
# timed sample. The parked process yields the CPU outside its measurement.
run_pair() {
    local first="$1" second="$2" barrier first_pid second_pid deadline
    barrier="$(mktemp -d "$out/pair.XXXXXX")"
    run_sample "$first" "$barrier/$first" > /dev/null &
    first_pid="$!"
    run_sample "$second" "$barrier/$second" > /dev/null &
    second_pid="$!"
    deadline=$((SECONDS + 120))
    until [[ -f "$barrier/$first.ready" && -f "$barrier/$second.ready" ]]; do
        if (( SECONDS >= deadline )); then
            tail -15 "$out/$first.log" "$out/$second.log"
            return 1
        fi
        sleep 0.05
    done
    : > "$barrier/$first.go"
    wait "$first_pid"
    : > "$barrier/$second.go"
    wait "$second_pid"
}

run_pair 1-base 1-branch
run_pair 2-branch 2-base
run_pair 3-base 3-branch
python3 "$tool_dir/proof.py" timing "$out"
