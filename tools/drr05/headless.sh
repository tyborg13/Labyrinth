#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
branch=$PWD
project=$(CDPATH= cd -- "${1:?Pass the project to measure}" && pwd)
out=${2:?"Pass a fresh output directory"}
fixture_log=${3:?"Pass the drr-01 fight fixture log"}
shift 3
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$fixture_log")
export LABYRINTH_CEL_LOOK=all PYTHONDONTWRITEBYTECODE=1
if [ "$#" = 0 ]; then
    set -- rest_front rest_back walk_front walk_rear idle lance storm mantle talon roar hit death stride_front stride_rear
fi
for take do
    script=--frame-proof-script
    arguments=
    capture=$take
    case "$take" in
        stride_front|stride_rear)
            arguments=--stride-check
            capture="walk_${take#stride_}" ;;
        geometry) script=--geometry-script; capture=rest_front ;;
        geometry_162) script=--geometry-script; capture=rest_front ;;
        contact_front|contact_back) script=--rest-proof-script; capture="rest_${take#contact_}" ;;
    esac
    proof="$branch/tools/drr05/geometry.gd"
    if [ "$script" = --rest-proof-script ]; then proof="$branch/tools/drr05/contact.gd"; fi
    if [ "$take" = geometry_162 ]; then set -- --audit-art-scale 1.62; else set --; fi
    # arguments is either empty or a single fixed flag.
    python3 tools/godot_task_runner.py --task-id drr-05 --stream -- godot --headless --fixed-fps 60 --path "$project" \
        --script "$branch/tools/drr01/fight.gd" -- --dry-run --take "$capture" --fixture "$fixture" \
        "$script" "$proof" --dragon iskaldra --take-result "$out/$take.json" $arguments "$@" > "$out/$take.log" 2>&1
    sed -n -e '/DRR01 FIGHT/p' -e '/DRR01 STRIDE/p' "$out/$take.log"
done
