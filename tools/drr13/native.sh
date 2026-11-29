#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
branch=$PWD
export LABYRINTH_TASK_ID=drr-13 LABYRINTH_CEL_LOOK=all PYTHONDONTWRITEBYTECODE=1
baseline=${1:?"Pass the drr-12 worktree, --dry-run, --size-feedback or --size-feedback-dry-run"}
out=${2:?"Pass a fresh output directory"}
shift 2
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
depth=8
takes=${*:-"rest_front rest_back idle_front idle_rear walk_rear turn claw brace breath stonewake faultline hit death"}
size_feedback=
case "$baseline" in
    --size-feedback|--size-feedback-dry-run)
        size_feedback=--size-feedback
        takes=${*:-"rest_front rest_back turn claw"}
        ;;
esac
python3 tools/inspection_fixture.py --task-id drr-13 --run-id drr13-capture-encounter \
    --manifest "$out/fixture.json" --scenario dragon --dragon-id tharokh \
    --dragon-case encounter --dragon-depth "$depth" > "$out/fixture.log" 2>&1
fixture=$(python3 tools/drr13/finalize.py fixture "$out")
if [ "$baseline" = --dry-run ] || [ "$baseline" = --size-feedback-dry-run ]; then
    status=0
    for take in $takes; do
        dir="$out/$take"
        mkdir -p "$dir"
        python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot \
            --headless --fixed-fps 60 --path . --script tools/drr13/fight.gd -- \
            --dry-run --dragon tharokh --take "$take" --fixture "$fixture" \
            --take-result "$dir/take.json" $size_feedback > "$dir/runner.log" 2>&1 || status=1
        sed -n '/DRR13 /p; /DRR09 FIGHT/p' "$dir/runner.log"
    done
    exit "$status"
fi
if [ "$baseline" = --size-feedback ]; then
    python3 tools/cel_look.py build --if-stale
    for take in $takes; do
        dir="$out/$take"
        mkdir -p "$dir"
        DRR01_MOVIE="$dir/capture.avi" python3 tools/visual_probe_runner.py tools/drr13/fight.gd \
            --task-id drr-13 --no-headless --display-driver macos --audio-driver Dummy \
            --godot "$branch/tools/drr01/movie_writer.sh" --timeout 120 --expect-size 1920x1080 \
            --proof-contract tools/drr13/fight_contract.json --result-manifest "$dir/manifest.json" \
            -- --take "$take" --dragon tharokh --fixture "$fixture" --take-result "$dir/take.json" --size-feedback
    done
    python3 tools/drr13/finalize.py size-feedback "$out"
    exit
fi
baseline=$(CDPATH= cd -- "$baseline" && pwd)
if [ "$(git -C "$baseline" rev-parse --short=9 HEAD)" != 82eaf1b89 ] ||
        ! git -C "$baseline" diff --quiet HEAD --; then
    printf '%s\n' 'DRR13 requires an unchanged drr-12 worktree at 82eaf1b89' >&2
    exit 1
fi
python3 tools/cel_look.py build --project "$baseline" --if-stale
python3 tools/cel_look.py build --project "$branch" --if-stale
for side in release branch; do
    project=$branch
    if [ "$side" = release ]; then project=$baseline; fi
    dir="$out/$side/front-parity"
    mkdir -p "$dir"
    LABYRINTH_CEL_LOOK=off python3 tools/visual_probe_runner.py "$branch/tools/drr13/front_frames.gd" \
        --project "$project" --task-id drr-13 --no-headless --display-driver macos --audio-driver Dummy \
        --timeout 180 --expect-size 512x512 --proof-contract "$branch/tools/drr13/front_contract.json" \
        --result-manifest "$dir/manifest.json" -- "$dir/pixels.json"
done
python3 tools/drr13/finalize.py parity "$out"
for take in $takes; do
    for side in release branch; do
        project=$branch
        dir="$out/$side/$take"
        mkdir -p "$dir"
        set -- --take "$take" --dragon tharokh --fixture "$fixture" --take-result "$dir/take.json"
        if [ "$side" = release ]; then project=$baseline; set -- "$@" --baseline; fi
        DRR01_MOVIE="$dir/capture.avi" python3 tools/visual_probe_runner.py "$branch/tools/drr13/fight.gd" \
            --project "$project" --task-id drr-13 --no-headless --display-driver macos --audio-driver Dummy \
            --godot "$branch/tools/drr01/movie_writer.sh" --timeout 120 --expect-size 1920x1080 \
            --proof-contract "$branch/tools/drr13/fight_contract.json" --result-manifest "$dir/manifest.json" -- "$@"
    done
    python3 tools/drr01/finalize_fight.py "$out" "$take"
done
if [ -f "$out/release/rest_front/take.json" ] && [ -f "$out/release/rest_back/take.json" ] &&
        [ -f "$out/branch/rest_front/take.json" ] && [ -f "$out/branch/rest_back/take.json" ]; then
    python3 tools/drr13/finalize.py rests "$out"
fi
python3 tools/cutout_workflow.py render experiments/cutouts/tharokh/v04 --task-id drr-13 --output "$out/editable-reel"
python3 tools/cutout_workflow.py verify-render experiments/cutouts/tharokh/v04 --output "$out/editable-reel"
python3 tools/drr13/finalize.py clips "$out"
