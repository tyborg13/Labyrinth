#!/bin/sh
# Same inputs on both sides of each pair. No quiet-host gate for headless runs.
set -eu
cd "$(dirname "$0")/../.."
BASE="${BASE:-$PWD/../release}"
OUT="${1:?Pass a new absolute output directory}"
MODE="${2:-headless}"
CASE="${3:-}"
PAIRS="${4:-3}"
C="${C:-$HOME/.claude/skills/orchestrate-codex/scripts/codex_unit.py}"

probe() {
    if [ "$MODE" = native ]; then
        python3 "$C" locked -- python3 tools/perf176/run.py "$@"
    else
        python3 tools/perf176/run.py "$@"
    fi
}

mkdir -p "$OUT"
if [ "$MODE" = native ]; then set -- --native --cold-map; else set --; fi
if [ -n "$CASE" ]; then set -- "$@" --case "$CASE"; fi
pair=1
while [ "$pair" -le "$PAIRS" ]; do
    order="before after"
    if [ "$((pair % 2))" = 0 ]; then order="after before"; fi
    for arm in $order; do
        project="$PWD"
        if [ "$arm" = before ]; then project="$BASE"; fi
        probe trace "$@" --arm "$arm" \
            --project "$project" --output "$OUT/pair-$pair-$arm"
    done
    pair=$((pair + 1))
done
if [ "$MODE" = native ]; then set -- --native; else set --; fi
if [ -n "$CASE" ]; then set -- "$@" --case "$CASE"; fi
set -- "$@" --pairs "$PAIRS"
python3 tools/perf176/compare.py --series "$OUT" "$@" > "$OUT/timing.log"
