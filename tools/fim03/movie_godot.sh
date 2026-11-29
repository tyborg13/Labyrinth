#!/usr/bin/env bash
set -euo pipefail
# AVI includes Godot's own mixed audio track even with the Dummy audio driver.
recording_fps="${FIM03_CAPTURE_FPS:-30}"
exec godot --windowed --resolution 1920x1080 --fixed-fps "$recording_fps" --write-movie "${FIM03_MOVIE_PATH:?}" "$@" -- --fixed-fps "$recording_fps"
