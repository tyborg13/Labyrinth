#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."

mode=${1:?Expected census-iskaldra, census-guardians, board, or realtime}
proof_root=/private/tmp/labyrinth_codex/fel-86
out=$(mktemp -d "$proof_root/owner-$mode.XXXXXX")
printf 'Proof output %s\n' "$out"

case "$mode" in
    census-iskaldra|census-guardians)
        export THR_SP="$PWD/../peer-benchmark/spec/peer_benchmark/feel/fel-86"
        export THR_NATIVE_DIR="$THR_SP/thrprobe"
        export THR_PROBE="$THR_NATIVE_DIR/census.gd"
        export SCN01_TASK_ID=fel-86 THR_CLEAN=0
        if [ "$mode" = census-iskaldra ]; then
            set -- --plan "$THR_SP/thr_plan3.json"
        else
            set -- --plan "$THR_SP/thr_plan2.json" --only ashen_telegraph,cantor_telegraph,craghide_telegraph
        fi
        exec python3 "$THR_SP/thr_drive.py" --project "$PWD" --size 1920x1080             --ui-scale 1.0 --no-contact-sheet --out "$out/census" "$@"
        ;;
    board)
        export FEL86_OUTPUT="$out" LABYRINTH_CEL_LOOK=all
        exec python3 tools/visual_probe_runner.py tools/fel86/board_probe.gd --task-id fel-86 \
            --no-headless --display-driver macos --audio-driver Dummy --timeout 120 \
            --expect-size 1920x1080 --result-manifest "$out/runner.json" \
            --proof-contract tools/fel86/board_probe_contract.json
        ;;
    realtime)
        export FEL86_OUTPUT="$out" LABYRINTH_CEL_LOOK=all
        project=${2:-$PWD}
        exec python3 tools/visual_probe_runner.py tools/fel86/realtime_probe.gd --project "$project" --task-id fel-86 \
            --no-headless --display-driver macos --audio-driver Dummy --timeout 120 \
            --expect-size 1920x1080 --result-manifest "$out/runner.json" \
            --godot "$PWD/tools/fel78/realtime_godot.sh"
        ;;
    *)
        printf 'Unknown proof mode %s\n' "$mode" >&2
        exit 2
        ;;
esac
