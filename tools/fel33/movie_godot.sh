#!/usr/bin/env bash
set -euo pipefail
exec godot --windowed --resolution 1920x1080 --fixed-fps 60 --write-movie "${FEL33_MOTION_OUT:?}/walk.avi" "$@"
