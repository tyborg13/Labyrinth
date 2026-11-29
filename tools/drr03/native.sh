#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
branch=$PWD
before=$(CDPATH= cd -- "${1:?Pass the baseline project}" && pwd)
mkdir -p "${2:?Pass a fresh output directory}"
out=$(CDPATH= cd -- "$2" && pwd)
dry=${3:-}
export PYTHONDONTWRITEBYTECODE=1 LABYRINTH_CEL_LOOK=all
python3 tools/inspection_fixture.py --task-id drr-03 --run-id "drr-03-look-$$" \
    --manifest "$out/fixture.json" --scenario dragon --dragon-id iskaldra --dragon-case encounter --dragon-depth 4 \
    > "$out/fixture.log" 2>&1
fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$out/fixture.log")
for side in before after; do
    project=$branch
    if [ "$side" = before ]; then project=$before; fi
    if [ "$dry" != --dry-run ]; then
        python3 tools/cel_look.py build --project "$project" --if-stale
    fi
    for take in rest idle; do
        dir="$out/$side/$take"
        mkdir -p "$dir"
        set -- --fixture "$fixture" --proof-out "$dir"
        if [ "$take" = rest ]; then set -- "$@" --reduced; fi
        if [ "$dry" = --dry-run ]; then
            python3 tools/godot_task_runner.py --task-id drr-03 --stream --project "$project" -- \
                godot --headless --fixed-fps 60 --path "$project" --script "$branch/tools/drr03/look.gd" -- "$@" \
                > "$dir/runner.log" 2>&1
            grep '^DRR03 look' "$dir/runner.log"
        else
            python3 tools/visual_probe_runner.py "$branch/tools/drr03/look.gd" --project "$project" --task-id drr-03 \
                --no-headless --display-driver macos --audio-driver Dummy --timeout 120 --expect-size 1920x1080 \
                --proof-contract "$branch/tools/drr03/${take}_contract.json" --result-manifest "$dir/manifest.json" -- "$@"
        fi
    done
done
if [ "$dry" = --dry-run ]; then
    python3 tools/drr03/compare_look.py "$out" --headless
else
    python3 tools/drr03/compare_look.py "$out"
fi
