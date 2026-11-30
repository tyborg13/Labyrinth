#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
root="$PWD"
base="$(cd "${1:?Pass the baseline fel-35 worktree}" && pwd)"
mkdir -p "${2:?Pass a fresh output directory}"
out="$(cd "$2" && pwd)"
roster="${FEL36_ROSTER:-$root/tools/fel36/roster.json}"
test -s "$roster"
export LABYRINTH_CEL_LOOK=all
scratch="$out/scratch"
python3 tools/fel36/merge.py "$base" "$scratch" --gallery
for project in "$scratch/base-project" "$scratch/branch-project" "$scratch/gallery-project" "$root"; do
    python3 tools/cel_look.py build --project "$project" --if-stale
done
(
    cd "$scratch/branch-project"
    python3 tools/inspection_fixture.py --task-id fel-36 --run-id "fel36-native-$$" \
        --manifest "$out/vaeloryx-fixture.json" --scenario dragon --dragon-id vaeloryx --dragon-depth 4 \
        --dragon-case encounter
) | tee "$out/fixture.log"
fixture="$(python3 tools/fel36/native_media.py fixture "$out/fixture.log")"
capture() {
    local side="$1" mode="$2" project="$3" source="$4" folder="$out/$1/$2"
    mkdir -p "$folder"
    FEL35_MOTION_OUT="$folder" python3 tools/visual_probe_runner.py "$project/tools/fel36/native_probe.gd" \
        --project "$project" --task-id fel-36 --no-headless --display-driver macos --audio-driver Dummy \
        --godot "$root/tools/fel35/movie_godot.sh" --timeout 240 --attempts 1 --expect-size 1920x1080 \
        --proof-contract "$root/tools/fel36/native_contract.json" --result-manifest "$folder/manifest.json" \
        -- "$mode" "$source" "$folder/takes.json" > "$folder/runner.log" 2>&1 || { cat "$folder/runner.log"; return 1; }
}
for side in base branch; do
    capture "$side" rest "$scratch/$side-project" "$fixture"
    capture "$side" idle "$scratch/$side-project" "$fixture"
    gallery="$root"
    if [[ "$side" == base ]]; then gallery="$scratch/gallery-project"; fi
    capture "$side" gallery "$gallery" "$roster"
done
python3 tools/fel36/native_media.py finish "$out" "$roster"
