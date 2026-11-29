#!/usr/bin/env bash
set -euo pipefail
dry_run=false
if [[ "${1:-}" == --dry-run ]]; then
    dry_run=true
    shift
fi
if [[ $# -ne 2 ]]; then
    echo "Usage: tools/fim03/native.sh [--dry-run] <worktree> <out>" >&2
    exit 2
fi
project="$(cd "$1" && pwd)"
mkdir -p "$2"
output="$(cd "$2" && pwd)"
cd "$project"
export LABYRINTH_CEL_LOOK=all
capture_timeout=420

for case_id in a b c d e a-reduced; do
    export FIM03_CASE="$case_id"
    export FIM03_OUT="$output/$case_id"
    mkdir -p "$FIM03_OUT"
    export FIM03_CAPTURE_FPS=30
    export FIM03_MOVIE_PATH="$FIM03_OUT/recording.avi"
    if [[ "$case_id" == a || "$case_id" == a-reduced || "$case_id" == e ]]; then
        export FIM03_CAPTURE_FPS=60
    fi
    if [[ "$case_id" == a-reduced || "$case_id" == e ]]; then
        export FIM03_MOVIE_PATH="$FIM03_OUT/motion-clock.avi"
    fi
    if $dry_run; then
        python3 tools/godot_task_runner.py --task-id fim-04 --stream --timeout "$capture_timeout" \
            -- godot --headless --fixed-fps "$FIM03_CAPTURE_FPS" --path . --script tools/fim03/native.gd \
            2>&1 | tee "$FIM03_OUT/dry-run.log"
        continue
    fi
    capture_args=()
    if [[ "$case_id" == a || "$case_id" == c || "$case_id" == a-reduced || "$case_id" == e ]]; then
        capture_args=(--godot "$project/tools/fim03/movie_godot.sh")
    fi
    python3 tools/visual_probe_runner.py tools/fim03/native.gd --task-id fim-04 \
        --no-headless --display-driver macos --audio-driver Dummy --attempts 1 \
        --timeout "$capture_timeout" --expect-size 1920x1080 ${capture_args[@]+"${capture_args[@]}"} \
        --proof-contract "tools/fim03/proof_$case_id.json" \
        --result-manifest "$FIM03_OUT/manifest.json" --overwrite-result-manifest \
        2>&1 | tee "$FIM03_OUT/run.log"
    if [[ "$case_id" == a || "$case_id" == c ]]; then
        python3 tools/fim03/verify_movie.py "$FIM03_MOVIE_PATH"
    fi
    if [[ "$case_id" == a ]]; then
        python3 tools/fim03/verify_handoff.py "$FIM03_MOVIE_PATH" "$FIM03_OUT/handoff_reward.json" \
            | tee -a "$FIM03_OUT/run.log"
    elif [[ "$case_id" == a-reduced || "$case_id" == e ]]; then
        rm -f "$FIM03_MOVIE_PATH"
    fi
done
