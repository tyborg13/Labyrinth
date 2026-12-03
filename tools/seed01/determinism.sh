#!/usr/bin/env bash
set -euo pipefail

proof=/private/tmp/labyrinth_codex/seed-01
mkdir -p "$proof"
for profile in clean carry-ins; do
  python3 tools/godot_task_runner.py --task-id seed-01 --stream -- godot \
    --headless --path . --script tools/seed01/determinism.gd -- "$profile" "$proof/determinism-$profile.json"
done
python3 - "$proof" <<'PY'
import json
import sys
from pathlib import Path

proof = Path(sys.argv[1])
first, second = [(proof / f'determinism-{launch}.json').read_bytes() for launch in ('clean', 'carry-ins')]
a, b = json.loads(first), json.loads(second)
for key in ('map', 'first_section', 'opening_boons', 'path'):
    if a[key] != b[key]:
        raise SystemExit(f'SEED01 DETERMINISM: FAIL {key}. Compare {proof}/determinism-{{clean,carry-ins}}.json')
if first != second:
    raise SystemExit('SEED01 DETERMINISM: FAIL snapshot bytes differ')
print('SEED01 DETERMINISM: PASS (byte-identical map, all first-section encounters, opening boons, first three reward offers and first event pick; clean and carry-in processes)')
PY
