#!/bin/sh
# Native mode is for the director. The same contracts also compare CPU bytes.
set -eu
cd "$(dirname "$0")/../.."
BASE="${BASE:-$PWD/../release}"
OUT="${1:?Pass a new absolute output directory}"
MODE="${2:-headless}"
C="${C:-$HOME/.claude/skills/orchestrate-codex/scripts/codex_unit.py}"

probe() {
    if [ "$MODE" = native ]; then
        python3 "$C" locked -- python3 tools/perf176/run.py capture "$@"
    else
        python3 tools/perf176/run.py capture-dry-run "$@"
    fi
}

mkdir -p "$OUT"
if [ "$MODE" = native ]; then
    renderer=--native
    samples="1 2"
else
    renderer=
    samples=1
fi
status=0
for motion in normal reduced; do
    flag=
    if [ "$motion" = reduced ]; then flag=--reduced-motion; fi
    for arm in before after; do
        project="$PWD"
        if [ "$arm" = before ]; then project="$BASE"; fi
        for sample in $samples; do
            probe --arm "$arm" --project "$project" ${flag:+$flag} --output "$OUT/$motion-$arm-$sample"
        done
        if [ "$MODE" = native ]; then
            python3 tools/perf176/compare.py --identity "$OUT/$motion-$arm-1" "$OUT/$motion-$arm-2" --native \
                > "$OUT/$motion-$arm-repeat.log" || status=1
        fi
    done
    python3 tools/perf176/compare.py --identity "$OUT/$motion-before-1" "$OUT/$motion-after-1" ${renderer:+$renderer} \
        > "$OUT/$motion.log" || status=1
done
exit "$status"
