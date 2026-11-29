#!/usr/bin/env bash
set -euo pipefail

tool_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$tool_dir/../.."
command -v ffmpeg >/dev/null
command -v ffprobe >/dev/null
python3 tools/cel_look.py status
export LABYRINTH_CEL_LOOK=all FEL18_DRY_RUN=0 FEL18_MOVIE=1 FEL18_FIGHT=05 FEL18_HAND_SIZE=5
export FEL18_PERF=0 FEL18_REPLAY_DIR= FEL18_REDUCED_MOTION=0
capture_timeout=240
mkdir -p "$tool_dir/captures"
touch "$tool_dir/captures/.gdignore"
output="$(mktemp -d "$tool_dir/captures/movie.XXXXXX")"
printf 'FEL24 movie output %s\n' "$output"
"$tool_dir/stage_release.sh" "$output/release-project"

for side in release branch; do
    project="$PWD"
    if [[ "$side" == release ]]; then project="$output/release-project"; fi
    take="$output/$side"
    mkdir "$take"
    FEL18_CAPTURE_DIR="$take"         python3 tools/visual_probe_runner.py --project "$project" --task-id fel-24         --no-headless --display-driver macos --audio-driver Dummy --timeout "$capture_timeout"         --godot "$PWD/tools/fel18/fixed_godot.sh" --expect-size 1920x1080         --proof-contract "$tool_dir/movie_contract.json"         --result-manifest "$take/visual-proof.json" tools/fel18/probe.gd         2>&1 | tee "$take/runner.log"
done

python3 "$tool_dir/movie.py" "$output"
