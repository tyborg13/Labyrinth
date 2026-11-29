#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
. tools/drr09/common.sh
export PYTHONDONTWRITEBYTECODE=1 LABYRINTH_CEL_LOOK=off
select_dragon "${1:?Pass a dragon type}"
out=${2:?"Pass an output directory"}
side=${3:?"Pass source or branch"}
shift 3
case "$side" in
    source) project=$source_project ;;
    branch) project=$PWD ;;
    *) exit 2 ;;
esac
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
if [ -n "${DRR09_FIXTURE_LOG:-}" ]; then
    fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$DRR09_FIXTURE_LOG")
else
    fixture=$(make_fixture "$out" "$side")
fi
if [ "$#" -eq 0 ]; then
    set -- geometry held rest_front idle walk_front $actions
fi
for take do
    mkdir -p "$out/$take"
    set -- --take "$take"
    case "$take" in
        geometry) set -- "$@" --geometry ;;
        rest_front) set -- "$@" --rest-proof-script "$PWD/tools/drr05/contact.gd" ;;
        stride_front|stride_rear) set -- --take "walk_${take#stride_}" --stride-check ;;
    esac
    log="$out/$take/runner.log"
    python3 tools/godot_task_runner.py --task-id drr-09 --stream -- godot \
        --headless --fixed-fps 60 --path "$project" --script "$PWD/tools/drr09/fight.gd" -- \
        --dry-run --fixture "$fixture" --dragon "$dragon" --take-result "$out/$take/take.json" "$@" > "$log" 2>&1 ||
        { cat "$log" >&2; exit 1; }
    sed -n -e '/^DRR09 /p' -e '/^DRR01 STRIDE /p' "$log"
done
