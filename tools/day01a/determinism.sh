#!/usr/bin/env bash
set -euo pipefail

proof=${LABYRINTH_DAILY_PROOF_DIR:-/private/tmp/labyrinth_codex/day-01a}
mkdir -p "$proof"
for profile in clean carry-ins; do
  python3 tools/godot_task_runner.py --task-id day-01a --stream -- godot \
    --headless --path . --script tools/day01a/determinism.gd -- "$profile" "$proof/determinism-$profile.json" | tee "$proof/determinism-$profile.log"
done
cmp "$proof/determinism-clean.json" "$proof/determinism-carry-ins.json"
print_message="DAILY DETERMINISM: PASS (byte-identical 60 recipes, Section I map, fight rosters and starting tiles, opening boons, and first three route rewards)"
printf '%s\n' "$print_message"
