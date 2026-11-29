#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."

export LABYRINTH_CEL_LOOK=all
export PYTHONDONTWRITEBYTECODE=1
work="${FEL22_PROOF_ROOT:-$PWD/tools/fel22/.work}"
mkdir -p "$work"
touch "$work/.gdignore"

run() {
    local label="$1" mode="$2" baseline="$3"
    local timeout=300
    if [[ "$mode" == matrix ]]; then timeout=1800; fi
    FEL22_OUTPUT="$work/$label" FEL22_MODE="$mode" FEL22_BASELINE="$baseline" \
        python3 tools/godot_task_runner.py --task-id fel-22 --stream --timeout "$timeout" -- godot \
        --headless --path . --fixed-fps 60 --script tools/fel22/census.gd 2>&1 | tee "$work/$label.log"
}

case "${1:-all}" in
    census)
        run baseline census 1
        run branch census 0
        python3 tools/fel22/compare.py "$work/baseline/timeline.json" "$work/branch/timeline.json"
        ;;
    matrix|aim) run "$1" "$1" 0 ;;
    exceptions)
        FEL22_OUTPUT="$work/exceptions" \
            python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot \
            --headless --path . --fixed-fps 60 --script tools/fel22/exceptions.gd 2>&1 | tee "$work/exceptions.log"
        ;;
    all)
        bash tools/fel22/headless.sh census
        bash tools/fel22/headless.sh matrix
        bash tools/fel22/headless.sh aim
        bash tools/fel22/headless.sh exceptions
        ;;
    *) printf 'Usage: %s [all|census|matrix|aim|exceptions]\n' "$0" >&2; exit 2 ;;
esac
