#!/usr/bin/env bash
set -euo pipefail
tool_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$tool_dir/../.."
source "$tool_dir/replay.sh"
base="$(cd "${1:?fel-33 baseline worktree required}" && pwd)"
mkdir -p "${2:?output directory required}"
out="$(cd "$2" && pwd)"
variant="${3:-}"
dry_run="${4:-}"
motion_timeout=240
case "$variant" in
    ""|--dry-run|--headless|--review|--round2|--pixels) ;;
    *) printf 'Unknown fel-35 capture mode: %s\n' "$variant" >&2; exit 2 ;;
esac
if [[ -n "$dry_run" && ( "$variant" != --pixels || "$dry_run" != --dry-run ) ]]; then
    printf 'Expected --pixels --dry-run\n' >&2
    exit 2
fi
run_review() {
    export LABYRINTH_CEL_LOOK=all LABYRINTH_OCCLUDER_EDGE=window LABYRINTH_PROBE_WINDOW=1
    export FEL35_REVIEW_OUT="$out/review"
    mkdir -p "$FEL35_REVIEW_OUT"
    FEL35_REVIEW_BASELINE=1 "${runner[@]}" -- godot --headless --fixed-fps "$replay_fps" \
        --path "$base" --script "$tool_dir/review.gd" | tee "$out/review-baseline.log"
    FEL35_PREVIEW_BEFORE="$(sed -n 's/.*F33_PREVIEW_BASELINE hidden=//p' "$out/review-baseline.log")" \
    FEL35_FADE_BEFORE="$(sed -n 's/.*F33_FADE_BASELINE uploads=//p' "$out/review-baseline.log")" \
        python3 tools/visual_probe_runner.py --task-id fel-35 --no-headless --display-driver macos \
        --audio-driver Dummy --attempts 1 --expect-size 1920x1080 --timeout "$motion_timeout" \
        --proof-contract "$tool_dir/review_contract.json" --result-manifest "$out/review-proof.json" \
        res://tools/fel35/review.gd 2>&1 | tee "$out/review.log"
}
if [[ "$variant" == --review ]]; then
    run_review
    exit 0
fi
if [[ "$variant" == --round2 ]]; then
    export LABYRINTH_CEL_LOOK=all LABYRINTH_OCCLUDER_EDGE=window LABYRINTH_PROBE_WINDOW=1
    export FEL35_REVIEW_OUT="$out/review"
    mkdir -p "$FEL35_REVIEW_OUT"
    python3 tools/visual_probe_runner.py --task-id fel-35 --no-headless --display-driver macos \
        --audio-driver Dummy --attempts 1 --expect-size 1920x1080 --timeout "$motion_timeout" \
        --proof-contract "$tool_dir/review_2_contract.json" --result-manifest "$out/review-proof.json" \
        res://tools/fel35/review_2.gd 2>&1 | tee "$out/review.log"
    exit 0
fi
if [[ "$variant" == --pixels ]]; then prepare_inputs pixels
else prepare_inputs native
fi
if [[ "$variant" == --dry-run || "$dry_run" == --dry-run ]]; then exit 0; fi
export LABYRINTH_PROBE_WINDOW=1
sides=(base branch)
capture_side() {
    local side="$1" project="$PWD"
    if [[ "$side" == base ]]; then project="$base"; fi
    prepare_pack "$project" "$out/$side-pack"
    export FEL31_SIDE="$side" FEL30_OUTPUT="$out/$side-frames" FEL30_OVERLAY="$out/$side-pack/probe.pck"
    if [[ "$variant" == --headless ]]; then
        FEL31_SELECTED=1 "${runner[@]}" --timeout "$replay_timeout" -- godot --headless --fixed-fps "$replay_fps" \
            --path "$project" --main-pack "$FEL30_OVERLAY" --script res://tools/fel30/census.gd | tee "$out/$side-headless.log"
    else
        python3 tools/visual_probe_runner.py --project "$project" --task-id fel-35 --no-headless \
            --display-driver macos --audio-driver Dummy --attempts 1 --godot "$PWD/tools/fel30/godot-native.sh" \
            --timeout "$replay_timeout" --expect-size 1920x1080 --proof-contract "$out/native-contract.json" --min-images 1 \
            --result-manifest "$out/$side-proof.json" res://tools/fel30/census.gd 2>&1 | tee "$out/$side-native.log"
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
if [[ "$variant" == --pixels ]]; then
    capture_side branch
    python3 "$tool_dir/proof.py" pixels "$out"
    exit 0
fi
for side in "${sides[@]}"; do capture_side "$side"; done
python3 "$tool_dir/proof.py" settled "$out"
pixel_report="$(python3 "$tool_dir/proof.py" pixels "$out")"
"${runner[@]}" -- godot --headless --path . --script "$tool_dir/crops.gd" -- "$out"
export FEL35_MOTION_OUT="$out/motion"
mkdir -p "$FEL35_MOTION_OUT"
python3 tools/visual_probe_runner.py --task-id fel-35 --no-headless --display-driver macos \
    --audio-driver Dummy --attempts 1 --godot "$tool_dir/movie_godot.sh" --expect-size 1920x1080 \
    --proof-contract "$tool_dir/motion_contract.json" --result-manifest "$out/motion-proof.json" \
    --timeout "$motion_timeout" res://tools/fel35/motion.gd 2>&1 | tee "$out/motion.log"
test -s "$FEL35_MOTION_OUT/walk.avi"
printf '%s\n' "$pixel_report"
