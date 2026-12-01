#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
task_dir="$PWD"
dry=0
if [[ "${1:-}" == --dry-run ]]; then
	dry=1
	shift
fi
if [[ "$#" != 2 ]]; then
	echo "Usage: $0 [--dry-run] <release worktree> <output dir>" >&2
	exit 2
fi
release_dir="$(cd "$1" && pwd)"
release_commit=3632f2492
capture_timeout_seconds=300
if [[ "$(git -C "$release_dir" rev-parse --short=9 HEAD)" != "$release_commit" ]] || \
	[[ -n "$(git -C "$release_dir" diff --name-only HEAD --)" ]]; then
	echo "POL90 FAIL expected clean release $release_commit at $release_dir" >&2
	exit 1
fi
mkdir -p "$2"
output_dir="$(cd "$2" && pwd)"
export LABYRINTH_CEL_LOOK=all
unset LABYRINTH_POL90_BASELINE
entry="$task_dir/tools/pol90/probe.gd"
for side in release branch; do
	project="$task_dir"
	export LABYRINTH_POL90_RELEASE=0
	if [[ "$side" == release ]]; then
		project="$release_dir"
		export LABYRINTH_POL90_RELEASE=1
	fi
	export LABYRINTH_POL90_OUTPUT="$output_dir/$side"
	# Require fresh witnesses and frames.
	mkdir "$LABYRINTH_POL90_OUTPUT"
	if [[ "$dry" == 1 ]]; then
		python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless \
			--path "$project" --script "$entry" -- --dry-capture
	else
		python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy \
			--task-id pol-90 --timeout "$capture_timeout_seconds" --expect-size 1920x1080 \
			--proof-contract tools/pol90/capture_contract.json \
			--result-manifest "$output_dir/$side-probe.json" --project "$project" "$entry"
	fi
done
diff -u "$output_dir/release/fight-states.json" "$output_dir/branch/fight-states.json"
diff -u "$output_dir/release/lineup-witness.json" "$output_dir/branch/lineup-witness.json"
if [[ "$dry" == 0 ]]; then
	python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless --path . \
		--script tools/pol90/compose.gd -- "$output_dir"
fi
