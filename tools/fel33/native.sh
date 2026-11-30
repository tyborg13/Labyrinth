#!/usr/bin/env bash
set -euo pipefail
tool_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$tool_dir/../.."
source "$tool_dir/replay.sh"
base="$(cd "${1:?fel-31 worktree required}" && pwd)"
mkdir -p "${2:?output directory required}"
out="$(cd "$2" && pwd)"
variant="${3:-}"
dry_run="${4:-}"
mode=native
case "$variant" in
    --parity) mode=parity ;;
    ""|--dry-run|--headless) ;;
    *) printf 'Unknown fel-33 capture mode: %s\n' "$variant" >&2; exit 2 ;;
esac
if [[ -n "$dry_run" && ( "$mode" != parity || "$dry_run" != --dry-run ) ]]; then
    printf 'Expected --parity --dry-run\n' >&2
    exit 2
fi
prepare_inputs "$mode"
if [[ "$variant" == --dry-run ]]; then exit 0; fi
export LABYRINTH_PROBE_WINDOW=1
sides=(base branch)
if [[ "$mode" == parity ]]; then sides=(branch); fi
capture_side() {
    local side="$1" project="$PWD"
    if [[ "$side" == base ]]; then project="$base"; fi
    local contract=()
    if [[ "$mode" == native ]]; then contract=(--proof-contract "$out/native-contract.json"); fi
    local visual=(python3 tools/visual_probe_runner.py --project "$project" --task-id fel-33 --no-headless
        --display-driver macos --audio-driver Dummy --attempts 1 --godot "$PWD/tools/fel30/godot-native.sh"
        --timeout "$replay_timeout" --expect-size 1920x1080 ${contract[@]+"${contract[@]}"} --min-images 1
        --result-manifest "$out/$side-proof.json" res://tools/fel30/census.gd)
    if [[ "$dry_run" == --dry-run ]]; then
        printf 'FEL33 PARITY COMMAND'
        printf ' %q' "${visual[@]}"
        printf '\n'
        return
    fi
    prepare_pack "$project" "$out/$side-pack"
    export FEL31_SIDE="$side" FEL30_OUTPUT="$out/$side-frames" FEL30_OVERLAY="$out/$side-pack/probe.pck"
    if [[ "$variant" == --headless ]]; then
        FEL31_SELECTED=1 "${runner[@]}" --timeout "$replay_timeout" -- godot --headless --fixed-fps "$replay_fps" \
            --path "$project" --main-pack "$FEL30_OVERLAY" --script res://tools/fel30/census.gd | tee "$out/$side-headless.log"
    else
        "${visual[@]}" 2>&1 | tee "$out/$side-native.log"
    fi
}
if [[ "$variant" == --headless ]]; then
    pids=()
    for side in "${sides[@]}"; do capture_side "$side" & pids+=("$!"); done
    status=0
    for pid in ${pids[@]+"${pids[@]}"}; do wait "$pid" || status=1; done
    if (( status )); then exit 1; fi
    python3 "$tool_dir/proof.py" settled "$out"
    exit 0
fi
for side in "${sides[@]}"; do capture_side "$side"; done
if [[ "$dry_run" == --dry-run ]]; then exit 0; fi
if [[ "$mode" == parity ]]; then
    python3 "$tool_dir/proof.py" parity "$out"
else
    "${runner[@]}" -- godot --headless --path . --script "$tool_dir/crops.gd" -- "$out"
    export FEL33_MOTION_OUT="$out/motion"
    mkdir -p "$FEL33_MOTION_OUT"
    python3 tools/visual_probe_runner.py --task-id fel-33 --no-headless --display-driver macos \
        --audio-driver Dummy --attempts 1 --godot "$tool_dir/movie_godot.sh" --expect-size 1920x1080 \
        --proof-contract "$tool_dir/motion_contract.json" --result-manifest "$out/motion-proof.json" \
        res://tools/fel33/motion.gd 2>&1 | tee "$out/motion.log"
    test -s "$FEL33_MOTION_OUT/walk.avi"
fi
