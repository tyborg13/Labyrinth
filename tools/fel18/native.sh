#!/usr/bin/env bash
set -euo pipefail

tool_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$tool_dir/../.."
export LABYRINTH_CEL_LOOK=all
capture_timeout=900

case "$#:${1:-}" in
    0:) mode=native ;;
    1:--dry-run) mode=dry ;;
    *) printf 'Usage: %s [--dry-run]\n' "$0" >&2; exit 2 ;;
esac

mkdir -p "$tool_dir/captures"
touch "$tool_dir/captures/.gdignore"
output="$(mktemp -d "$tool_dir/captures/$mode.XXXXXX")"
printf 'FEL18 output %s\n' "$output"
if [[ "$mode" == dry ]]; then
    FEL18_CAPTURE_DIR="$output" FEL18_DRY_RUN=1 FEL18_FIGHT= FEL18_HAND_SIZE= \
        python3 tools/godot_task_runner.py --task-id fel-18 --stream -- godot \
        --headless --fixed-fps 60 --path . --script tools/fel18/probe.gd \
        2>&1 | tee "$output/runner.log"
    python3 tools/fel18/report.py batch "$output" --headless
    exit 0
fi

command -v ffmpeg >/dev/null
python3 tools/cel_look.py status
export FEL18_DRY_RUN=0
for fight in 02 05 07 12; do
    for hand in 3 5 7 10; do
        batch="$output/$fight-$hand"
        mkdir "$batch"
        FEL18_CAPTURE_DIR="$batch" FEL18_FIGHT="$fight" FEL18_HAND_SIZE="$hand" \
            python3 tools/visual_probe_runner.py --task-id fel-18 --no-headless \
            --display-driver macos --audio-driver Dummy --timeout "$capture_timeout" \
            --godot "$tool_dir/fixed_godot.sh" --expect-size 1920x1080 \
            --proof-contract "$tool_dir/proof_contract.json" \
            --result-manifest "$batch/visual-proof.json" tools/fel18/probe.gd \
            2>&1 | tee "$batch/runner.log"
        python3 tools/fel18/report.py batch "$batch"
        rm -f "$batch/clock.avi" "$batch/clock.wav"
    done
done
python3 tools/fel18/report.py census "$output" "$tool_dir/census.md"
