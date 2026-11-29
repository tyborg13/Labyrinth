#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
base=${1:?Pass the drr-03 baseline worktree}
out=${2:?Pass the audit output directory}
rest_take=${3:?Pass the branch rest_front take.json}
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
export PYTHONDONTWRITEBYTECODE=1 OPENBLAS_NUM_THREADS=1 LABYRINTH_CEL_LOOK=off
cp "$base/scripts/vaeloryx_cutout/motion.gd" "$out/baseline_motion.gd"
python3 tools/cutout_workflow.py validate experiments/cutouts/vaeloryx/v03
python3 tools/godot_task_runner.py --task-id drr-08 --stream -- godot --headless --path . \
    --script tools/drr08/sample_poses.gd -- "$out/poses.json" "$out/baseline_motion.gd"
audit_status=0
python3 tools/drr08/audit_poses.py "$out" --baseline "$base" --board-take "$rest_take" || audit_status=$?
python3 tools/drr08/footprint.py "$out/poses.json" "$rest_take" tests/approved_asset_pins.json "$out/footprint.json"
exit "$audit_status"
