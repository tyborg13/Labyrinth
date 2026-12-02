#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
    echo "usage: capture.sh <release-worktree> <out>" >&2
    exit 2
fi

release=$(cd "$1" && pwd)
mkdir -p "$2"
out=$(cd "$2" && pwd)
branch=$(cd "$(dirname "$0")/../.." && pwd)
director=/Users/borgerding/workspace/Labyrinth.worktrees/peer-benchmark/spec/peer_benchmark/director_tools
storm_crop=480:384:400:162
storm_args=(
    --seed 83 --biome zekarion
    --enemy-types storm_cantor,arc_thrall,lightning_wisp,gust_shrike,storm_capacitor
    --enemy-positions 3:2,2:3,5:3,4:4,6:2 --player-position 3:6
)

cd "$branch"
python3 "$director/real_fight_clip.py" "$release" "$out/storm_release.mp4" 3 -- "${storm_args[@]}"
python3 "$director/real_fight_clip.py" "$branch" "$out/storm_fel71.mp4" 3 -- "${storm_args[@]}"
python3 tools/fel71/native_fire.py "$out/fire"

crop_strip() {
    local movie=$1 crop=$2 prefix=$3
    mkdir -p "$prefix"
    ffmpeg -y -v error -sseof -3.5 -i "$movie" -t 3.5 -vf "fps=10,crop=$crop" "$prefix/frame_%02d.png"
    ffmpeg -y -v error -framerate 10 -i "$prefix/frame_%02d.png"         -vf "scale=240:-2,tile=7x5:nb_frames=35:padding=2:margin=2" -frames:v 1 "${prefix}_strip.png"
}

crop_strip "$out/storm_release.mp4" "$storm_crop" "$out/storm_release"
crop_strip "$out/storm_fel71.mp4" "$storm_crop" "$out/storm_fel71"
crop_strip "$out/fire/fire.mp4" "$(cat "$out/fire/fire_crop.txt")" "$out/fire"
