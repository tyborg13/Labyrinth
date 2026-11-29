#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
branch=$PWD
export PYTHONDONTWRITEBYTECODE=1 LABYRINTH_CEL_LOOK=all
takes="roar idle rest_front rest_back walk_front walk_rear talon lance storm mantle hit death"
reel=1
surfaces=0
map=0
held=0
depth=4
task_id=${LABYRINTH_TASK_ID:-drr-01}
mode=native
if [ "${1:-}" = --dry-run ]; then
    mode=headless
    shift
    release=$branch
else
    release=$(CDPATH= cd -- "${1:?Pass the release worktree}" && pwd)
    shift
fi
out=${1:?"Pass a fresh output directory"}
shift
if [ "${1:-}" = --takes ]; then
    shift
    [ "$#" -gt 0 ] || { echo 'Supply at least one take after --takes' >&2; exit 2; }
    takes=
    reel=0
    for take do
        case "$take" in
            editable_reel) reel=1 ;;
            surfaces) surfaces=1 ;;
            map) map=1 ;;
            held) held=1 ;;
            roar|idle|rest_front|rest_back|walk_front|walk_rear|talon|lance|storm|mantle|hit|death)
                takes="$takes $take" ;;
            *) printf 'Unknown take: %s\n' "$take" >&2; exit 2 ;;
        esac
    done
elif [ "$#" -gt 0 ]; then
    takes="$*"
    [ "$mode" != headless ] || reel=0
fi
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
if [ -n "$takes" ] || [ "$surfaces" = 1 ]; then
    python3 tools/inspection_fixture.py --task-id "$task_id" --run-id "$task_id-native-encounter" \
        --manifest "$out/fixture.json" --scenario dragon --dragon-id iskaldra --dragon-case encounter --dragon-depth "$depth" \
        > "$out/fixture.log" 2>&1
    fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$out/fixture.log")
fi
if [ "$surfaces" = 1 ] || [ "$map" = 1 ]; then
    python3 tools/inspection_fixture.py --task-id "$task_id" --run-id drr-01-native-pre-battle \
        --manifest "$out/pre-battle-fixture.json" --scenario dragon --dragon-id iskaldra --dragon-case pre_battle --dragon-depth "$depth" \
        > "$out/pre-battle-fixture.log" 2>&1
    pre_battle=$(python3 tools/drr01/finalize_fight.py --fixture-log "$out/pre-battle-fixture.log")
fi
if [ "$held" = 1 ]; then
    held_fixtures="$out/held-fixtures.txt"
    : > "$held_fixtures"
    for spec in vyraketh:4 zekarion:20 tharokh:8 noctyrax:24 vaeloryx:16; do
        dragon=${spec%:*}
        dragon_depth=${spec#*:}
        python3 tools/inspection_fixture.py --task-id "$task_id" --run-id "$task_id-held-$dragon" \
            --manifest "$out/$dragon-fixture.json" --scenario dragon --dragon-id "$dragon" \
            --dragon-case encounter --dragon-depth "$dragon_depth" > "$out/$dragon-fixture.log" 2>&1
        python3 tools/drr01/finalize_fight.py --fixture-log "$out/$dragon-fixture.log" >> "$held_fixtures"
    done
fi
if [ "$mode" = headless ]; then
    failed=0
    for take in $takes; do
        mkdir -p "$out/$take"
        if ! python3 tools/godot_task_runner.py --task-id "$task_id" --stream -- godot --headless --fixed-fps 60 --path . \
            --script tools/drr01/fight.gd -- --dry-run --take "$take" --fixture "$fixture" \
            --take-result "$out/$take/take.json" > "$out/$take/runner.log" 2>&1; then
            failed=1
        fi
        sed -n '/DRR01 FIGHT/p' "$out/$take/runner.log"
    done
    if [ "$surfaces" = 1 ]; then
        python3 tools/godot_task_runner.py --task-id "$task_id" --stream -- godot --headless --fixed-fps 60 --path . \
            --script tools/drr01/surfaces.gd -- "$fixture" "$pre_battle" --dry-run > "$out/surfaces.log" 2>&1 || failed=1
        sed -n '/DRR01 SURFACE/p' "$out/surfaces.log"
    fi
    if [ "$map" = 1 ]; then
        python3 tools/godot_task_runner.py --task-id "$task_id" --stream -- godot --headless --fixed-fps 60 --path . \
            --script tools/drr01/map.gd -- "$pre_battle" > "$out/map.log" 2>&1 || failed=1
        sed -n '/DRR01 MAP/p' "$out/map.log"
    fi
    if [ "$held" = 1 ]; then
        python3 tools/godot_task_runner.py --task-id "$task_id" --stream -- godot --headless --fixed-fps 60 --path . \
            --script tools/drr01/held.gd -- "$held_fixtures" "$out/held-bounds.json" > "$out/held.log" 2>&1 || failed=1
        sed -n '/DRR01 HELD/p' "$out/held.log"
    fi
    if [ "$reel" = 1 ]; then
        python3 tools/godot_task_runner.py --task-id "$task_id" --stream -- godot --headless --path . \
            --script tools/cutout_pipeline/preview.gd -- --case "$branch/experiments/cutouts/iskaldra/v03/cutout.json" --check-only \
            > "$out/editable-check.log" 2>&1 || failed=1
        sed -n '/CUTOUT_WORKFLOW_EDITABLE_CHECK/p' "$out/editable-check.log"
    fi
    exit "$failed"
fi
if [ -n "$takes" ] || [ "$surfaces" = 1 ] || [ "$map" = 1 ] || [ "$held" = 1 ]; then
    python3 tools/cel_look.py build --project "$release" --if-stale
    python3 tools/cel_look.py build --project "$branch" --if-stale
fi
for take in $takes; do
    for side in release branch; do
        project=$branch
        if [ "$side" = release ]; then project=$release; fi
        dir="$out/$side/$take"
        mkdir -p "$dir"
        export DRR01_MOVIE="$dir/capture.avi"
        set -- --take "$take" --fixture "$fixture" --take-result "$dir/take.json"
        contract=tools/drr01/fight_contract.json
        case "$take" in
            rest_front|rest_back)
                if [ -n "${DRR01_REST_PROOF_SCRIPT:-}" ]; then
                    set -- "$@" --rest-proof-script "$DRR01_REST_PROOF_SCRIPT" --dragon iskaldra
                    contract=${DRR01_REST_PROOF_CONTRACT:?}
                fi ;;
        esac
        python3 tools/visual_probe_runner.py "$branch/tools/drr01/fight.gd" --project "$project" --task-id "$task_id" \
            --no-headless --display-driver macos --audio-driver Dummy --godot "$branch/tools/drr01/movie_writer.sh" \
            --timeout 120 --expect-size 1920x1080 --proof-contract "$contract" \
            --result-manifest "$dir/manifest.json" -- "$@"
    done
    if [ "${DRR01_REST_MOVIES:-0}" = 1 ]; then
        python3 tools/drr01/finalize_fight.py "$out" "$take" --rest-movies
    else
        python3 tools/drr01/finalize_fight.py "$out" "$take"
    fi
done
native_stills() {
    name=$1
    shift
    for side in release branch; do
        project=$branch
        if [ "$side" = release ]; then project=$release; fi
        dir="$out/$side/$name"
        mkdir -p "$dir"
        if [ "$name" = held ]; then
            set -- "$held_fixtures" "$dir/bounds.json"
        fi
        python3 tools/visual_probe_runner.py "$branch/tools/drr01/$name.gd" --project "$project" --task-id "$task_id" \
            --no-headless --display-driver macos --audio-driver Dummy --timeout 120 --expect-size 1920x1080 \
            --proof-contract "tools/drr01/${name}_contract.json" --result-manifest "$dir/manifest.json" -- "$@"
    done
    python3 tools/drr01/finalize_fight.py "$out" "$name"
}
if [ "$surfaces" = 1 ]; then
    native_stills surfaces "$fixture" "$pre_battle"
fi
if [ "$map" = 1 ]; then
    native_stills map "$pre_battle"
fi
if [ "$held" = 1 ]; then
    native_stills held
fi
if [ "$reel" = 1 ]; then
    python3 tools/cutout_workflow.py render experiments/cutouts/iskaldra/v03 --task-id "$task_id" --output "$out/editable-reel"
    python3 tools/cutout_workflow.py verify-render experiments/cutouts/iskaldra/v03 --output "$out/editable-reel"
fi
