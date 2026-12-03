#!/bin/sh
set -eu
exec godot --windowed --resolution 1920x1080 --max-fps 60 "$@"
