#!/bin/sh
# drr-05 matched real-fight capture, with the original drr-05 branch as A.
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
project=$PWD
baseline=$(CDPATH= cd -- "${1:?Pass the baseline worktree}" && pwd)
out=${2:?"Pass a fresh output directory"}
mode=${3:-native}
if [ "$mode" != --dry-run ]; then
    expected=dc4820ebf
    if [ "$(git -C "$baseline" rev-parse HEAD)" != "$(git rev-parse "$expected")" ] ||
        ! git -C "$baseline" diff --quiet "$expected" --; then
        printf 'DRR11 native baseline must be a clean %s checkout: %s\n' "$expected" "$baseline" >&2
        exit 2
    fi
fi
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
export LABYRINTH_TASK_ID=drr-11 LABYRINTH_CEL_LOOK=all PYTHONDONTWRITEBYTECODE=1
export DRR01_REST_HOLD_FRAMES=60
if ! python3 tools/inspection_fixture.py --task-id drr-11 --run-id drr-11-native-encounter \
    --manifest "$out/fixture.json" --scenario dragon --dragon-id iskaldra --dragon-case encounter --dragon-depth 4 \
    > "$out/fixture.log" 2>&1; then
    cat "$out/fixture.log" >&2
    exit 1
fi
fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$out/fixture.log")
sides="release branch"
if [ "$mode" = --dry-run ]; then
    sides=branch
else
    python3 tools/cel_look.py build --project "$baseline" --if-stale
    python3 tools/cel_look.py build --project "$project" --if-stale
fi
for take in rest_back rest_front idle walk_front walk_rear lance storm mantle talon roar hit death; do
    contract="$project/tools/drr01/fight_contract.json"
    case "$take" in
        rest_*) contract="$project/tools/drr11/rest_contract.json" ;;
    esac
    for side in $sides; do
        target=$project
        if [ "$side" = release ]; then target=$baseline; fi
        dir="$out/$side/$take"
        mkdir -p "$dir"
        set -- --take "$take" --fixture "$fixture" --take-result "$dir/take.json" \
            --frame-proof-script res://tools/drr05/geometry.gd
        if [ "$mode" = --dry-run ]; then
            python3 tools/godot_task_runner.py --task-id drr-11 --stream -- godot --headless --fixed-fps 60 \
                --path . --script tools/drr01/fight.gd -- --dry-run "$@"
            python3 tools/drr11/native_pack.py "$dir" "$take" --metadata-only
            continue
        fi
        export DRR01_MOVIE="$dir/capture.avi"
        python3 tools/visual_probe_runner.py "$project/tools/drr01/fight.gd" --project "$target" --task-id drr-11 \
            --no-headless --display-driver macos --audio-driver Dummy \
            --godot "$project/tools/drr01/movie_writer.sh" --timeout 120 --expect-size 1920x1080 \
            --proof-contract "$contract" --result-manifest "$dir/manifest.json" -- "$@"
    done
    if [ "$mode" != --dry-run ]; then
        python3 tools/drr01/finalize_fight.py "$out" "$take" --rest-movies
        for side in $sides; do
            python3 tools/drr11/native_pack.py "$out/$side/$take" "$take"
        done
    fi
done
