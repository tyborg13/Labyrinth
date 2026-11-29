#!/usr/bin/env bash
set -euo pipefail
# The production frame clock uses MovieWriter time for time-based animations.
exec godot --fixed-fps 60 --windowed --resolution 1920x1080 \
    --write-movie "${FEL18_CAPTURE_DIR:?}/clock.avi" "$@"
