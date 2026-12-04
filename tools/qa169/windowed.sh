#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."

if [ "$#" -ne 2 ]; then
    printf '%s\n' 'Usage: tools/qa169/windowed.sh RELEASE_WORKTREE NEW_OUTPUT_DIRECTORY' >&2
    exit 2
fi
release=$(cd "$1" && pwd -P)
if [ "$(git -C "$release" rev-parse --short=9 HEAD)" != 797cce21e ] ||
   ! git -C "$release" diff --quiet HEAD -- scripts/forced_displacement_playback.gd; then
    printf '%s\n' 'The release worktree must have the 797cce21e forced-displacement baseline.' >&2
    exit 2
fi
mkdir -p "$(dirname "$2")"
mkdir "$2"
output=$(cd "$2" && pwd -P)
export LABYRINTH_CEL_LOOK=all

# As in fel-72, keep MovieWriter flags on the renderer executable only.
movie_godot="$output/movie_godot.sh"
cat > "$movie_godot" <<'MOVIE'
#!/bin/sh
exec godot --disable-vsync --fixed-fps 60 --write-movie "$QA169_CAPTURE_DIR/hooked_sweep.avi" --resolution 1920x1080 "$@"
MOVIE
chmod +x "$movie_godot"

capture() {
    label=$1
    project=$2
    shift 2
    QA169_CAPTURE_DIR="$output/$label"
    export QA169_CAPTURE_DIR
    mkdir "$QA169_CAPTURE_DIR"
    python3 tools/visual_probe_runner.py "$PWD/tools/qa169/check.gd" \
        --project "$project" --task-id "qa-169-$label" --godot "$movie_godot" \
        --no-headless --display-driver macos --audio-driver Dummy \
        --expect-size 1920x1080 --proof-contract tools/qa169/proof_contract.json \
        --result-manifest "$QA169_CAPTURE_DIR/runner.json" -- "$@"
    test -s "$QA169_CAPTURE_DIR/hooked_sweep.avi"
}

capture before "$release" --baseline
capture after "$PWD"
