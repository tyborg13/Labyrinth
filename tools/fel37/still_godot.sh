#!/usr/bin/env bash
set -euo pipefail
exec godot --windowed --resolution 1920x1080 --fixed-fps 60 --main-pack "${FEL37_STILL_PACK:?missing still proof pack}" "$@"
