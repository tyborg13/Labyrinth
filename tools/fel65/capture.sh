#!/bin/sh
set -eu

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ] || { [ "$#" -eq 3 ] && [ "$3" != --dry-run ]; }; then
    printf '%s\n' 'Usage: sh tools/fel65/capture.sh <release-worktree> <new-absolute-output-dir> [--dry-run]' >&2
    exit 2
fi

branch="$(cd "$(dirname "$0")/../.." && pwd)"
release="$(cd "$1" && pwd)"
output="$2"
release_revision=c2e7774fcd36eebb32389360b63ba0b10354c218
case "$output" in
    /*) ;;
    *) printf '%s\n' 'Supply an absolute output directory.' >&2; exit 2 ;;
esac
if [ "$(git -C "$release" rev-parse HEAD)" != "$release_revision" ] ||
   ! git -C "$release" diff --quiet HEAD --; then
    printf '%s\n' 'Use a release worktree with the shipped HEAD and clean tracked files.' >&2
    exit 2
fi

mkdir "$output"
export LABYRINTH_CEL_LOOK=all
capture_timeout=180
for arm in release branch; do
    mode=
    project="$branch"
    if [ "$arm" = release ]; then
        mode=--release
        project="$release"
    fi
    take="$output/$arm"
    mkdir "$take"
    (
        cd "$project"
        python3 tools/cel_look.py status
        if [ "${3:-}" = --dry-run ]; then
            python3 "$branch/tools/godot_task_runner.py" --task-id fel-65 --stream -- \
                godot --headless --fixed-fps 60 --path . --script "$branch/tools/fel65/probe.gd" -- \
                --dry-run --out "$take" ${mode:+"$mode"} > "$take/headless.log" 2>&1 || {
                cat "$take/headless.log" >&2
                exit 1
            }
            sed -n '/^FEL65 /p' "$take/headless.log"
            exit 0
        fi
        python3 tools/visual_probe_runner.py --task-id fel-65 --no-headless \
            --display-driver macos --audio-driver Dummy --timeout "$capture_timeout" \
            --expect-size 1920x1080 --proof-contract "$branch/tools/fel65/windowed_proof.json" \
            --result-manifest "$take/visual.json" "$branch/tools/fel65/probe.gd" -- \
            --out "$take" ${mode:+"$mode"}
    )
done
if [ "${3:-}" = --dry-run ]; then
    printf 'FEL65 CAPTURE DRY_RUN PASS output=%s\n' "$output"
else
    python3 "$branch/tools/fel65/report.py" capture "$output"
fi
