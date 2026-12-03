#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
project="$PWD"
scratch_parent=/private/tmp/labyrinth_codex/org-01
mkdir -p "$scratch_parent"
scratch=$(mktemp -d "$scratch_parent/chronicle-compare.XXXXXX")
trap 'rm -rf -- "$scratch"' EXIT

# Materialize only the release code and data used to launch the menu. Clone
# that subset on APFS and share the already-imported, unchanged visual assets.
sources="$scratch/sources"
release="$scratch/b7b807b74"
mkdir -p "$sources" "$release/.godot" "$release/tools/org01"
git archive b7b807b74 project.godot addons data fonts scenes scripts shaders themes | tar -x -C "$sources"
cp -cR "$sources/." "$release/"
cp -c .godot/global_script_class_cache.cfg "$release/.godot/"
ln -s "$project/.godot/imported" "$release/.godot/imported"
ln -s "$project/assets" "$release/assets"
ln -s "$project/cel_look_variants" "$release/cel_look_variants"
cp -c tools/org01/chronicle_compare.gd "$release/tools/org01/"

compare=tools/org01/chronicle_compare.gd
if [[ ${1:-} == --validate-only ]]; then
  python3 tools/godot_task_runner.py --project "$release" --task-id org-01 --stream -- godot --headless --path . --script "$compare" -- --validate-only --release
  python3 tools/godot_task_runner.py --task-id org-01 --stream -- godot --headless --path . --script "$compare" -- --validate-only
else
  export LABYRINTH_CEL_LOOK=all
  capture=(--no-headless --attempts 1 --display-driver macos --audio-driver Dummy --min-images 2 --expect-size 1920x1080)
  python3 tools/visual_probe_runner.py "$compare" --project "$release" --task-id org-01 "${capture[@]}" -- --release
  python3 tools/visual_probe_runner.py "$compare" --task-id org-01 "${capture[@]}"
fi
