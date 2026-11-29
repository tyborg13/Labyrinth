#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
. tools/drr09/common.sh
export LABYRINTH_TASK_ID=drr-09 LABYRINTH_CEL_LOOK=all PYTHONDONTWRITEBYTECODE=1
out=${1:?"Pass a fresh output directory"}
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
python3 tools/cel_look.py build --if-stale
status=0
for type in tharokh noctyrax; do
    select_dragon "$type"
    python3 tools/cel_look.py status --project "$source_project"
    fixture=$(make_fixture "$out/$dragon" native)
    for take in rest_front idle walk_front $actions; do
        for side in release branch; do
            project=$PWD
            if [ "$side" = release ]; then project=$source_project; fi
            dir="$out/$dragon/$side/$take"
            mkdir -p "$dir"
            contract="$PWD/tools/drr09/take_contract.json"
            set -- --take "$take" --dragon "$dragon" --fixture "$fixture" --take-result "$dir/take.json"
            if [ "$take" = rest_front ]; then
                contract="$PWD/tools/drr09/rest_contract.json"
                set -- "$@" --rest-proof-script "$PWD/tools/drr05/contact.gd"
            fi
            DRR01_MOVIE="$dir/capture.avi" python3 tools/visual_probe_runner.py "$PWD/tools/drr09/fight.gd" \
                --project "$project" --task-id drr-09 --no-headless --display-driver macos --audio-driver Dummy \
                --godot "$PWD/tools/drr01/movie_writer.sh" --timeout 120 --expect-size 1920x1080 \
                --proof-contract "$contract" --result-manifest "$dir/manifest.json" -- "$@"
        done
        python3 tools/drr09/native.py "$out/$dragon" "$source_project" "$dragon" "$take" || status=1
    done
done
if [ "$status" = 0 ]; then printf '%s\n' 'DRR09 NATIVE PASS types=2'; fi
exit "$status"
