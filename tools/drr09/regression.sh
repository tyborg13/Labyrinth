#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
export PYTHONDONTWRITEBYTECODE=1
out=${1:?"Pass an output directory"}
mkdir -p "$out"
d="$PWD/../drr-05/output/drr05"
set --
for path in "$d"/branch/live/*.json; do
    name=${path##*/}
    for dir in "$d/round1/live" "$d/round1/final-live"; do
        if [ -s "$dir/$name" ]; then path="$dir/$name"; fi
    done
    set -- "$@" "$path"
done
python3 tools/drr05/fit_options.py "$d/round2/camera/geometry.json" \
    --live-geometry "$d/branch/geometry.json" --live "$@" --dragon iskaldra \
    --report "$out/fit.json" --options-out "$out/options.json" > "$out/fit.log"
cmp "$d/round2/fit.json" "$out/fit.json"
cmp tools/drr05/options.json "$out/options.json"
printf '%s\n' 'DRR09 DRR05_REGRESSION iskaldra options=byte_identical PASS'
