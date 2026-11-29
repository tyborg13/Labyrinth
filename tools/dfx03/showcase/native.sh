#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)"
showcase=tools/dfx03/showcase
mode=native
case "${1:-}" in
    --dry-run) mode=dry-run; shift ;;
esac
if [ "$#" -ne 0 ]; then
    printf 'Usage: %s [--dry-run]\n' "$0" >&2
    exit 2
fi
export PYTHONDONTWRITEBYTECODE=1
captures="$PWD/$showcase/captures"
mkdir -p "$captures"
touch "$captures/.gdignore"
take=$(mktemp -d "$captures/$mode.XXXXXX")
python3 "$showcase/build.py" "$take"

if [ "$mode" = dry-run ]; then
    python3 tools/godot_task_runner.py --task-id dfx-03 --stream -- godot --headless --fixed-fps 30 --path . \
        --script "$showcase/showcase.gd" -- "$take" --dry-run
    exit
fi

export DFX03_SHOWCASE_MOVIE="$take/six-writer.avi"
python3 tools/visual_probe_runner.py "$showcase/showcase.gd" --task-id dfx-03 \
    --no-headless --display-driver macos --audio-driver Dummy --godot "$showcase/movie_writer.sh" \
    --timeout 300 --expect-size 1920x1080 --proof-contract "$showcase/proof_contract.json" \
    --result-manifest "$take/manifest.json" -- "$take"

# Keep only the 12 s idle sample. The writer also saw the reduced-motion still.
python3 - "$take/take.json" <<'PY'
import json
import sys
with open(sys.argv[1]) as file:
    take = json.load(file)
if take["writer_start_frame"] != 0 or take["frames"] != 360:
    raise SystemExit("Showcase was not recorded from t=0 for 360 frames.")
PY
ffmpeg -nostdin -v error -i "$DFX03_SHOWCASE_MOVIE" -map 0:v:0 -an -frames:v 360 -c:v copy "$take/six.avi"
ffmpeg -nostdin -v error -i "$take/six.avi" -an -c:v libx264 -threads 2 -pix_fmt yuv420p -crf 18 "$take/six.mp4"
for movie in "$take/six.avi" "$take/six.mp4"; do
    spec=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height,r_frame_rate,nb_frames -of csv=p=0 "$movie")
    if [ "$spec" != '1920,1080,30/1,360' ]; then
        printf 'Unexpected video stream %s (%s)\n' "$movie" "$spec" >&2
        exit 1
    fi
done
rm "$DFX03_SHOWCASE_MOVIE"
printf '%s\n' "$take/six.avi" "$take/six.mp4" "$take/six_reduced.png" "$take/key_sheet.png" \
    "$take/key_report.json" "$take/painting_comparison.json" "$take/take.json" "$take/manifest.json"
printf '%s\n' "$take"/six_2x/*.png
