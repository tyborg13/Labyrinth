#!/bin/sh
set -eu

cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
root=$PWD
proof_root="$root/.godot/pol94-proof"
native_timeout_seconds=90
mkdir -p "$proof_root"
output=$(mktemp -d "$proof_root/native.XXXXXX")
stage=$(mktemp -d "$root/.godot/pol94-stage.XXXXXX")
trap 'rm -rf "$stage"' EXIT

# Keep import bootstrapping and probe window overrides in a staged copy.
for entry in project.godot addons assets data experiments fonts scenes scripts shaders spec tests themes tools cel_look_variants; do
    cp -cRp "$root/$entry" "$stage/$entry"
done
mkdir -p "$stage/.godot"
for entry in imported global_script_class_cache.cfg uid_cache.bin extension_list.cfg; do
    cp -cRp "$root/.godot/$entry" "$stage/.godot/$entry"
done

printf 'POL-94 native output %s\n' "$output"
export LABYRINTH_CEL_LOOK=all GIT_OPTIONAL_LOCKS=0 PYTHONDONTWRITEBYTECODE=1
python3 tools/visual_probe_runner.py "$stage/tools/pol94/probe.gd" --project "$stage" --task-id pol-94 \
    --no-headless --display-driver macos --audio-driver Dummy --timeout "$native_timeout_seconds" \
    --expect-size 1920x1080 --proof-contract "$root/tools/pol94/proof.json" \
    --result-manifest "$output/renderer-manifest.json" -- --case all --out "$output"
