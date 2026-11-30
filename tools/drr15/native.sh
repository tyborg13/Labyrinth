#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
branch=$PWD
export LABYRINTH_TASK_ID=drr-15 LABYRINTH_CEL_LOOK=all PYTHONDONTWRITEBYTECODE=1
dry_run=
if [ "${1:-}" = --dry-run ]; then
    dry_run=1
    shift
fi
if [ -n "$dry_run" ] && [ ! -f "${1:-}/project.godot" ]; then
    set -- "$branch/../release" "$@"
fi
base=${1:?"Pass the 4f1ced177 base worktree"}
out=${2:?"Pass an output directory"}
shift 2
takes=${*:-"rest_front rest_back idle_rear walk_rear turn storm_claw authored_claw tempest_breath skybreak hud_rear hud_rear_mirrored call_wisps hit death"}
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
base=$(CDPATH= cd -- "$base" && pwd)
test "$(git -C "$base" rev-parse --short=9 HEAD)" = 4f1ced177
git -C "$base" diff --quiet HEAD --
python3 tools/inspection_fixture.py --task-id drr-15 --run-id drr15-native-encounter \
    --manifest "$out/fixture.json" --scenario dragon --dragon-id zekarion \
    --dragon-case encounter --dragon-depth 20 > "$out/fixture.log" 2>&1
fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$out/fixture.log")
if [ -n "$dry_run" ]; then
    status=0
    for take in $takes; do
        for side in release branch; do
            project=$branch
            dir="$out/$side/$take"
            mkdir -p "$dir"
            set -- --dry-run --take "$take" --fixture "$fixture" --take-result "$dir/take.json"
            if [ "$side" = release ]; then project=$base; set -- "$@" --baseline; fi
            python3 tools/godot_task_runner.py --project "$project" --task-id drr-15 --stream -- godot \
                --headless --fixed-fps 60 --path "$project" --script "$branch/tools/drr15/fight.gd" -- "$@" \
                > "$dir/runner.log" 2>&1 || status=1
            sed -n '/DRR15 /p' "$dir/runner.log"
        done
    done
    [ "$status" -eq 0 ] || exit "$status"
    python3 "$branch/tools/drr15/fight_receipts.py" "$out" $takes
    exit
fi
python3 tools/cel_look.py build --project "$base" --if-stale
python3 tools/cel_look.py build --project "$branch" --if-stale
for side in release branch; do
    project=$branch
    if [ "$side" = release ]; then project=$base; fi
    dir="$out/$side/front-parity"
    mkdir -p "$dir"
    LABYRINTH_CEL_LOOK=off python3 tools/visual_probe_runner.py "$branch/tools/drr15/front_frames.gd" \
        --project "$project" --task-id drr-15 --no-headless --display-driver macos --audio-driver Dummy \
        --timeout 180 --expect-size 512x512 --proof-contract "$branch/tools/drr15/front_contract.json" \
        --result-manifest "$dir/manifest.json" -- "$dir/pixels.json"
done
python3 tools/drr13/finalize.py parity "$out"
for take in $takes; do
    for side in release branch; do
        project=$branch
        dir="$out/$side/$take"
        mkdir -p "$dir"
        set -- --take "$take" --fixture "$fixture" --take-result "$dir/take.json"
        if [ "$side" = release ]; then project=$base; set -- "$@" --baseline; fi
        DRR01_MOVIE="$dir/capture.avi" python3 tools/visual_probe_runner.py "$branch/tools/drr15/fight.gd" \
            --project "$project" --task-id drr-15 --no-headless --display-driver macos --audio-driver Dummy \
            --godot "$branch/tools/drr01/movie_writer.sh" --timeout 120 --expect-size 1920x1080 \
            --proof-contract "$branch/tools/drr15/fight_contract.json" --result-manifest "$dir/manifest.json" -- "$@"
    done
    python3 tools/drr01/finalize_fight.py "$out" "$take"
done
python3 tools/drr13/finalize.py rests "$out"
python3 tools/cutout_workflow.py render experiments/cutouts/zekarion/v04 --task-id drr-15 --output "$out/editable-reel"
python3 tools/cutout_workflow.py verify-render experiments/cutouts/zekarion/v04 --output "$out/editable-reel"
python3 tools/drr15/contact_sheets.py "$out/editable-reel"
