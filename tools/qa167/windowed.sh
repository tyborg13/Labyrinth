#!/bin/sh
# Run from the qa-167 worktree. Pass a prepared checkout of base 46126250f.
set -u

task_project=$(pwd -P)
base_project=$(cd "${1:?Supply a prepared checkout of 46126250f}" && pwd -P) || exit 1
output="$task_project/.godot/qa-167/windowed"
mkdir -p "$output" || exit 1
export LABYRINTH_CEL_LOOK=all
status=0

capture() {
	project=$1
	revision=$2
	manifest="$output/noctyrax-$revision-fixture.json"
	python3 tools/visual_probe_runner.py --project "$project" --task-id qa-167 --timeout 120 \
		--no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 \
		--proof-contract tools/qa167/character_back_proof.json \
		--result-manifest "$output/character-$revision-visual.json" \
		"$task_project/tools/qa167/character_back_capture.gd" || status=1
	python3 tools/visual_probe_runner.py --project "$project" --task-id qa-167 --timeout 120 \
		--no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 \
		--proof-contract tools/qa167/turn_order_proof.json \
		--result-manifest "$output/turn-order-$revision-visual.json" \
		tests/turn_order_animation_probe.gd || status=1
	if python3 tools/inspection_fixture.py --project "$project" --task-id qa-167 \
		--run-id "qa167-noctyrax-$revision" --manifest "$manifest" \
		--scenario dragon --dragon-id noctyrax --dragon-case encounter --dragon-depth 24 --seed 7262026; then
		python3 tools/visual_probe_runner.py --project "$project" --task-id qa-167 --timeout 120 \
			--no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 \
			--proof-contract tools/hud05/windowed_proof.json \
			--result-manifest "$output/noctyrax-$revision-visual.json" \
			tools/hud05/capture.gd -- --manifest "$manifest" --dragon noctyrax --label "$revision" --out "$output" || status=1
	else
		status=1
	fi
}

capture "$base_project" release
capture "$task_project" branch
exit "$status"
