#!/bin/sh
# Director-only Metal timing and 1920x1080 pixel proof.
set -eu
cd "$(dirname "$0")/../.."
OUT="${1:?Pass a new absolute output directory}"
status=0
sh tools/perf176/series.sh "$OUT/timing" native || status=1
sh tools/perf176/identity.sh "$OUT/identity" native || status=1
exit "$status"
