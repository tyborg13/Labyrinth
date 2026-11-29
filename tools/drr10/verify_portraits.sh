#!/bin/sh
set -eu

log=output/drr10/portraits.log
mkdir -p "$(dirname "$log")"
if ! python3 tools/godot_task_runner.py --task-id drr-10 --stream -- \
    godot --headless --path . --script tools/build_turn_order_assets.gd -- --verify-only > "$log" 2>&1; then
    cat "$log"
    exit 1
fi

summary=$(sed -n 's/^TURN ORDER PORTRAITS \(verify=.* fail=0\)$/DRR10 PORTRAITS \1/p' "$log")
zekarion=$(sed -n 's/^TURN ORDER PORTRAIT zekarion \(focus=(78,157) window=66 PASS\)$/DRR10 ZEKARION_PORTRAIT \1/p' "$log")
test -n "$summary"
test -n "$zekarion"
printf '%s\n' "$summary" "$zekarion"
