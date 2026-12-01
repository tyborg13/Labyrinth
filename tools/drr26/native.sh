#!/bin/sh
# Matched 1920x1080 RunScene captures of the far fore leg change, with release references.
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
branch=$PWD
out=${1:?Usage: native.sh OUT --base-checkout PATH --release-checkout PATH [--dry-run]}
shift
base=
release=
dry=
while [ "$#" -gt 0 ]; do
    case "$1" in
        --base-checkout) base=$(CDPATH= cd -- "${2:?Supply a base checkout}" && pwd); shift ;;
        --release-checkout) release=$(CDPATH= cd -- "${2:?Supply a release checkout}" && pwd); shift ;;
        --dry-run) dry=1 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; exit 2 ;;
    esac
    shift
done
test -n "$base" && test -n "$release"
test "$base" != "$branch" && test "$release" != "$branch"
# Verify the paired source against the approved rest receipt.
python3 tools/drr26/seam.py --check-reference "$base"
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
entries=$(LC_ALL=C ls -A -- "$out")
if [ -n "$entries" ]; then
    printf 'Capture output must be empty: %s\n' "$out" >&2
    exit 1
fi
# Claim the output even when two launchers observed an empty directory.
mkdir "$out/contracts"
export PYTHONDONTWRITEBYTECODE=1
if [ -n "$dry" ]; then
    export LABYRINTH_CEL_LOOK=off
else
    python3 tools/process_board_density.py --check --only vaeloryx
    export LABYRINTH_CEL_LOOK=all
    for project in "$branch" "$base" "$release"; do
        # Refresh only the ignored compiled look cache from approved paint.
        python3 tools/cel_look.py build --project "$project" --if-stale
    done
fi
python3 tools/drr26/witnesses.py contracts "$out"

make_fixture() {
    project=$1 dragon=$2 depth=$3
    python3 tools/inspection_fixture.py --project "$project" --task-id drr-27 \
        --run-id "drr27-native-$dragon-$$" --manifest "$out/fixture-$dragon.json" \
        --scenario dragon --dragon-id "$dragon" --dragon-case encounter --dragon-depth "$depth" \
        > "$out/fixture-$dragon.log" 2>&1 || { cat "$out/fixture-$dragon.log" >&2; return 1; }
    python3 tools/drr01/finalize_fight.py --fixture-log "$out/fixture-$dragon.log"
}

probe() {
    project=$1 label=$2 view=$3 fixture=$4 contract=$5
    if [ -n "$dry" ]; then
        python3 tools/godot_task_runner.py --project "$project" --task-id drr-27 --stream -- godot \
            --headless --fixed-fps 60 --path . --script "$branch/tools/drr26/native.gd" -- \
            --dry-run --view "$view" --fixture "$fixture" --take-result "$out/$label.json" \
            > "$out/$label.log" 2>&1 || { cat "$out/$label.log"; return 1; }
    else
        python3 tools/visual_probe_runner.py "$branch/tools/drr26/native.gd" --project "$project" \
            --task-id drr-27 --no-headless --display-driver macos --audio-driver Dummy \
            --expect-size 1920x1080 --proof-contract "$out/contracts/$contract.json" \
            --result-manifest "$out/$label-manifest.json" --timeout 120 -- \
            --view "$view" --fixture "$fixture" --take-result "$out/$label.json" \
            > "$out/$label.log" 2>&1 || { cat "$out/$label.log"; return 1; }
    fi
    sed -n '/^DRR27 /p' "$out/$label.log"
}

vaeloryx=$(make_fixture "$branch" vaeloryx 4)
for view in front_l front_r rear_l rear_r; do
    probe "$base" "base-$view" "$view" "$vaeloryx" vaeloryx
    probe "$branch" "task-$view" "$view" "$vaeloryx" vaeloryx
done
for dragon in noctyrax zekarion; do
    depth=4
    if [ "$dragon" = noctyrax ]; then depth=24; fi
    reference=$(make_fixture "$release" "$dragon" "$depth")
    probe "$release" "release-$dragon" front_l "$reference" reference
done
set --
if [ -n "$dry" ]; then set -- --dry-run; fi
python3 tools/drr26/witnesses.py verify "$out" "$@"
