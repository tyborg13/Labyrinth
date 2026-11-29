#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
digest=$(git show 0f0f74df9:scripts/section_transition.gd | shasum -a 256 | cut -d' ' -f1)
LABYRINTH_DEMO=0 exec python3 tools/godot_task_runner.py --task-id fim-02 --stream -- godot \
	--headless --path . --script tools/fim02/headless.gd -- "$digest"
