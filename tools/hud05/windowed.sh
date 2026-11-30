#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
    printf '%s\n' 'Usage: sh tools/hud05/windowed.sh <release-worktree> <new-absolute-proof-directory>' >&2
    exit 2
fi

candidate="$PWD"
release="$(cd "$1" && pwd)"
proof="$2"
case "$proof" in
    /*) ;;
    *) printf '%s\n' 'Supply an absolute proof directory.' >&2; exit 2 ;;
esac

if [ "$(git -C "$release" rev-parse HEAD)" != 4936e0cae611d431f2a51d631c38c2431dc3e925 ] ||
   ! git -C "$release" diff --quiet HEAD --; then
    printf '%s\n' 'The release worktree must have the shipped HEAD and clean tracked files.' >&2
    exit 2
fi

mkdir "$proof"
release_stage=".godot/hud05-owner-probe-$$"
mkdir -p "$release/$release_stage"
cp tools/hud05/capture.gd tools/hud05/placements.gd "$release/$release_stage/"

for revision in release branch; do
    project="$candidate"
    script="tools/hud05/capture.gd"
    if [ "$revision" = release ]; then
        project="$release"
        script="$release_stage/capture.gd"
    fi
    (
        cd "$project"
        python3 tools/cel_look.py status
        for dragon in noctyrax iskaldra; do
            depth=4
            if [ "$dragon" = noctyrax ]; then depth=24; fi
            take="$dragon-$revision"
            fixture="$proof/$take-fixture.json"
            LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id hud-05 \
                --run-id "hud05-$take-$$" --manifest "$fixture" --scenario dragon \
                --dragon-id "$dragon" --dragon-case encounter --dragon-depth "$depth"
            LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --task-id hud-05 \
                --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 \
                --proof-contract "$candidate/tools/hud05/windowed_proof.json" \
                --result-manifest "$proof/$take-visual.json" "$script" -- \
                --manifest "$fixture" --dragon "$dragon" --label "$revision" --out "$proof"
        done
    )
done
