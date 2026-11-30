#!/usr/bin/env bash
set -euo pipefail
tool_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$tool_dir/../.."
source "$tool_dir/replay.sh"
base="$(cd "${1:?fel-33 baseline worktree required}" && pwd)"
mkdir -p "${2:?output directory required}"
out="$(cd "$2" && pwd)"
mode=headless
if [[ -n "${FEL35_CONTROL_KEYS:-}" ]]; then mode=controls; fi
prepare_inputs "$mode"

sides=(base branch)
if [[ -n "${FEL35_REUSE_BASELINE:-}" ]]; then
    recorded="$(cd "$FEL35_REUSE_BASELINE/base" && pwd)"
    ln -s "$recorded" "$out/base"
    sides=(branch)
fi
for side in "${sides[@]}"; do
    project="$PWD"
    if [[ "$side" == base ]]; then project="$base"; fi
    prepare_pack "$project" "$out/$side-pack"
done

# The transcript uses independent profiles. Run matched two-seed batches
# concurrently while retaining the original 60 fps simulation and inputs.
pids=()
seeds_per_batch=2
seed_starts=(0 2 4)
if [[ "$mode" == controls ]]; then
    export FEL31_SELECTED=1
    seeds_per_batch=6
    seed_starts=(0)
fi
for start in "${seed_starts[@]}"; do
    for side in "${sides[@]}"; do
        project="$PWD"
        if [[ "$side" == base ]]; then project="$base"; fi
        dest="$out/$side/$start"
        mkdir -p "$dest"
        FEL31_SIDE="$side" FEL30_OUTPUT="$dest" FEL30_SEED_START="$start" FEL30_SEED_LIMIT="$seeds_per_batch" \
            "${runner[@]}" --timeout "$replay_timeout" -- godot --headless --fixed-fps "$replay_fps" --path "$project" \
            --main-pack "$out/$side-pack/probe.pck" --script res://tools/fel30/census.gd > "$dest/runner.log" 2>&1 &
        pids+=("$!")
    done
done
status=0
for pid in ${pids[@]+"${pids[@]}"}; do wait "$pid" || status=1; done
if (( status )); then
    tail -20 "$out"/{base,branch}/*/runner.log
    exit 1
fi
if [[ "$mode" == headless ]]; then python3 "$tool_dir/proof.py" census "$out"; fi
