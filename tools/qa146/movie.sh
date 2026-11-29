#!/usr/bin/env bash
set -euo pipefail

tool_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$tool_dir/../.."
command -v ffmpeg >/dev/null
command -v ffprobe >/dev/null
python3 tools/cel_look.py status
export LABYRINTH_CEL_LOOK=all FEL18_DRY_RUN=0 FEL18_MOVIE=1 FEL18_FIGHT=05 FEL18_HAND_SIZE=5
export FEL18_PERF=0 FEL18_REPLAY_DIR= FEL18_REDUCED_MOTION=0
export FEL24_RELEASE_COMMIT=e20cebc1918fffd0b686dce084dc69cd68259dc1
capture_timeout=240
task_id="${QA146_TASK_ID:-qa-146}"
mkdir -p "$tool_dir/captures"
touch "$tool_dir/captures/.gdignore"
output="$(mktemp -d "$tool_dir/captures/movie.XXXXXX")"
printf 'QA146 movie output %s\n' "$output"
tools/fel24/stage_release.sh "$output/release-project"
mkdir -p "$output/release-project/tools/"{qa144,qa146}
cp tools/qa144/hover_watch.gd "$output/release-project/tools/qa144/"
cp "$tool_dir/movie.gd" "$tool_dir/movie.gd.uid" "$output/release-project/tools/qa146/"

for side in release branch; do
    project="$PWD"
    replay=""
    if [[ "$side" == release ]]; then project="$output/release-project"; else replay="$output/release/movie.json"; fi
    take="$output/$side"
    mkdir "$take"
    QA146_MOVIE_SIDE="$side" QA146_MOVIE_REPLAY="$replay" FEL18_CAPTURE_DIR="$take" \
        python3 tools/visual_probe_runner.py --project "$project" --task-id "$task_id" \
        --no-headless --display-driver macos --audio-driver Dummy --timeout "$capture_timeout" \
        --godot "$PWD/tools/fel18/fixed_godot.sh" --expect-size 1920x1080 \
        --proof-contract "$tool_dir/movie_contract.json" \
        --result-manifest "$take/visual-proof.json" tools/qa146/movie.gd \
        2>&1 | tee "$take/runner.log"
done

python3 -B tools/fel24/movie.py "$output"
