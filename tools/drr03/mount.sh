#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
root=$PWD
mkdir -p "${1:?Pass a fresh output directory}"
out=$(CDPATH= cd -- "$1" && pwd)
format=${2:?Pass demo, raw or compressed}
shift 2
export PYTHONDONTWRITEBYTECODE=1
case "$format" in
    demo)
        export LABYRINTH_CEL_LOOK=all
        python3 tools/cel_look.py build --if-stale
        if [ -n "${DRR03_MOUNT_BASELINE:-}" ]; then
            python3 tools/drr03/mount/stage.py "$out/project" --demo --baseline "$DRR03_MOUNT_BASELINE"
        else
            python3 tools/drr03/mount/stage.py "$out/project" --demo
        fi
        python3 tools/export_game.py --task-id drr-03 --project "$out/project" --preset 'Steam Demo macOS' \
            --output "$out/IskaldraMount.app"
        app="$out/IskaldraMount.app/Contents/MacOS"
        binary=$(find "$app" -maxdepth 1 -type f -perm -100 -print | head -n 1)
        [ -n "$binary" ]
        python3 tools/godot_task_runner.py --task-id drr-03 --stream --timeout 30 --project "$app" -- \
            "$binary" --windowed --audio-driver Dummy -- "$@"
        ;;
    raw|compressed)
        project="$out/project"
        mkdir "$project" "$out/runtime"
        if [ "$format" = compressed ]; then
            python3 tools/drr03/mount/stage.py "$project" --compressed
        else
            python3 tools/drr03/mount/stage.py "$project"
        fi
        python3 tools/godot_task_runner.py --task-id drr-03 --stream --project "$project" --allow-editor-scan -- \
            godot --headless --path "$project" --editor --import > "$out/import.log" 2>&1
        python3 tools/godot_task_runner.py --task-id drr-03 --stream --project "$project" -- \
            godot --headless --path "$project" --export-pack 'Steam Demo Linux' "$out/runtime/godot.pck" > "$out/export.log" 2>&1
        # Reuse the round-zero 4.6.1 release template when it is available.
        template="${DRR03_RELEASE_BINARY:-$root/output/drr03/pack-final/after/runtime/godot}"
        if [ -x "$template" ]; then
            cp "$template" "$out/runtime/godot"
        else
            zip="${DRR03_RELEASE_ZIP:-$HOME/Library/Application Support/Godot/export_templates/4.6.1.stable/macos.zip}"
            unzip -p "$zip" macos_template.app/Contents/MacOS/godot_macos_release.universal > "$out/runtime/godot"
            chmod +x "$out/runtime/godot"
        fi
        python3 tools/godot_task_runner.py --task-id drr-03 --stream --timeout 30 --project "$out/runtime" -- \
            "$out/runtime/godot" --headless -- "$@"
        ;;
    *) exit 2 ;;
esac
