#!/bin/sh
# Keep equivalent capture phases on renderers with different frame times.
exec godot --fixed-fps 60 "$@"
