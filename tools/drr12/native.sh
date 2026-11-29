#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
export LABYRINTH_TASK_ID=drr-12 LABYRINTH_CEL_LOOK=all PYTHONDONTWRITEBYTECODE=1
capture_fps=60
native_timeout=120

out=${1:?"Pass an output directory"}
mode=${2:-}
case "$mode" in
    ''|--dry-run) ;;
    *) printf 'Unknown mode %s\n' "$mode" >&2; exit 2 ;;
esac
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
if [ -z "$mode" ]; then
    python3 tools/cel_look.py build --if-stale
fi

for dragon in iskaldra tharokh noctyrax vyraketh zekarion vaeloryx; do
    dir="$out/$dragon"
    mkdir -p "$dir"
    depth=20
    if [ "$dragon" = noctyrax ]; then depth=24; fi
    python3 tools/inspection_fixture.py --task-id drr-12 --run-id "drr12-$$-$dragon" \
        --manifest "$dir/fixture.json" --scenario dragon --dragon-id "$dragon" \
        --dragon-depth "$depth" --dragon-case encounter > "$dir/fixture.log" 2>&1 ||
        { cat "$dir/fixture.log" >&2; exit 1; }
    fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$dir/fixture.log")
    set -- --dragon "$dragon" --fixture "$fixture"
    if [ "$mode" = --dry-run ]; then
        case "$dragon" in
            vyraketh|zekarion|vaeloryx) set -- "$@" --geometry-out "$dir/geometry.json" ;;
        esac
        python3 tools/godot_task_runner.py --task-id drr-12 --stream -- \
            godot --headless --fixed-fps "$capture_fps" --path . --script tools/drr12/encounter.gd -- --dry-run "$@" \
            > "$dir/encounter.log" 2>&1 || { cat "$dir/encounter.log" >&2; exit 1; }
        sed -n '/^DRR12 ENCOUNTER /p' "$dir/encounter.log"
    else
        python3 tools/visual_probe_runner.py tools/drr12/encounter.gd --task-id drr-12 \
            --no-headless --display-driver macos --audio-driver Dummy --timeout "$native_timeout" \
            --expect-size 1920x1080 --proof-contract tools/drr12/native_contract.json \
            --result-manifest "$dir/manifest.json" -- "$@"
    fi
done

if [ -z "$mode" ]; then
    python3 tools/drr12/contact_sheet.py "$out"
fi
