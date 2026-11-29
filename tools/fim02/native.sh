#!/usr/bin/env bash
set -euo pipefail
cd "${1:?Supply the fim-02 worktree}"
root=$PWD
mkdir -p "${2:?Supply an output directory}"
out=$(cd "$2" && pwd)
proof="$root/tools/fim02"
export LABYRINTH_CEL_LOOK=all LABYRINTH_DEMO=0 PYTHONDONTWRITEBYTECODE=1
python3 tools/cel_look.py status
baseline=$(mktemp -d "$root/.godot/fim02-release.XXXXXX")
trap 'rm -rf "$baseline"' EXIT
python3 "$proof/stage_release.py" "$baseline"

capture() {
	local mode=$1 project=$2 contract=$3 take="$out/$1"
	mkdir -p "$take"
	FIM02_MOVIE_CLOCK="$take/clock.avi" python3 tools/visual_probe_runner.py \
		--project "$project" --task-id fim-02 --no-headless --display-driver macos --audio-driver Dummy \
		--godot "$proof/movie_clock.sh" --timeout 600 --expect-size 1920x1080 \
		--proof-contract "$proof/$contract" --result-manifest "$take/manifest.json" \
		res://tools/fim02/native.gd -- "$mode" "$take"
}

capture release "$baseline" release_contract.json
rm "$out/release/clock.avi"
for mode in normal skip reduced section-ii; do
	capture "$mode" "$root" native_contract.json
	take="$out/$mode"
	read -r audio_start frames rows < <(python3 - "$take/take.json" <<'PY'
import json
import sys

with open(sys.argv[1]) as file:
    take = json.load(file)
frames = take["video_frames"]
rows = (frames + 59) // 60
print(take["first_movie_frame"] / 60, frames, rows)
PY
	)
	ffmpeg -nostdin -v error -ss "$audio_start" -i "$take/clock.avi" \
		-map 0:v:0 -map 0:a:0 -af apad -frames:v "$frames" -shortest \
		-c:v libx264 -pix_fmt yuv420p -c:a aac -movflags +faststart "$take/recording.mp4"
	ffmpeg -nostdin -v error -i "$take/recording.mp4" \
		-vf "select='not(mod(n,6))',scale=384:216,tile=10x$rows" -frames:v 1 "$take/strip-10fps.png"
	rm "$take/clock.avi"
done
ffmpeg -nostdin -v error \
	-i "$out/normal/banner.png" -i "$out/normal/dragon.png" -i "$out/normal/final.png" \
	-i "$out/release/release-fade-start.png" \
	-filter_complex 'xstack=inputs=4:layout=0_0|1920_0|0_1080|1920_1080' -frames:v 1 "$out/compare.png"
printf 'FIM02 native proof %s\n' "$out"
