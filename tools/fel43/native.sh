#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
if [[ $# != 3 && ( $# != 4 || "$4" != --dry-run ) ]]; then
    printf 'Usage: %s QA151_WORKTREE FEL38_WORKTREE FRESH_OUTPUT_DIR [--dry-run]\n' "$0" >&2
    exit 2
fi
root="$PWD"
base="$(cd "$1" && pwd)"
reference="$(cd "$2" && pwd)"
out="$3"
git -C "$base" diff --quiet beeec56ef HEAD -- scripts shaders scenes data assets project.godot
test "$(git -C "$reference" rev-parse --short=9 HEAD)" = 909115cb6
mkdir "$out"
out="$(cd "$out" && pwd)"
export LABYRINTH_CEL_LOOK=all LABYRINTH_PROBE_WINDOW=1
unset LABYRINTH_FEL43_TRACE
python3 tools/inspection_fixture.py --task-id fel-43 --run-id "fel43-depth4-$$" \
    --manifest "$out/vaeloryx-fixture.json" --scenario dragon --dragon-id vaeloryx --dragon-depth 4 \
    --dragon-case encounter > "$out/fixture.log" 2>&1
fixture="$(python3 tools/fel36/native_media.py fixture "$out/fixture.log")"

if [[ $# == 4 ]]; then
    folder="$out/base1"
    mkdir "$folder"
    python3 tools/godot_task_runner.py --task-id fel-43 --stream -- godot --headless --fixed-fps 60 \
        --path "$base" --script "$root/tools/fel43/motion.gd" \
        -- "$fixture" "$folder/times.json" "$root/tools/fel37/encounter.gd" --contract-dry-run > "$folder/runner.log" 2>&1
    python3 tools/fel43/timing.py "$out" --check-dry
    exit
fi

for project in "$base" "$reference" "$root"; do
    python3 tools/cel_look.py build --project "$project" --if-stale
done
for round in 1 2; do
    for side in base reference branch; do
        case "$side" in
            base) project="$base" ;;
            reference) project="$reference" ;;
            branch) project="$root" ;;
        esac
        folder="$out/$side$round"
        mkdir "$folder"
        FEL35_MOTION_OUT="$folder" python3 tools/visual_probe_runner.py "$root/tools/fel43/motion.gd" \
            --project "$project" --task-id fel-43 --no-headless --display-driver macos --audio-driver Dummy \
            --rendering-method mobile --rendering-driver metal --attempts 1 --timeout 240 \
            --godot "$root/tools/fel35/movie_godot.sh" --expect-size 1920x1080 \
            --proof-contract "$root/tools/fel43/motion_contract.json" --result-manifest "$folder/manifest.json" \
            -- "$fixture" "$folder/times.json" "$root/tools/fel37/encounter.gd" > "$folder/runner.log" 2>&1
        printf 'FEL43 NATIVE side=%s round=%s timings=%s\n' "$side" "$round" "$folder/times.json"
    done
done
python3 tools/fel43/timing.py "$out" | tee "$out/timing.md"
