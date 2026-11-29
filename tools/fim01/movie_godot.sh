#!/bin/sh
set -eu
exec godot --fixed-fps 30 --write-movie "${FIM01_MOVIE_PATH:?Movie output path required}" "$@"
