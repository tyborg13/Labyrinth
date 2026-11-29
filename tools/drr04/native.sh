#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
branch=$PWD
export PYTHONDONTWRITEBYTECODE=1 LABYRINTH_CEL_LOOK=all
mode=native
if [ "${1:-}" = --dry-run ]; then
    mode=headless
    shift
fi
baseline=$(CDPATH= cd -- "${1:?Pass the drr-01 worktree}" && pwd)
shift
out=${1:?Pass a fresh output directory}
shift
takes=${*:-"roar idle rest_front walk_front claw breath coil eclipse hit death"}
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
fixture() {
    name=$1
    python3 tools/inspection_fixture.py --task-id drr-04 --run-id "drr04-$name" \
        --manifest "$out/$name-fixture.json" --scenario dragon --dragon-id noctyrax --dragon-depth 24 \
        --dragon-case "$name" > "$out/$name-fixture.log" 2>&1
    python3 tools/drr01/finalize_fight.py "$out/$name-fixture.log" --fixture-log
}
encounter=$(fixture encounter)
pre_battle=$(fixture pre_battle)
if [ "$mode" = headless ]; then
    dry_fights() {
        side=$1
        project=$2
        failed=0
        for take in $takes; do
            dir="$out/$side/$take"
            mkdir -p "$dir"
            if ! python3 tools/godot_task_runner.py --project "$project" --task-id drr-04 --stream -- \
                godot --headless --fixed-fps 60 --path "$project" --script "$branch/tools/drr04/fight.gd" \
                -- --dry-run --take "$take" --fixture "$encounter" --take-result "$dir/take.json" \
                > "$dir/runner.log" 2>&1; then
                failed=1
                printf '%s\n' "$side $take failed. See $dir/runner.log" >&2
            fi
            sed -n "s/^DRR04 FIGHT/DRR04 FIGHT $side/p" "$dir/runner.log"
        done
        return "$failed"
    }
    dry_fights release "$baseline" &
    release_pid=$!
    dry_fights branch "$branch" &
    branch_pid=$!
    failed=0
    wait "$release_pid" || failed=1
    wait "$branch_pid" || failed=1
    python3 tools/godot_task_runner.py --task-id drr-04 --stream -- godot --headless --fixed-fps 60 --path . \
        --script tools/drr04/surfaces.gd -- "$encounter" "$pre_battle" --dry-run > "$out/surfaces.log" 2>&1 || failed=1
    sed -n '/DRR04 SURFACE/p' "$out/surfaces.log"
    exit "$failed"
fi
python3 tools/cel_look.py build --project "$baseline" --if-stale
python3 tools/cel_look.py build --project "$branch" --if-stale
for side in release branch; do
    project=$branch
    if [ "$side" = release ]; then project=$baseline; fi
    dir="$out/$side/surfaces"
    mkdir -p "$dir"
    python3 tools/visual_probe_runner.py "$branch/tools/drr04/surfaces.gd" --project "$project" --task-id drr-04 \
        --no-headless --display-driver macos --audio-driver Dummy --timeout 120 --expect-size 1920x1080 \
        --proof-contract tools/drr04/surfaces_contract.json --result-manifest "$dir/manifest.json" -- "$encounter" "$pre_battle"
    dir="$out/$side/rear"
    mkdir -p "$dir"
    python3 tools/visual_probe_runner.py "$branch/tools/drr04/rear_frames.gd" --project "$project" --task-id drr-04 \
        --no-headless --display-driver macos --audio-driver Dummy --timeout 180 --expect-size 512x512 \
        --proof-contract tools/drr04/rear_contract.json --result-manifest "$dir/manifest.json" -- "$dir/digests.json"
done
rear_failed=0
python3 tools/drr04/compare_rear.py "$out" || rear_failed=1
python3 tools/drr01/finalize_fight.py "$out" surfaces
for take in $takes; do
    for side in release branch; do
        project=$branch
        if [ "$side" = release ]; then project=$baseline; fi
        dir="$out/$side/$take"
        mkdir -p "$dir"
        DRR01_MOVIE="$dir/capture.avi" python3 tools/visual_probe_runner.py "$branch/tools/drr04/fight.gd" \
            --project "$project" --task-id drr-04 --no-headless --display-driver macos --audio-driver Dummy \
            --godot "$branch/tools/drr01/movie_writer.sh" --timeout 120 --expect-size 1920x1080 \
            --proof-contract tools/drr04/fight_contract.json --result-manifest "$dir/manifest.json" \
            -- --take "$take" --fixture "$encounter" --take-result "$dir/take.json"
    done
    python3 tools/drr01/finalize_fight.py "$out" "$take"
done
python3 tools/cutout_workflow.py render experiments/cutouts/noctyrax/v03 --task-id drr-04 --output "$out/editable-reel"
python3 tools/cutout_workflow.py verify-render experiments/cutouts/noctyrax/v03 --output "$out/editable-reel"
python3 tools/drr04/case_contacts.py "$out/editable-reel"
exit "$rear_failed"
