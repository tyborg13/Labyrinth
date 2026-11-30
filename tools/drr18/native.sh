#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
branch=$PWD
task_id=drr-18
export LABYRINTH_TASK_ID="$task_id" LABYRINTH_CEL_LOOK=all PYTHONDONTWRITEBYTECODE=1
base=${1:?"Pass the d4397ee6a base worktree"}
out=${2:?"Pass an output directory"}
shift 2
takes=${*:-"rest_front rest_back idle_rear walk_rear turn claw breath coil eclipse hit death"}
mkdir -p "$out"
if ! contents=$(ls -Aq "$out"); then
    printf '%s\n' "DRR18 native could not list output directory: $out" >&2
    exit 1
fi
if [ -n "$contents" ]; then
    printf '%s\n' "DRR18 native output already contains proof: $out" >&2
    exit 1
fi
# This fixed child is the atomic claim, including when two launches saw an empty directory.
mkdir "$out/contracts"
out=$(CDPATH= cd -- "$out" && pwd)
if [ "$base" != --dry-run ]; then
    base=$(CDPATH= cd -- "$base" && pwd)
    test "$(git -C "$base" rev-parse --short=9 HEAD)" = d4397ee6a
    git -c core.fsmonitor=false -C "$base" diff --quiet HEAD --
fi
python3 tools/drr18/fight_contracts.py prepare "$out/contracts" $takes
python3 tools/inspection_fixture.py --task-id "$task_id" --run-id "drr18-native-$$" \
    --manifest "$out/fixture.json" --scenario dragon --dragon-id noctyrax \
    --dragon-case encounter --dragon-depth 24 > "$out/fixture.log" 2>&1
fixture=$(python3 tools/drr18/finalize_fight.py --fixture-log "$out/fixture.log")
if [ "$base" = --dry-run ]; then
    export LABYRINTH_CEL_LOOK=off
    status=0
    for take in $takes; do
        dir="$out/branch/$take"
        mkdir -p "$dir"
        python3 tools/godot_task_runner.py --task-id "$task_id" --stream -- godot \
            --headless --fixed-fps 60 --path . --script tools/drr18/fight.gd -- \
            --dry-run --take "$take" --fixture "$fixture" --take-result "$dir/take.json" \
            > "$dir/runner.log" 2>&1 || {
                printf '%s\n' "Take $take failed. See $dir/runner.log" >&2
                status=1
            }
        sed -n '/DRR18 /p' "$dir/runner.log"
    done
    python3 tools/drr18/fight_contracts.py check "$out" $takes || status=1
    exit "$status"
fi
python3 tools/cel_look.py build --project "$base" --if-stale
python3 tools/cel_look.py build --project "$branch" --if-stale
for side in release branch; do
    project=$branch
    if [ "$side" = release ]; then project=$base; fi
    dir="$out/$side/front-parity"
    mkdir -p "$dir"
    LABYRINTH_CEL_LOOK=off python3 tools/visual_probe_runner.py "$branch/tools/drr18/front_frames.gd" \
        --project "$project" --task-id "$task_id" --no-headless --display-driver macos --audio-driver Dummy \
        --timeout 180 --expect-size 512x512 --proof-contract "$branch/tools/drr18/front_contract.json" \
        --result-manifest "$dir/manifest.json" -- "$dir/pixels.json"
done
python3 tools/drr18/contact_sheets.py parity "$out"
for take in $takes; do
    for side in release branch; do
        project=$branch
        dir="$out/$side/$take"
        mkdir -p "$dir"
        set -- --take "$take" --fixture "$fixture" --take-result "$dir/take.json"
        if [ "$side" = release ]; then project=$base; set -- "$@" --baseline; fi
        DRR18_MOVIE="$dir/capture.avi" python3 tools/visual_probe_runner.py "$branch/tools/drr18/fight.gd" \
            --project "$project" --task-id "$task_id" --no-headless --display-driver macos --audio-driver Dummy \
            --godot "$branch/tools/drr18/movie_writer.sh" --timeout 120 --expect-size 1920x1080 \
            --proof-contract "$out/contracts/$take.json" --result-manifest "$dir/manifest.json" -- "$@"
    done
    python3 tools/drr18/finalize_fight.py "$out" "$take"
done
if [ -f "$out/branch/rest_front/rest_front_1x.png" ] && [ -f "$out/branch/rest_back/rest_back_1x.png" ]; then
    python3 tools/drr18/contact_sheets.py rests "$out"
fi
python3 tools/cutout_workflow.py render experiments/cutouts/noctyrax/v04 --task-id "$task_id" --output "$out/editable-reel"
python3 tools/cutout_workflow.py verify-render experiments/cutouts/noctyrax/v04 --output "$out/editable-reel"
