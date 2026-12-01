#!/bin/sh
# Matched depth-4 RunScene witnesses on the exact release and task projects.
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
branch=$PWD
release=$(CDPATH= cd -- "${1:?Supply the release worktree at b92fa3f94}" && pwd)
out=${2:?Supply a fresh output directory}
mode=${3:---headless}
test "$(git -C "$release" rev-parse HEAD)" = b92fa3f94b03effef1f2348aa793c121a7095971
git -c core.fsmonitor=false -C "$release" diff --quiet HEAD --
mkdir -p "$(dirname -- "$out")"
mkdir "$out"
out=$(CDPATH= cd -- "$out" && pwd)
export PYTHONDONTWRITEBYTECODE=1
python3 tools/inspection_fixture.py --task-id drr-17 --run-id "drr17-fight-$$" \
    --manifest "$out/fixture.json" --scenario dragon --dragon-id vaeloryx \
    --dragon-case encounter --dragon-depth 4 > "$out/fixture.log" 2>&1
fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$out/fixture.log")
case "$mode" in
    --headless) export LABYRINTH_CEL_LOOK=off ;;
    --native)
        export LABYRINTH_CEL_LOOK=all
        python3 tools/cel_look.py build --project "$release" --if-stale
        python3 tools/cel_look.py build --project "$branch" --if-stale
        ;;
    *) printf '%s\n' "Use --headless or --native" >&2; exit 2 ;;
esac
for side in release task; do
    project=$branch
    set -- --fixture "$fixture" --take-result "$out/$side.json"
    if [ "$side" = release ]; then project=$release; set -- "$@" --baseline; fi
    if [ "$mode" = --native ]; then
        python3 tools/visual_probe_runner.py "$branch/tools/drr17/live.gd" --project "$project" \
            --task-id drr-17 --no-headless --display-driver macos --audio-driver Dummy \
            --expect-size 1920x1080 --proof-contract "$branch/tools/drr17/fight_contract.json" \
            --result-manifest "$out/$side-manifest.json" --timeout 120 -- "$@" \
            > "$out/$side.log" 2>&1 || { cat "$out/$side.log"; exit 1; }
    else
        python3 tools/godot_task_runner.py --project "$project" --task-id drr-17 --stream -- godot \
            --headless --fixed-fps 60 --path . --script "$branch/tools/drr17/live.gd" -- --dry-run "$@" \
            > "$out/$side.log" 2>&1 || { cat "$out/$side.log"; exit 1; }
    fi
    sed -n '/^DRR17 /p' "$out/$side.log"
done
set --
if [ "$mode" = --native ]; then set -- --native; fi
python3 tools/drr17/parity.py "$out/release.json" "$out/task.json" "$@"
