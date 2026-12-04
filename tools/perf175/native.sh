#!/bin/sh
# Director-only WindowServer proof. The fresh app starts cold, then repeats each
# case with the same app and renderer caches warm.
set -eu
cd "$(dirname "$0")/../.."
DT="$PWD/spec/peer_benchmark/director_tools"
C="${C:-$HOME/.claude/skills/orchestrate-codex/scripts/codex_unit.py}"
BASE="${BASE:-$PWD/../release}"
OUT="${1:?Pass a new absolute output directory}"

native() {
    sh "$DT/wait_owner_idle.sh"
    python3 "$C" locked -- python3 tools/perf175/run.py "$@"
}

for pair in 1 2 3; do
    order="before after"
    if [ "$pair" = 2 ]; then order="after before"; fi
    for arm in $order; do
        project="$PWD"
        if [ "$arm" = before ]; then project="$BASE"; fi
        native trace --native --fresh-metal-bundle --arm "$arm" \
            --project "$project" --output "$OUT/pair-$pair-$arm"
    done
done
python3 tools/perf175/compare.py --series "$OUT" > "$OUT/paired-tails.jsonl"

for motion in normal reduced; do
    flag=
    if [ "$motion" = reduced ]; then flag=--reduced-motion; fi
    for arm in before after; do
        project="$PWD"
        if [ "$arm" = before ]; then project="$BASE"; fi
        for sample in 1 2; do
            native capture --project "$project" ${flag:+$flag} \
                --output "$OUT/identity-$motion/$arm-$sample"
        done
        python3 tools/perf175/compare.py --pixels \
            "$OUT/identity-$motion/$arm-1" "$OUT/identity-$motion/$arm-2"
    done
    python3 tools/perf175/compare.py --pixels \
        "$OUT/identity-$motion/before-1" "$OUT/identity-$motion/after-1"
done
