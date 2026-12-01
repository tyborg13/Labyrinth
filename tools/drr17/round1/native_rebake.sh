#!/bin/sh
# Record native rear pixels, then refresh only Vaeloryx's rear records.
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)"
out=${1:?Supply a fresh output directory}
mkdir -p "$(dirname -- "$out")"
mkdir "$out"
out=$(CDPATH= cd -- "$out" && pwd)
export LABYRINTH_CEL_LOOK=off PYTHONDONTWRITEBYTECODE=1
python3 tools/visual_probe_runner.py tools/drr16/rebake.gd --task-id drr-17 \
    --no-headless --display-driver macos --audio-driver Dummy --expect-size 255x255 \
    --proof-contract tools/drr16/rebake_contract.json --result-manifest "$out/rests.json"
python3 tools/drr16/stage.py install-rest --manifest "$out/rests.json"
python3 tools/drr16/stage.py record-rear-rest
git show 185ea5dc7:assets/generated/unit_shadow_cache.res > "$out/round0-shadow.res"
python3 tools/godot_task_runner.py --task-id drr-17 --stream -- godot --headless --path . \
    --script tools/drr16/shadow.gd -- --baseline "$out/round0-shadow.res"
python3 tools/drr16/stage.py repin
python3 tools/drr16/stage.py review
python3 tools/process_board_density.py --check --only vaeloryx
