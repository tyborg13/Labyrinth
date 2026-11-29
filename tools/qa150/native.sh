#!/usr/bin/env bash
set -euo pipefail

worktree="$(cd "${1:?Provide the qa-150 worktree}" && pwd)"
output="${2:?Provide a new capture directory}"
mkdir -p "$(dirname "$output")"
mkdir "$output"
output="$(cd "$output" && pwd)"
touch "$output/.gdignore"
cd "$worktree"
command -v ffmpeg >/dev/null
command -v ffprobe >/dev/null

export LABYRINTH_CEL_LOOK=all FEL18_DRY_RUN=0 FEL18_MOVIE=1 FEL18_FIGHT=05 FEL18_HAND_SIZE=5
export FEL18_PERF=0 FEL18_REPLAY_DIR= FEL18_REDUCED_MOTION=0 FEL18_CAPTURE_DIR="$output"
capture_timeout=240
strip_fps=10
python3 tools/visual_probe_runner.py --task-id qa-150 --no-headless --display-driver macos \
    --audio-driver Dummy --timeout "$capture_timeout" --godot "$PWD/tools/fel18/fixed_godot.sh" \
    --expect-size 1920x1080 --proof-contract tools/qa150/native_contract.json \
    --result-manifest "$output/visual-proof.json" tools/qa150/native.gd \
    2>&1 | tee "$output/runner.log"

ffmpeg -hide_banner -loglevel error -i "$output/clock.avi" -map 0:v:0 -map 0:a:0 \
    -c:v libx264 -pix_fmt yuv420p -c:a aac -movflags +faststart -shortest "$output/empower.mp4"
ffmpeg -hide_banner -loglevel error -framerate "$strip_fps" -start_number 1 \
    -i "$output/empower-%02d.png" -vf 'scale=960:540,tile=4x1' \
    -frames:v 1 -update 1 "$output/empower-strip.png"
ffprobe -v error -show_entries stream=codec_type,width,height,avg_frame_rate \
    -of json "$output/empower.mp4" > "$output/media.json"
printf 'QA150 native output %s\n' "$output"
