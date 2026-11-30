#!/bin/sh
# The visual runner validates full frames and crops. The task runner owns Godot.
set -eu
exec python3 tools/godot_task_runner.py --task-id fel-44 --stream -- godot --resolution 1920x1080 "$@"
