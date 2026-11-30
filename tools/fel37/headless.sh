#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
root="$PWD"
base="$(cd "${1:?Pass the 9dedbe17e reference worktree}" && pwd)"
mkdir -p "${2:?Pass a fresh output directory}"
out="$(cd "$2" && pwd)"
mode="${3:---all}"
[[ "$mode" == --all || "$mode" == --clips ]]
test "$(git -C "$base" rev-parse --short=9 HEAD)" = 9dedbe17e
runner=(python3 tools/godot_task_runner.py --task-id "${FEL37_TASK_ID:-fel-38}" --stream)
export LABYRINTH_CEL_LOOK=off
dump() {
    local project="$1" folder="$2" pose="$3"
    shift 3
    "${runner[@]}" --timeout 1800 -- godot --headless --fixed-fps 60 --path "$project" \
        --script res://tools/fel36/pose_dump.gd -- "$folder" "$pose" "$@" > "$folder.log" 2>&1
}
classify() {
    local folder="$1" pose="$2"
    "${runner[@]}" --timeout 1800 -- godot --headless --path . --script tools/fel37/masks.gd -- "$folder" "$pose" \
        > "$folder-mask.log" 2>&1
}
link_clip_inputs() {
    python3 - "$1" "$2" <<'PYTHON'
from pathlib import Path
import sys

source, target = map(Path, sys.argv[1:])
for path in source.glob("*/*/*/*.png"):
    if path.name.endswith("-holes.png"):
        continue
    link = target / path.relative_to(source)
    link.parent.mkdir(parents=True, exist_ok=True)
    link.symlink_to(path.resolve())
PYTHON
}
if [[ "$mode" == --all ]]; then
    mkdir -p "$out/rest"
    dump "$base" "$out/rest/base" rest
    dump "$root" "$out/rest/branch" rest
    classify "$out/rest/branch" rest
    python3 tools/fel37/proof.py rest "$out/rest" tools/fel36/roster.json | tee "$out/rest/proof.log"
fi
# Both views and every recorded clip of every subject in the approved hole set.
roster="$(python3 - <<'PY'
import json
from pathlib import Path
print(" ".join(sorted({row["unit"] for row in json.loads(Path("tools/fel36/roster.json").read_text())} | {"vaeloryx"})))
PY
)"
read -r -a units <<< "$roster"
batch_size=6
batches=()
for ((first=0; first<${#units[@]}; first+=batch_size)); do
    folder="$out/clips-$first"
    mkdir -p "$folder"
    (
        base_pid=
        if [[ -n "${FEL37_CLIP_REFERENCE:-}" ]]; then
            original="$FEL37_CLIP_REFERENCE/clips-$first"
            [[ -d "$original/base" && -s "$original/base.log" ]]
            ln -s "$(cd "$original/base" && pwd)" "$folder/base"
        else
            dump "$base" "$folder/base" clips "${units[@]:first:batch_size}" &
            base_pid=$!
        fi
        branch_pid=
        if [[ -n "${FEL37_CLIP_RASTERS:-}" ]]; then
            # The review leaves the clip pose painter unchanged. Reclassify
            # its existing body rasters in a fresh folder without recapturing.
            link_clip_inputs "$FEL37_CLIP_RASTERS/clips-$first/branch" "$folder/branch"
        else
            dump "$root" "$folder/branch" clips "${units[@]:first:batch_size}" &
            branch_pid=$!
        fi
        status=0
        if [[ -n "$base_pid" ]]; then wait "$base_pid" || status=1; fi
        if [[ -n "$branch_pid" ]]; then wait "$branch_pid" || status=1; fi
        if (( status )); then exit "$status"; fi
        classify "$folder/branch" clips
        python3 -u tools/fel37/proof.py clips "$folder/branch" "$folder/base" | tee "$folder/proof.log"
    ) &
    batches+=("$!")
done
status=0
for batch in "${batches[@]}"; do wait "$batch" || status=1; done
exit "$status"
