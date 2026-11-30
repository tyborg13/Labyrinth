#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
base="$(cd "${1:?Pass a fel-35 baseline worktree}" && pwd)"
mkdir -p "${2:?Pass a new scratch output directory}"
out="$(cd "$2" && pwd)"
runner=(python3 tools/godot_task_runner.py --task-id fel-36 --stream)
export LABYRINTH_CEL_LOOK=off
dump() {
    local project="$1" output="$2" mode="$3"
    shift 3
    "${runner[@]}" --timeout 1800 --project "$project" -- godot --headless --fixed-fps 60 --path "$project" \
        --script "$PWD/tools/fel36/pose_dump.gd" -- "$output" "$mode" "$@" > "$output.log" 2>&1
}
python3 tools/fel36/merge.py "$base" "$out/drr" --gallery
dump "$out/drr/gallery-project" "$out/control-rest" rest
dump "$PWD" "$out/base-rest" rest
dump "$out/drr/branch-project" "$out/drr-rest" rest vaeloryx
python3 tools/fel36/audit.py rest "$out/base-rest" "$out/roster.json" --bounded --baseline "$out/control-rest" | tee "$out/rest-proof.log"
python3 tools/fel36/audit.py rest "$out/drr-rest" "$out/drr-roster.json" --bounded | tee "$out/drr-rest-proof.log"
units="$(python3 - "$out/roster.json" <<'PY'
import json
from pathlib import Path
import sys
print(" ".join(sorted({row["unit"] for row in json.loads(Path(sys.argv[1]).read_text())})))
PY
)"
# Each slice samples both views of each unit. A separate invocation avoids
# retaining the raster's source images across the entire board catalog.
if [[ -z "$units" ]]; then
    printf 'FEL36 no holed units in the rest roster\n' >&2
    exit 1
fi
read -r -a roster <<< "$units"
slice_size=6
for ((first=0; first<${#roster[@]}; first+=slice_size)); do
    dump "$PWD" "$out/clips-$first" clips "${roster[@]:first:slice_size}"
    python3 -u tools/fel36/audit.py clips "$out/clips-$first" --bounded | tee "$out/clips-$first-proof.log"
done
dump "$out/drr/branch-project" "$out/drr-clips" clips vaeloryx
python3 -u tools/fel36/audit.py clips "$out/drr-clips" --bounded | tee "$out/drr-clips-proof.log"
