#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
root=$PWD
source=$(CDPATH= cd -- "${1:?Pass the source worktree}" && pwd)
mkdir -p "${2:?Pass a fresh pack output directory}"
out=$(CDPATH= cd -- "$2" && pwd)
template="${DRR03_RELEASE_ZIP:-$HOME/Library/Application Support/Godot/export_templates/4.6.1.stable/macos.zip}"
mode=${3:-after}
case "$mode" in before|after) ;; *) echo "Expected before or after" >&2; exit 2 ;; esac
project="$out/project"
runtime="$out/runtime"
mkdir "$project" "$runtime"
mkdir -p "$project/data" "$project/scripts/dragon_body_fx" "$project/shaders"
cp "$root/tools/drr03/pack/"* "$project/"
cp "$source/export_presets.cfg" "$project/"
cp "$source/data/dragon_body_fx.json" "$project/data/"
cp "$source/scripts/dragon_body_fx/"* "$project/scripts/dragon_body_fx/"
cp "$source/shaders/dragon_body_glow.gdshader"* "$project/shaders/"
cp "$source/assets/units/iskaldra_cutout/front/head.png" "$project/paint.png"

# Import the isolated project so the pack contains the compressed resource.
# The runtime checks run from a separate directory without the source PNG.
python3 tools/godot_task_runner.py --task-id drr-03 --stream --project "$project" --allow-editor-scan -- \
    godot --headless --path "$project" --editor --import > "$out/import.log" 2>&1
python3 tools/godot_task_runner.py --task-id drr-03 --stream --project "$project" -- \
    godot --headless --path "$project" --export-pack 'Steam Demo Linux' "$runtime/godot.pck" > "$out/export.log" 2>&1
unzip -p "$template" macos_template.app/Contents/MacOS/godot_macos_release.universal > "$runtime/godot"
chmod +x "$runtime/godot"

run_pack() {
    # This release template discovers the PCK next to its binary.
    receipt=$1
    shift
    python3 "$root/tools/godot_task_runner.py" --task-id drr-03 --stream --timeout 12 --project "$runtime" -- \
        "$runtime/godot" --headless -- "$out/$receipt" "$@"
}
run_pack ready.events wait > "$out/ready.log" 2>&1
status=0
run_pack pending.events > "$out/pending.log" 2>&1 || status=$?
if [ "$mode" = before ]; then
    [ "$status" = 124 ] || { cat "$out/pending.log"; exit 1; }
    grep -q 'error: command timed out after 12 seconds' "$out/pending.log"
    grep -q '^DRR03 pack before_free .*completed=false' "$out/pending.events"
    if grep -q '^DRR03 pack after_free' "$out/pending.events"; then exit 1; fi
    grep '^DRR03 pack' "$out/ready.log"
    echo 'DRR03 pack pending=timeout exit=124'
else
    [ "$status" = 0 ] || { cat "$out/pending.log"; exit 1; }
    run_pack stress.events stress > "$out/stress.log" 2>&1
    grep -h '^DRR03 pack frees=' "$out/pending.log" "$out/stress.log"
fi
