#!/usr/bin/env bash
# Run from a logged-in macOS session. Release is staged inside this worktree.
set -euo pipefail
cd "$(dirname "$0")/../.."

project="$PWD"
tool_dir="$project/tools/fel22"
release_source="$project"
if [[ "${1:-}" == --release-worktree && $# -ge 2 ]]; then
    release_source="$(cd "$2" && pwd)"
    release_sha="$(git -C "$release_source" rev-parse --verify 'HEAD^{commit}')"
    shift 2
else
    release_sha="$(git rev-parse '3124de009^{commit}')"
fi
pair_ref=codex/fel-15
movie_fps=60
capture_timeout=240
export LABYRINTH_CEL_LOOK=all PYTHONDONTWRITEBYTECODE=1

if [[ "${1:-}" == --dry-run && $# == 1 ]]; then
    git cat-file -e "$pair_ref:tools/fel15/movie.sh"
    git cat-file -e "$pair_ref:tools/fel15/pair.py"
    git cat-file -e "$release_sha:scenes/run_scene.tscn"
    printf 'FEL22 MOVIE DRY RUN PASS release=%s actions=4,8a,1 takes=eager,patient fps=%d\n' "$release_sha" "$movie_fps"
    exit 0
fi
if (( $# != 0 )); then
    printf 'Usage: %s [--release-worktree PATH] [--dry-run]\n' "$0" >&2
    exit 2
fi
for executable in godot ffmpeg ffprobe; do command -v "$executable" >/dev/null; done
mkdir -p "$tool_dir/.work"
touch "$tool_dir/.work/.gdignore"
run_dir="$(mktemp -d "$tool_dir/.work/native.XXXXXX")"
release_project="$run_dir/release-project"
mkdir -p "$release_project"
printf 'FEL22 NATIVE OUTPUT %s\n' "$run_dir"
printf '%s\n' "$release_sha" > "$run_dir/release-ref.txt"
git show "$pair_ref:tools/fel15/movie.sh" > "$run_dir/godot-movie-take"
git show "$pair_ref:tools/fel15/pair.py" > "$run_dir/pair.py"
# The runner's import check calls the same executable headless; MovieWriter crashes there.
cat > "$run_dir/godot-movie" <<WRAP
#!/bin/sh
for arg in "\$@"; do [ "\$arg" = --import ] && exec godot "\$@"; done
exec "$run_dir/godot-movie-take" "\$@"
WRAP
chmod +x "$run_dir/godot-movie" "$run_dir/godot-movie-take"
git archive "$release_sha" | tar -xf - -C "$release_project"
if [[ -d "$release_source/.godot" ]]; then
    cp -cR "$release_source/.godot" "$release_project/.godot"
    find "$release_project/.godot/imported" -type f -exec touch {} +
fi
if [[ -d "$release_source/cel_look_variants" ]]; then
    cp -cR "$release_source/cel_look_variants" "$release_project/cel_look_variants"
fi
cp -R tools/fel09 tools/fel19 "$release_project/tools/"
mkdir -p "$release_project/tools/fel22"
cp "$tool_dir"/{census,scene_probe,frame_pacer,fixed_pacing,timeline}.gd "$release_project/tools/fel22/"
# Release implements the legacy gate directly. Remove the control override,
# which is typed using the new hero playback class in the branch.
python3 - "$release_project/tools/fel22/scene_probe.gd" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
source = path.read_text()
start = source.index("func _begin_hero_playback(")
end = source.index("\nfunc ", start + 1)
path.write_text(source[:start] + source[end + 1:])
PY

run_take() {
    local side="$1" mode="$2" action="$3" source="$project"
    local directory="$run_dir/$mode/$action/$side"
    if [[ "$side" == release ]]; then source="$release_project"; fi
    mkdir -p "$directory"
    FEL22_MODE="$mode" FEL22_ACTION="$action" FEL22_OUTPUT="$directory" \
        FEL15_MOVIE_PATH="$directory/turn.avi" FEL15_MOVIE_FPS="$movie_fps" \
        python3 tools/visual_probe_runner.py --project "$source" --task-id fel-22 \
        --godot "$run_dir/godot-movie" --no-headless --display-driver macos --audio-driver Dummy \
        --timeout "$capture_timeout" --expect-size 1920x1080 --proof-contract "$tool_dir/proof_contract.json" \
        --result-manifest "$directory/visual-proof.json" tools/fel22/census.gd \
        2>&1 | tee "$directory/runner.log"
}

for mode in eager patient; do
    for action in 4 8a 1; do
        run_take release "$mode" "$action"
        run_take branch "$mode" "$action"
        python3 "$run_dir/pair.py" "$run_dir/$mode/$action/release" "$run_dir/$mode/$action/branch" \
            "$run_dir/${action}-${mode}-release-branch.mp4" "$movie_fps"
    done
done
