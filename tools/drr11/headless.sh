#!/bin/sh
# Record the production registration, then prove both synthetic edits.
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
export PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 LABYRINTH_TASK_ID=drr-11
mode=proof
case "${1:-}" in
    --geometry-only) mode=geometry; shift ;;
esac
out=${1:-"$PWD/output/drr11"}
case "$out" in
    /*) ;;
    *) out="$PWD/$out" ;;
esac
mkdir -p "$out"
python3 tools/output_gdignore.py
if ! LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-11 --run-id drr-11-headless \
    --manifest "$out/fixture.json" --scenario dragon --dragon-id iskaldra --dragon-case encounter --dragon-depth 4 \
    > "$out/fixture.log" 2>&1; then
    cat "$out/fixture.log" >&2
    exit 1
fi
fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$out/fixture.log")
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id drr-11 --stream -- godot --headless --fixed-fps 60 \
    --path . --script tools/drr01/fight.gd -- --dry-run --take rest_front --fixture "$fixture" \
    --geometry-script res://tools/drr05/geometry.gd --dragon iskaldra --take-result "$out/geometry.json"
if [ "$mode" = geometry ]; then
    exit 0
fi
python3 tools/drr11/guide.py front --measure-only --geometry "$out/geometry.json" --out "$out"
python3 tools/drr11/guide.py rear --geometry "$out/geometry.json" --out "$out"
python3 tools/drr11/install_tail.py --view rear \
    --edit spec/art_identity/adoptions/iskaldra/rear/raw_inputs/iskaldra_rear.png --geometry "$out/geometry.json" \
    --dry-run --out "$out/identity"
python3 tools/drr11/install_tail.py --view rear --edit "$out/blockout_rear.png" --geometry "$out/geometry.json" \
    --dry-run --out "$out/blockout-install"
printf '%s\n' 'DRR11 READY tools=4'
