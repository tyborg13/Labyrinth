#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
export LABYRINTH_CEL_LOOK=all PYTHONDONTWRITEBYTECODE=1
out=${DFX03_OUTPUT_ROOT:-/private/tmp/labyrinth_codex/dfx-03}
mode=native
if [ "${1:-}" = --dry-run ]; then
    shift
    mode=headless
fi
if [ "$#" -eq 0 ]; then
    set -- vyraketh zekarion iskaldra tharokh noctyrax vaeloryx
fi
# The cel look reads generated variants; a stale set shows the previous paintings.
[ "$mode" = native ] && python3 tools/cel_look.py build --if-stale
for dragon in "$@"; do
    case "$dragon" in
        vyraketh|zekarion|iskaldra|tharokh|noctyrax|vaeloryx) ;;
        *) printf 'Unknown dragon: %s\n' "$dragon" >&2; exit 2 ;;
    esac
    dir="$out/$mode/$dragon"
    mkdir -p "$dir"
    if [ "$mode" = headless ]; then
        python3 tools/godot_task_runner.py --task-id dfx-03 --stream -- godot --headless --fixed-fps 60 --path . \
            --script tools/dfx03/native_capture.gd -- --dry-run --dragon "$dragon" --out "$dir"
        continue
    fi
    export FX15_CLOCK_FILE="$dir/clock.avi"
    python3 tools/visual_probe_runner.py tools/dfx03/native_capture.gd --task-id dfx-03 \
        --no-headless --display-driver macos --audio-driver Dummy --godot tools/fx15/movie_clock.sh \
        --timeout 300 --expect-size 1920x1080 --proof-contract tools/dfx03/proof_contract.json \
        --overwrite-result-manifest --result-manifest "$dir/manifest.json" -- --dragon "$dragon" --out "$dir"
    ffmpeg -nostdin -v error -y -f rawvideo -pixel_format rgb24 -video_size 1920x1080 -framerate 30 \
        -i "$dir/frames.rgb" -c:v libx264 -pix_fmt yuv420p "$dir/idle-and-attack.mp4"
    rm -f "$FX15_CLOCK_FILE" "$dir/frames.rgb"
    printf '%s\n' "$dir/idle-and-attack.mp4" "$dir/idle.png" "$dir/attack.png" "$dir/strip.png" \
        "$dir/dragon-2x.png" "$dir/reduced-motion.png" "$dir/take.json" "$dir/manifest.json"
done
