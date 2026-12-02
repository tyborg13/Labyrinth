#!/bin/sh
set -eu
if [ "$#" -ne 2 ]; then
    printf '%s\n' 'Usage: tools/fel72/capture.sh <release-worktree> <out>' >&2
    exit 2
fi
exec python3 "$(dirname "$0")/capture.py" "$@"
