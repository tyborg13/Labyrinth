#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
    printf '%s\n' 'Usage: sh tools/fel63/windowed.sh <release-worktree> <new-absolute-output-directory>' >&2
    exit 2
fi

candidate="$PWD"
release="$(cd "$1" && pwd)"
output="$2"
release_revision=10f7b126b051416ad790c8eab7e56df7e7e3cf36
case "$output" in
    /*) ;;
    *) printf '%s\n' 'Supply an absolute output directory.' >&2; exit 2 ;;
esac
if [ "$(git -C "$release" rev-parse HEAD)" != "$release_revision" ] ||
   ! git -C "$release" diff --quiet HEAD --; then
    printf '%s\n' 'The release worktree must have the shipped HEAD and clean tracked files.' >&2
    exit 2
fi

command -v ffmpeg >/dev/null
mkdir "$output"
mkdir -p "$release/.godot"
staging="$(mktemp -d "$release/.godot/fel63.XXXXXX")"
trap 'rm -f "$staging/probe.gd" "$staging/probe.gd.uid"; rmdir "$staging"' EXIT
cp tools/fel63/probe.gd tools/fel63/probe.gd.uid "$staging/"

export LABYRINTH_CEL_LOOK=all
noctyrax_seed=159224
capture_timeout=180
clip_fps=30
for revision in release branch; do
    project="$candidate"
    probe=tools/fel63/probe.gd
    mode=
    if [ "$revision" = release ]; then
        project="$release"
        probe="${staging#"$release"/}/probe.gd"
        mode=--release
    fi
    take="$output/$revision"
    mkdir "$take"
    (
        cd "$project"
        python3 tools/cel_look.py status
        python3 tools/inspection_fixture.py --task-id fel-63 --run-id "fel-63-$revision-$$" \
            --manifest "$take/fixture.json" --scenario dragon --dragon-id noctyrax \
            --dragon-depth 24 --dragon-case encounter --seed "$noctyrax_seed"
        python3 tools/visual_probe_runner.py --task-id fel-63 --no-headless \
            --display-driver macos --audio-driver Dummy --timeout "$capture_timeout" \
            --expect-size 1920x1080 --proof-contract "$candidate/tools/fel63/windowed_proof.json" \
            --result-manifest "$take/visual.json" "$probe" -- \
            --manifest "$take/fixture.json" --out "$take" ${mode:+"$mode"}
    )
    ffmpeg -nostdin -v error -framerate "$clip_fps" -i "$take/frames/%04d.png" \
        -c:v libx264 -pix_fmt yuv420p -movflags +faststart "$take/noctyrax-walk.mp4"
done
