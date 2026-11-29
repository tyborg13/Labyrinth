#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
branch=$PWD
export PYTHONDONTWRITEBYTECODE=1 LABYRINTH_CEL_LOOK=all
mode=native
if [ "${1:-}" = --dry-run ]; then
    mode=headless
    baseline=$branch
else
    baseline=$(CDPATH= cd -- "${1:?Pass the drr-01 worktree}" && pwd)
fi
shift
out=${1:?Pass a fresh output directory}
shift
takes=${*:-"roar idle rest_front walk_front claw breath stonewake faultline hit death"}
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
fixture() {
    name=$1
    python3 tools/inspection_fixture.py --task-id drr-02 --run-id "drr02-$name" \
        --manifest "$out/$name-fixture.json" --scenario dragon --dragon-id tharokh --dragon-depth 8 \
        --dragon-case "$name" > "$out/$name-fixture.log" 2>&1
    python3 tools/drr01/finalize_fight.py "$out/$name-fixture.log" --fixture-log
}
encounter=$(fixture encounter)
pre_battle=$(fixture pre_battle)
if [ "$mode" = headless ]; then
    failed=0
    for take in $takes; do
        dir="$out/$take"
        mkdir -p "$dir"
        python3 tools/godot_task_runner.py --task-id drr-02 --stream -- godot --headless --fixed-fps 60 --path . \
            --script tools/drr02/fight.gd -- --dry-run --take "$take" --fixture "$encounter" \
            --take-result "$dir/take.json" > "$dir/runner.log" 2>&1 || failed=1
        sed -n '/DRR02 FIGHT/p' "$dir/runner.log"
    done
    python3 tools/godot_task_runner.py --task-id drr-02 --stream -- godot --headless --fixed-fps 60 --path . \
        --script tools/drr02/surfaces.gd -- "$encounter" "$pre_battle" --dry-run > "$out/surfaces.log" 2>&1 || failed=1
    sed -n '/DRR02 SURFACE/p' "$out/surfaces.log"
    exit "$failed"
fi
python3 tools/cel_look.py build --project "$baseline" --if-stale
python3 tools/cel_look.py build --project "$branch" --if-stale
for side in release branch; do
    project=$branch
    if [ "$side" = release ]; then project=$baseline; fi
    dir="$out/$side/surfaces"
    mkdir -p "$dir"
    python3 tools/visual_probe_runner.py "$branch/tools/drr02/surfaces.gd" --project "$project" --task-id drr-02 \
        --no-headless --display-driver macos --audio-driver Dummy --timeout 120 --expect-size 1920x1080 \
        --proof-contract tools/drr02/surfaces_contract.json --result-manifest "$dir/manifest.json" -- "$encounter" "$pre_battle"
    dir="$out/$side/rear"
    mkdir -p "$dir"
    python3 tools/visual_probe_runner.py "$branch/tools/drr02/rear_frames.gd" --project "$project" --task-id drr-02 \
        --no-headless --display-driver macos --audio-driver Dummy --timeout 180 --expect-size 512x512 \
        --proof-contract tools/drr02/rear_contract.json --result-manifest "$dir/manifest.json" -- "$dir/digests.json"
done
rear_failed=0
python3 tools/drr02/compare_rear.py "$out" || rear_failed=1
python3 tools/drr01/finalize_fight.py "$out" surfaces
for take in $takes; do
    for side in release branch; do
        project=$branch
        if [ "$side" = release ]; then project=$baseline; fi
        dir="$out/$side/$take"
        mkdir -p "$dir"
        DRR01_MOVIE="$dir/capture.avi" python3 tools/visual_probe_runner.py "$branch/tools/drr02/fight.gd" \
            --project "$project" --task-id drr-02 --no-headless --display-driver macos --audio-driver Dummy \
            --godot "$branch/tools/drr01/movie_writer.sh" --timeout 120 --expect-size 1920x1080 \
            --proof-contract tools/drr02/fight_contract.json --result-manifest "$dir/manifest.json" \
            -- --take "$take" --fixture "$encounter" --take-result "$dir/take.json"
    done
    python3 tools/drr01/finalize_fight.py "$out" "$take"
done
python3 tools/cutout_workflow.py render experiments/cutouts/tharokh/v04 --task-id drr-02 --output "$out/editable-reel"
python3 tools/cutout_workflow.py verify-render experiments/cutouts/tharokh/v04 --output "$out/editable-reel"
python3 tools/drr02/case_contacts.py "$out/editable-reel"
exit "$rear_failed"
