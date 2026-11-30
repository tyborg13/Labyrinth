#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
. tools/drr19/claim.sh
branch=$PWD
export LABYRINTH_TASK_ID=drr-19 LABYRINTH_CEL_LOOK=all PYTHONDONTWRITEBYTECODE=1
mode=native
if [ "${1:-}" = --dry-run ]; then mode=headless; shift; fi
base=$(CDPATH= cd -- "${1:?Pass the release worktree}" && pwd)
out=${2:?"Pass an empty proof directory"}
shift 2
takes=${*:-"rest_front rest_back idle_front idle_rear walk_rear turn maw kindle crownfire cinderfall roar hit death"}
test "$(git -C "$base" rev-parse HEAD)" = d4397ee6ad88615d674c6ea2a6fed1854ec11bcd
git -c core.fsmonitor=false -C "$base" diff --quiet HEAD --
claim_output "$out"
out=$(CDPATH= cd -- "$out" && pwd)
python3 tools/drr19/fight_contracts.py prepare "$out/contracts" $takes
if [ "$mode" = headless ]; then export LABYRINTH_CEL_LOOK=off; fi
python3 tools/inspection_fixture.py --task-id drr-19 --run-id "drr19-encounter-$$" \
    --manifest "$out/fixture.json" --scenario dragon --dragon-id vyraketh \
    --dragon-case encounter --dragon-depth 4 > "$out/fixture.log" 2>&1
fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$out/fixture.log")
status=0
if [ "$mode" = native ]; then
    for project in "$base" "$branch"; do
        python3 tools/cel_look.py build --project "$project" --if-stale || status=1
    done
fi
for take in $takes; do
    for side in release branch; do
        project=$branch
        if [ "$side" = release ]; then project=$base; fi
        dir="$out/$side/$take"
        mkdir -p "$dir"
        if [ "$mode" = headless ]; then
            python3 tools/godot_task_runner.py --project "$project" --task-id drr-19 --stream -- godot \
                --headless --fixed-fps 60 --path "$project" --script "$branch/tools/drr19/fight.gd" -- \
                --dry-run --side "$side" --take "$take" --fixture "$fixture" --take-result "$dir/take.json" \
                > "$dir/runner.log" 2>&1 || status=1
        else
            DRR01_MOVIE="$dir/capture.avi" python3 tools/visual_probe_runner.py "$branch/tools/drr19/fight.gd" \
                --project "$project" --task-id drr-19 --no-headless --display-driver macos --audio-driver Dummy \
                --godot "$branch/tools/drr01/movie_writer.sh" --timeout 120 --expect-size 1920x1080 \
                --proof-contract "$out/contracts/$take.json" --result-manifest "$dir/manifest.json" \
                -- --side "$side" --take "$take" --fixture "$fixture" --take-result "$dir/take.json" \
                > "$dir/runner.log" 2>&1 || status=1
        fi
        sed -n '/DRR19 /p' "$dir/runner.log"
    done
    if [ "$mode" = native ]; then
        python3 tools/drr01/finalize_fight.py "$out" "$take" || status=1
    fi
done
if [ "$mode" = headless ]; then
    python3 tools/drr19/fight_contracts.py check "$out" $takes || status=1
else
    if [ -f "$out/release/rest_front/rest_front_1x.png" ] && [ -f "$out/branch/rest_back/rest_back_1x.png" ]; then
        python3 tools/drr19/native_finish.py rests "$out" || status=1
    fi
    for side in release branch; do
        project=$branch
        if [ "$side" = release ]; then project=$base; fi
        live="$out/$side/live"
        mkdir "$live"
        set -- --fixture "$fixture" --take-result "$live/take.json"
        if [ "$side" = release ]; then set -- "$@" --baseline; fi
        python3 tools/visual_probe_runner.py "$branch/tools/drr19/live.gd" \
            --project "$project" --task-id drr-19 --no-headless --display-driver macos --audio-driver Dummy \
            --timeout 120 --expect-size 1920x1080 --proof-contract tools/drr19/live_contract.json \
            --result-manifest "$live/manifest.json" -- "$@" || status=1
        dir="$out/$side/front-parity"
        mkdir "$dir"
        LABYRINTH_CEL_LOOK=off python3 tools/visual_probe_runner.py "$branch/tools/drr19/front_frames.gd" \
            --project "$project" --task-id drr-19 --no-headless --display-driver macos --audio-driver Dummy \
            --timeout 180 --expect-size 512x512 --proof-contract tools/drr19/front_contract.json \
            --result-manifest "$dir/manifest.json" -- "$dir/pixels.json" || status=1
    done
    python3 tools/drr19/parity.py "$out/release/live/take.json" "$out/branch/live/take.json" || status=1
    python3 tools/drr19/native_finish.py parity "$out" || status=1
    python3 tools/cutout_workflow.py render experiments/cutouts/vyraketh/v05 --task-id drr-19 \
        --output "$out/editable-reel" || status=1
    python3 tools/cutout_workflow.py verify-render experiments/cutouts/vyraketh/v05 \
        --output "$out/editable-reel" || status=1
fi
exit "$status"
