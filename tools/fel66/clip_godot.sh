#!/bin/sh
# Fixed process deltas keep each saved frame at its 30 fps playback timestamp.
exec godot --fixed-fps 30 "$@"
