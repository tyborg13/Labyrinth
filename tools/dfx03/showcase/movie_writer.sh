#!/bin/sh
set -eu
exec godot --windowed --resolution 1920x1080 --fixed-fps 30 \
    --write-movie "${DFX03_SHOWCASE_MOVIE:?}" "$@"
