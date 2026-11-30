#!/usr/bin/env bash
set -euo pipefail
tool_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$tool_dir/../.."
source "$tool_dir/replay.sh"
base="$(cd "${1:?fel-33 baseline worktree required}" && pwd)"
fixture="${2:?timing fixture required}"
out="${3:?output directory required}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
export LABYRINTH_CEL_LOOK=all LABYRINTH_OCCLUDER_EDGE=window
export FEL35_TIMING_BATCH=50
sample_frames=600
pair_wait_seconds=120
for side in base branch; do
    project="$PWD"
    if [[ "$side" == base ]]; then project="$base"; fi
    prepare_pack "$project" "$out/$side-pack" --timing
done
run_sample() {
    local sample="$1" barrier="$2" side="${1#*-}" project="$PWD"
    if [[ "$side" == base ]]; then project="$base"; fi
    FEL31_SIDE="$side" FEL35_TIMING_BARRIER="$barrier" \
        "${runner[@]}" -- godot --headless --fixed-fps "$replay_fps" --path "$project" \
        --main-pack "$out/$side-pack/probe.pck" --script res://tools/fel35/timing.gd -- "$fixture" \
        2>&1 | tee "$out/$sample.log"
}

# Load both matched boards and run their idle witnesses before starting either
# timed sample. Alternate short batches to keep both measurements near the
# same host load. The parked process yields the CPU outside its measurement.
await_markers() {
    local deadline=$((SECONDS + pair_wait_seconds)) path pending
    while true; do
        pending=0
        for path in "$@"; do
            if [[ ! -f "$path" ]]; then pending=1; fi
        done
        if (( pending == 0 )); then return 0; fi
        if (( SECONDS >= deadline )); then
            printf 'FEL35 PERF missing barrier marker %s\n' "$@"
            return 1
        fi
        sleep 0.02
    done
}

run_pair() {
    local first="$1" second="$2" barrier first_pid second_pid batch first_batch second_batch
    barrier="$(mktemp -d "$out/pair.XXXXXX")"
    run_sample "$first" "$barrier/$first" > /dev/null &
    first_pid="$!"
    run_sample "$second" "$barrier/$second" > /dev/null &
    second_pid="$!"
    for ((batch=0; batch < sample_frames / FEL35_TIMING_BATCH; batch++)); do
        first_batch="$barrier/$first.$batch"
        second_batch="$barrier/$second.$batch"
        await_markers "$first_batch.ready" "$second_batch.ready"
        : > "$first_batch.go"
        await_markers "$first_batch.done"
        : > "$second_batch.go"
        await_markers "$second_batch.done"
    done
    wait "$first_pid"
    wait "$second_pid"
}

run_pair 1-base 1-branch
run_pair 2-branch 2-base
run_pair 3-base 3-branch
python3 "$tool_dir/proof.py" timing "$out"
