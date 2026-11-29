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
mode=native
if [[ "${3:-}" == --parity ]]; then mode=parity; fi
prepare_inputs "$reference" "$out" "$mode"
if [[ "${3:-}" == --dry-run ]]; then
    printf 'FEL31 NATIVE PLAN base=%s out=%s ranks=02,06,10,12,15,16,17,19,21,23\n' "$base" "$out"
    exit 0
fi
export LABYRINTH_PROBE_WINDOW=1
variants=(base branch)
min_images=10
if [[ "$mode" == parity ]]; then
    variants=(branch)
    min_images=1
fi
run_visual() {
    python3 tools/visual_probe_runner.py --project "$project" --task-id fel-31 --no-headless --display-driver macos \
        --audio-driver Dummy --attempts 1 --godot "$PWD/tools/fel30/godot-native.sh" --timeout "$replay_timeout" \
        --expect-size 1920x1080 --min-images "$min_images" "$@" \
        --result-manifest "$out/$side-proof.json" res://tools/fel30/census.gd 2>&1 | tee "$out/$side-native.log"
}
for side in "${variants[@]}"; do
    project="$PWD"
    if [[ "$side" == base ]]; then project="$base"; fi
    export FEL31_SIDE="$side" FEL30_OUTPUT="$out/$side-frames" FEL30_OVERLAY="$out/$side-pack/probe.pck"
    if [[ "${3:-}" == --headless ]]; then
        prepare_pack "$project" "$out/$side-pack"
        FEL31_SELECTED=1 "${runner[@]}" --timeout "$replay_timeout" -- godot --headless \
            --fixed-fps "$replay_fps" --path "$project" --main-pack "$FEL30_OVERLAY" \
            --script res://tools/fel30/census.gd 2>&1 | tee "$out/$side-headless.log"
    elif [[ "$mode" == parity ]]; then
        prepare_pack "$project" "$out/$side-pack" --parity-base "$base"
        run_visual
    else
        prepare_pack "$project" "$out/$side-pack"
        run_visual --proof-contract "$tool_dir/native_contract.json"
    fi
done
if [[ "${3:-}" == --headless ]]; then
    python3 "$tool_dir/proof.py" settled "$out"
elif [[ "$mode" == parity ]]; then
    python3 "$tool_dir/proof.py" parity "$out"
else
    "${runner[@]}" -- godot --headless --path . --script "$tool_dir/crops.gd" -- "$out"
fi
