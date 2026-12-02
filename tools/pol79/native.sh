#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
root=$PWD
output=${POL79_OUTPUT_ROOT:-/private/tmp/labyrinth_codex/pol-79}
case "$output" in
    /*) ;;
    *) printf 'POL79_OUTPUT_ROOT must be an absolute path.\n' >&2; exit 2 ;;
esac
case "$#:${1:-}" in
    0:) mode=native ;;
    1:--dry-run) mode=headless ;;
    *) printf 'Usage: %s [--dry-run]\n' "$0" >&2; exit 2 ;;
esac

export LABYRINTH_CEL_LOOK=all GIT_OPTIONAL_LOCKS=0 PYTHONDONTWRITEBYTECODE=1
mkdir -p "$output"
folder=$(mktemp -d "$output/$mode.XXXXXX")
printf 'POL-79 output: %s\n' "$folder"
# The visual runner may rebuild imports or install a window override. Keep
# both operations in a copy of the candidate using the POL-75 staging pattern.
stage=$(mktemp -d "$root/.godot/pol79-stage.XXXXXX")
trap 'rm -rf "$stage"' EXIT
for path in project.godot addons assets data experiments fonts scenes scripts shaders spec tests themes tools cel_look_variants; do
    cp -cRp "$root/$path" "$stage/$path"
done
mkdir -p "$stage/.godot"
for path in imported global_script_class_cache.cfg uid_cache.bin extension_list.cfg; do
    cp -cRp "$root/.godot/$path" "$stage/.godot/$path"
done

probe="$stage/tools/pol79/tour.gd"
native_timeout=300
tour_status=0
if [ "$mode" = headless ]; then
    python3 tools/godot_task_runner.py --task-id pol-79 --stream -- godot \
        --headless --path "$stage" --script "$probe" -- --dry-run --out "$folder" || tour_status=$?
else
    python3 tools/visual_probe_runner.py "$probe" --project "$stage" --task-id pol-79 \
        --no-headless --display-driver macos --audio-driver CoreAudio --timeout "$native_timeout" \
        --expect-size 1920x1080 --proof-contract "$root/tools/pol79/proof.json" \
        --result-manifest "$folder/renderer_manifest.json" -- --out "$folder" || tour_status=$?
fi
python3 tools/pol79/manifest.py "$folder" "$mode" "$tour_status"
