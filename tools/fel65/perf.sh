#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
    printf '%s\n' 'Usage: sh tools/fel65/perf.sh <release-worktree> <branch-worktree>' >&2
    exit 2
fi

release="$(cd "$1" && pwd)"
branch="$(cd "$2" && pwd)"
release_revision=c2e7774fcd36eebb32389360b63ba0b10354c218
if [ "$(git -C "$release" rev-parse HEAD)" != "$release_revision" ] ||
   ! git -C "$release" diff --quiet HEAD --; then
    printf '%s\n' 'Use a release worktree with the shipped HEAD and clean tracked files.' >&2
    exit 2
fi

workspace="$(dirname "$branch")"
export FEL65_REALTIME_GODOT="${FEL65_REALTIME_GODOT:-$workspace/peer-benchmark/spec/peer_benchmark/director_tools/realtime_godot.sh}"
if [ ! -f "$FEL65_REALTIME_GODOT" ]; then
    printf 'Missing peer-benchmark real-time wrapper at %s\n' "$FEL65_REALTIME_GODOT" >&2
    exit 2
fi

output="$(mktemp -d "${TMPDIR:-/tmp}/fel65-perf.XXXXXX")"
shim="$output/runner-shim"
mkdir "$shim"
export FEL65_GODOT_PATH="$PATH"
# Let the task runner apply its usual Godot log/window handling. The director
# wrapper then finds the real binary on the original PATH.
cat > "$shim/godot" <<'WRAPPER'
#!/bin/sh
export PATH="$FEL65_GODOT_PATH"
exec bash "$FEL65_REALTIME_GODOT" "$@"
WRAPPER
chmod +x "$shim/godot"
export LABYRINTH_CEL_LOOK=all
for project in "$release" "$branch"; do
    (cd "$project" && python3 tools/cel_look.py status)
done

run_arm() {
    pair="$1"
    arm="$2"
    project="$branch"
    mode=
    if [ "$arm" = release ]; then
        project="$release"
        mode=--release
    fi
    take="$output/$pair-$arm"
    mkdir "$take"
    (
        cd "$project"
        PATH="$shim:$PATH" python3 tools/godot_task_runner.py --task-id fel-65 --stream -- \
            godot --windowed --resolution 1920x1080 --display-driver macos --audio-driver Dummy \
            --path . --script "$branch/tools/fel65/probe.gd" -- --perf --out "$take" ${mode:+"$mode"}
    ) > "$take/godot-output.log" 2>&1 || {
        cat "$take/godot-output.log" >&2
        exit 1
    }
}

printf 'FEL65 PERF raw samples %s\n' "$output"
run_arm 1 release
run_arm 1 branch
run_arm 2 branch
run_arm 2 release
run_arm 3 release
run_arm 3 branch
python3 "$branch/tools/fel65/report.py" perf "$output"
