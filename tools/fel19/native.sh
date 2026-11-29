#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
export LABYRINTH_CEL_LOOK=all PYTHONDONTWRITEBYTECODE=1
tool_dir="$PWD/tools/fel19"
capture_root="$tool_dir/captures"
capture_timeout=240
probe=tools/fel19/census.gd

if [[ $# == 1 && $1 == --dry-run ]]; then
    mkdir -p "$capture_root"
    touch "$capture_root/.gdignore"
    export FEL19_HEADLESS_JSON="$capture_root/headless/timeline.json"
    python3 tools/godot_task_runner.py --task-id fel-19 --stream -- godot \
        --headless --path . --script "$probe"
    python3 "$tool_dir/report.py" --headless "$FEL19_HEADLESS_JSON"
    python3 "$tool_dir/report.py" --check
    printf 'FEL19 WINDOWED COMMAND cd %q && bash tools/fel19/native.sh\n' "$PWD"
    exit 0
fi
if (( $# != 0 )); then
    printf 'Usage: %s [--dry-run]\n' "$0" >&2
    exit 2
fi

command -v ffmpeg >/dev/null
command -v ffprobe >/dev/null
mkdir -p "$capture_root"
touch "$capture_root/.gdignore"
run_dir="$(mktemp -d "$capture_root/native.XXXXXX")"
printf 'FEL19 NATIVE OUTPUT %s\n' "$run_dir"

for prefix in 02 05 07 11 12; do
    fixture_paths=("$PWD"/tools/fel01/fixtures/"$prefix"-*/)
    if [[ ${#fixture_paths[@]} != 1 || ! -d ${fixture_paths[0]} ]]; then
        printf 'Expected one fel-01 fixture with prefix %s\n' "$prefix" >&2
        exit 1
    fi
    fixture="${fixture_paths[0]%/}"
    export FEL19_FIXTURE="${fixture##*/}"
    export FEL19_CAPTURE_DIR="$run_dir/$FEL19_FIXTURE"
    mkdir "$FEL19_CAPTURE_DIR"
    python3 tools/visual_probe_runner.py --task-id fel-19 --no-headless \
        --display-driver macos --timeout "$capture_timeout" \
        --expect-size 1920x1080 --proof-contract tools/fel19/proof_contract.json \
        --result-manifest "$FEL19_CAPTURE_DIR/visual-proof.json" "$probe" \
        2>&1 | tee "$FEL19_CAPTURE_DIR/runner.log"
    python3 "$tool_dir/report.py" --fixture "$FEL19_CAPTURE_DIR"
done
python3 "$tool_dir/report.py" --native "$run_dir"
