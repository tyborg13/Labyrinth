#!/usr/bin/env bash
set -euo pipefail

export LABYRINTH_CEL_LOOK=all
capture_timeout_seconds=120
if [[ ${1:-} == --dry-run ]]; then
  exec python3 tools/godot_task_runner.py --task-id seed-01 --stream -- godot \
    --headless --path . --script tools/seed01/native_probe.gd -- --dry-run
fi

exec python3 tools/visual_probe_runner.py --task-id seed-01 --no-headless \
  --display-driver macos --audio-driver Dummy --timeout "$capture_timeout_seconds" \
  --expect-size 1920x1080 \
  --proof-contract tools/seed01/native_contract.json \
  --overwrite-result-manifest --result-manifest /private/tmp/labyrinth_codex/seed-01/native_manifest.json \
  tools/seed01/native_probe.gd
