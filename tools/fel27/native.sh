#!/usr/bin/env bash
set -euo pipefail

if (( $# != 2 )); then
    printf 'Usage: %s <release worktree> <out dir>\n' "$0" >&2
    exit 2
fi
tool_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
branch="$(cd "$tool_dir/../.." && pwd)"
release="$(cd "$1" && pwd)"
mkdir -p "$2"
out="$(cd "$2" && pwd)"
cd "$branch"

export LABYRINTH_CEL_LOOK=all LABYRINTH_PROBE_WINDOW=1
export FEL27_CHECKPOINTS="${FEL27_CHECKPOINTS:-$branch/../fel-20/tools/fel20/captures/headless-descent/checkpoints}"
command -v ffmpeg >/dev/null
command -v ffprobe >/dev/null
for number in 00007 00008 00066 00115; do
    test -f "$FEL27_CHECKPOINTS/$number/run.save" || {
        printf 'Missing fel-20 checkpoint %s in %s\n' "$number" "$FEL27_CHECKPOINTS" >&2
        exit 2
    }
done
if [[ -e "$out/release" || -e "$out/branch" ]]; then
    printf 'Use a fresh output directory: %s\n' "$out" >&2
    exit 2
fi

floor_status=0
for take in map_prebattle start event board reach_exit event_continue; do
    for build in release branch; do
        project="$branch"
        if [[ "$build" == release ]]; then project="$release"; fi
        take_out="$out/$build/$take"
        mkdir -p "$take_out"
        FEL27_BUILD="$build" FEL27_CASE="$take" FEL27_OUTPUT="$take_out" \
            python3 tools/visual_probe_runner.py --task-id fel-27 --project "$project" --no-headless \
                --display-driver macos --timeout 120 --expect-size 1920x1080 \
                --proof-contract "$tool_dir/proof_contract.json" --result-manifest "$take_out/visual-proof.json" \
                "$tool_dir/probe.gd" 2>&1 | tee "$take_out/runner.log"
        python3 "$tool_dir/native_report.py" encode "$take_out/$take"
    done
    python3 "$tool_dir/native_report.py" combine "$out" "$take"
    python3 "$tool_dir/floor_check.py" "$out/$take.mp4" | tee "$out/$take-floor.txt" || floor_status=1
done
python3 "$tool_dir/native_report.py" report "$out"
exit "$floor_status"
