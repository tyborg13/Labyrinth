#!/bin/sh
# Run from the perf-173 worktree on the Mac with a WindowServer.
set -u
cd "$(dirname "$0")/../.." || exit 1
DT="$PWD/spec/peer_benchmark/director_tools"
C="${C:-$HOME/.claude/skills/orchestrate-codex/scripts/codex_unit.py}"
BASE="${BASE:-$PWD/../release}"
OUT="${1:-/private/tmp/labyrinth_codex/perf-173/native-$(date -u +%Y%m%dT%H%M%SZ)}"
export PYTHONDONTWRITEBYTECODE=1
failed=0

native() {
    sh "$DT/wait_owner_idle.sh" || return "$?"
    python3 "$C" locked -- python3 tools/perf173/run.py "$@"
}

for series in true-cold dev; do
    flag=
    if [ "$series" = true-cold ]; then flag=--fresh-metal-bundle; fi
    for pair in 1 2 3; do
        first=before second=after
        if [ "$pair" = 2 ]; then first=after second=before; fi
        for arm in "$first" "$second"; do
            project="$PWD"
            if [ "$arm" = before ]; then project="$BASE"; fi
            native trace --native --arm "$arm" --project "$project" ${flag:+$flag} \
                --output "$OUT/$series/pair-$pair-$arm" || failed=1
        done
    done
done

for motion in normal reduced; do
    flag=
    if [ "$motion" = reduced ]; then flag=--reduced-motion; fi
    verified=1
    for arm in before after; do
        project="$PWD"
        if [ "$arm" = before ]; then project="$BASE"; fi
        for repeat in 1 2; do
            native capture --project "$project" ${flag:+$flag} \
                --output "$OUT/capture-$motion/$arm-$repeat" || verified=0
        done
        python3 tools/perf173/compare_pixels.py --self-check \
            "$OUT/capture-$motion/$arm-1" "$OUT/capture-$motion/$arm-2" || verified=0
    done
    if [ "$verified" = 1 ]; then
        python3 tools/perf173/compare_pixels.py \
            "$OUT/capture-$motion/before-1" "$OUT/capture-$motion/after-1" || failed=1
    else
        printf '%s capture self-check failed. Cross-arm comparison skipped.\n' "$motion"
        failed=1
    fi
done

for pair in 1 2 3 4 5; do
    first=before second=after
    if [ "$pair" = 2 ] || [ "$pair" = 4 ]; then first=after second=before; fi
    for arm in "$first" "$second"; do
        project="$PWD"
        if [ "$arm" = before ]; then project="$BASE"; fi
        native room-entry --native --fresh-metal-bundle --samples 1 --arm "$arm" \
            --project "$project" --output "$OUT/room-entry/pair-$pair-$arm" || failed=1
    done
done

python3 tools/perf173/native_receipt.py "$OUT" || failed=1
exit "$failed"
