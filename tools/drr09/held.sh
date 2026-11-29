#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
. tools/drr09/common.sh
export PYTHONDONTWRITEBYTECODE=1 LABYRINTH_CEL_LOOK=all
mode=${1:?"Pass --dry-run or --native"}
out=${2:?"Pass a fresh output directory"}
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
baseline=$(CDPATH= cd -- ../drr-05 && pwd)
if [ "$(git -C "$baseline" rev-parse --short=9 HEAD)" != dc4820ebf ] || ! git -C "$baseline" diff --quiet HEAD --; then
    printf 'DRR09 requires the unchanged drr-05 checkout for held comparisons\n' >&2
    exit 1
fi
case "$mode" in
    --dry-run) export LABYRINTH_CEL_LOOK=off ;;
    --native) python3 tools/cel_look.py status --project "$baseline" ;;
    *) exit 2 ;;
esac
for dragon in iskaldra vyraketh zekarion vaeloryx; do
    depth=4
    fixture=$(make_fixture "$out/$dragon" held)
    for side in source branch; do
        project=$PWD
        if [ "$side" = source ]; then project=$baseline; fi
        dir="$out/$dragon/$side"
        mkdir -p "$dir"
        set -- --dragon "$dragon" --take held --fixture "$fixture" --take-result "$dir/take.json"
        if [ "$mode" = --dry-run ]; then
            python3 tools/godot_task_runner.py --task-id drr-09 --stream -- godot --headless --fixed-fps 60 \
                --path "$project" --script "$PWD/tools/drr09/fight.gd" -- --dry-run "$@" > "$dir/runner.log" 2>&1 ||
                { cat "$dir/runner.log" >&2; exit 1; }
        else
            DRR01_MOVIE="$dir/capture.avi" python3 tools/visual_probe_runner.py "$PWD/tools/drr09/fight.gd" \
                --project "$project" --task-id drr-09 --no-headless --display-driver macos --audio-driver Dummy \
                --godot "$PWD/tools/drr01/movie_writer.sh" --timeout 120 --expect-size 1920x1080 \
                --proof-contract tools/drr09/held_contract.json --result-manifest "$dir/manifest.json" -- "$@"
        fi
    done
    set --
    if [ "$mode" = --native ]; then set -- --native; fi
    python3 tools/drr09/held.py "$dragon" "$out/$dragon/source" "$out/$dragon/branch" "$baseline" "$@"
done
