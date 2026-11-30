#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
branch=$PWD
out=${1:?"Pass a fresh output directory"}
shift
base=
release=
mode=native
while [ "$#" -gt 0 ]; do
    case "$1" in
        --base-checkout) base=$(CDPATH= cd -- "${2:?Pass a 477b2541f checkout}" && pwd); shift 2 ;;
        --release-checkout) release=$(CDPATH= cd -- "${2:?Pass the release checkout}" && pwd); shift 2 ;;
        --dry-run) mode=headless; shift ;;
        *) printf '%s\n' "Unknown flag $1" >&2; exit 2 ;;
    esac
done
test -n "$base" && test -n "$release"
test "$(git -C "$base" rev-parse HEAD)" = 477b2541f77d3e9cd0411630258f64bd45ca32ec
git -C "$base" diff --quiet HEAD --
git -C "$release" diff --quiet HEAD --
. tools/drr19/claim.sh
claim_output "$out"
out=$(CDPATH= cd -- "$out" && pwd)
export LABYRINTH_TASK_ID=drr-24 PYTHONDONTWRITEBYTECODE=1
export LABYRINTH_CEL_LOOK=off

fixture() {
    dragon=$1
    depth=$2
    python3 tools/inspection_fixture.py --task-id drr-24 --run-id "drr24-$dragon-$$" \
        --manifest "$out/$dragon-fixture.json" --scenario dragon --dragon-id "$dragon" \
        --dragon-case encounter --dragon-depth "$depth" > "$out/$dragon-fixture.log" 2>&1
    python3 tools/drr01/finalize_fight.py --fixture-log "$out/$dragon-fixture.log"
}

run_headless() {
    project=$1
    shift
    python3 tools/godot_task_runner.py --project "$project" --task-id drr-24 --stream -- godot \
        --headless --fixed-fps 60 --path "$project" "$@"
}

vyraketh_fixture=$(fixture vyraketh 4)
tharokh_fixture=$(fixture tharokh 8)
python3 tools/drr24/native_results.py contracts "$out"
if [ "$mode" = native ]; then
    python3 tools/visual_probe_runner.py tools/drr19/rebake.gd --task-id drr-24 \
        --no-headless --display-driver macos --audio-driver Dummy --expect-size 255x255 \
        --proof-contract tools/drr19/rebake_contract.json --result-manifest "$out/rests.json"
    python3 tools/drr24/native_results.py install-rest "$out"
    python3 tools/process_board_density.py --record-rests --only vyraketh
    python3 tools/drr24/native_results.py bind-rest "$out"
    run_headless "$branch" --script tools/drr24/shadow.gd
    python3 tools/process_board_density.py --check --only vyraketh
else
    run_headless "$branch" --script tools/drr19/rebake.gd -- --dry-run
    run_headless "$branch" --script tools/drr24/shadow.gd -- --check
fi
if [ "$mode" = native ]; then
    export LABYRINTH_CEL_LOOK=all
    for project in "$base" "$branch" "$release"; do
        python3 tools/cel_look.py build --project "$project" --if-stale
    done
fi

capture() {
    side=$1
    project=$2
    dragon=$3
    fixture_dir=$4
    mkdir "$out/$side"
    set -- --dragon "$dragon" --fixture "$fixture_dir" --take-result "$out/$side/take.json"
    if [ "$mode" = headless ]; then
        run_headless "$project" --script "$branch/tools/drr24/capture.gd" -- --dry-run "$@" \
            > "$out/$side/runner.log" 2>&1
    else
        python3 tools/visual_probe_runner.py "$branch/tools/drr24/capture.gd" --project "$project" \
            --task-id drr-24 --no-headless --display-driver macos --audio-driver Dummy \
            --godot "$branch/tools/drr24/fixed_godot.sh" --timeout 120 --expect-size 1920x1080 \
            --proof-contract "$out/contracts/$dragon.json" --result-manifest "$out/$side/manifest.json" \
            -- "$@" > "$out/$side/runner.log" 2>&1
    fi
    sed -n '/DRR24 /p' "$out/$side/runner.log"
}

capture base "$base" vyraketh "$vyraketh_fixture"
capture branch "$branch" vyraketh "$vyraketh_fixture"
capture release "$release" tharokh "$tharokh_fixture"
mkdir "$out/top"
run_headless "$branch" --script tools/drr24/top_capture.gd -- --dry-run --fixture "$vyraketh_fixture" \
    --take-result "$out/top/plan.json" --caption-trace "$out/top/trace.json" > "$out/top/plan.log" 2>&1
sed -n '/DRR24 /p' "$out/top/plan.log"
PYTHONWARNINGS=ignore python3 tools/drr24/caption_raster.py "$out/top/trace.json" \
    --pick "$out/caption-pick.json"
set -- --fixture "$vyraketh_fixture" --take-result "$out/top/take.json" --caption-pick "$out/caption-pick.json"
if [ "$mode" = headless ]; then
    run_headless "$branch" --script tools/drr24/top_capture.gd -- --dry-run "$@" \
        > "$out/top/runner.log" 2>&1
else
    python3 tools/visual_probe_runner.py tools/drr24/top_capture.gd --task-id drr-24 \
        --no-headless --display-driver macos --audio-driver Dummy \
        --godot "$branch/tools/drr24/fixed_godot.sh" --timeout 120 --expect-size 1920x1080 \
        --proof-contract "$out/contracts/top.json" --result-manifest "$out/top/manifest.json" \
        -- "$@" > "$out/top/runner.log" 2>&1
fi
sed -n '/DRR24 /p' "$out/top/runner.log"
python3 tools/drr24/native_results.py "$mode" "$out"
