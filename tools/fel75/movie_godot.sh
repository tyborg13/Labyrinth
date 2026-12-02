#!/bin/sh
set -eu
exec godot --disable-vsync --windowed --resolution 1920x1080 --fixed-fps 60 \
    --write-movie "${FEL75_OUTPUT:?}/census.avi" "$@"
