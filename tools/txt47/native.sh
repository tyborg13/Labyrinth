#!/bin/sh
set -eu

# Run the same surface walk for semantic proof and native PNGs.
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
root=$PWD
proof_root="$root/.godot/txt47-proof"
native_timeout_seconds=90
export LABYRINTH_CEL_LOOK=all GIT_OPTIONAL_LOCKS=0 PYTHONDONTWRITEBYTECODE=1

mkdir -p "$proof_root"
case "${1:-}" in
    --dry-run)
        output=$(mktemp -d "$proof_root/headless.XXXXXX")
        printf 'TXT47 headless semantic output %s\n' "$output"
        exec python3 tools/godot_task_runner.py --task-id txt-47 --stream -- \
            godot --headless --path . --script tools/txt47/probe.gd -- --out "$output"
        ;;
    '') ;;
    *) printf 'Usage: %s [--dry-run]\n' "$0" >&2; exit 2 ;;
esac

output=$(mktemp -d "$proof_root/native.XXXXXX")
stage=$(mktemp -d "$root/.godot/txt47-stage.XXXXXX")
trap 'rm -rf "$stage"' EXIT

# Keep import bootstrap and native window overrides in the staged project.
for entry in project.godot addons assets data experiments fonts scenes scripts shaders spec tests themes tools cel_look_variants; do
    cp -cRp "$root/$entry" "$stage/$entry"
done
mkdir -p "$stage/.godot"
for entry in imported global_script_class_cache.cfg uid_cache.bin extension_list.cfg; do
    cp -cRp "$root/.godot/$entry" "$stage/.godot/$entry"
done

printf 'TXT47 native output %s\n' "$output"
python3 tools/visual_probe_runner.py "$stage/tools/txt47/probe.gd" --project "$stage" --task-id txt-47 \
    --no-headless --display-driver macos --audio-driver Dummy --timeout "$native_timeout_seconds" \
    --expect-size 1920x1080 --proof-contract "$root/tools/txt47/proof.json" \
    --result-manifest "$output/renderer-manifest.json" -- --out "$output"
