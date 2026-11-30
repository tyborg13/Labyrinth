#!/bin/sh
set -eu
usage='Usage: native.sh <out dir> --base-checkout <af6667140 checkout> --release-checkout <path> [--dry-run]'
if [ "$#" -lt 5 ] || [ "$2" != --base-checkout ] || [ "$4" != --release-checkout ]; then
    printf '%s\n' "$usage" >&2
    exit 2
fi
out=$1
base=$(cd "$3" && pwd)
release=$(cd "$5" && pwd)
shift 5
dry="$*"
if [ "$#" -gt 1 ] || { [ -n "$dry" ] && [ "$dry" != --dry-run ]; }; then
    printf '%s\n' "$usage" >&2
    exit 2
fi
mkdir -p "$out"
out=$(cd "$out" && pwd)
contents=$(ls -A "$out")
if [ -n "$contents" ]; then
    printf 'DRR23 native output is nonempty: %s\n' "$out" >&2
    exit 1
fi
# Claim the directory before writing to protect concurrent runs.
mkdir "$out/contracts"

cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
branch=$PWD
here="$branch/tools/drr23"
task=drr-23
export LABYRINTH_TASK_ID="$task" LABYRINTH_CEL_LOOK=all PYTHONDONTWRITEBYTECODE=1
test "$(git -C "$base" rev-parse HEAD)" = af66671402078b6f3e94fbf8286720cc59dd10ab
git -C "$base" diff --quiet HEAD --
git -C "$release" diff --quiet HEAD --
python3 "$here/native_receipts.py" prepare "$out"

fixture() {
    project=$1
    dragon=$2
    depth=$3
    log="$out/$dragon-fixture.log"
    (
        cd "$project"
        python3 tools/inspection_fixture.py --task-id "$task" --run-id "drr23-$dragon-$$" \
            --manifest "$out/$dragon-fixture.json" --scenario dragon --dragon-id "$dragon" \
            --dragon-case encounter --dragon-depth "$depth"
    ) > "$log" 2>&1
    python3 "$branch/tools/drr18/finalize_fight.py" --fixture-log "$log"
}

noctyrax=$(fixture "$branch" noctyrax 24)
tharokh=$(fixture "$release" tharokh 4)
for side in branch base release; do
    project=$branch
    save=$noctyrax
    dir="$out/$side"
    mkdir "$dir"
    set --
    case "$side" in
        base) project=$base ;;
        release) project=$release; save=$tharokh; set -- --reference ;;
    esac
    if [ "$dry" = --dry-run ]; then
        LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --project "$project" --task-id "$task" \
            --stream -- godot --headless --fixed-fps 60 --path "$project" --script "$here/capture.gd" -- \
            --dry-run --fixture "$save" --receipt "$dir/receipt.json" "$@" > "$dir/runner.log" 2>&1
    else
        python3 tools/cel_look.py build --project "$project" --if-stale >> "$out/cel-look.log" 2>&1
        python3 tools/visual_probe_runner.py "$here/capture.gd" \
            --project "$project" --task-id "$task" --no-headless --display-driver macos --audio-driver Dummy \
            --godot "$here/fixed_godot.sh" --timeout 120 --expect-size 1920x1080 \
            --proof-contract "$out/contracts/$side.json" --result-manifest "$dir/manifest.json" \
            -- --fixture "$save" --receipt "$dir/receipt.json" "$@" > "$dir/runner.log" 2>&1
    fi
    sed -n '/DRR23 /p' "$dir/runner.log"
done
if [ "$dry" = --dry-run ]; then
    python3 "$here/native_receipts.py" verify "$out" --dry-run > "$out/proof.log"
else
    python3 "$here/native_receipts.py" verify "$out" > "$out/proof.log"
fi
cat "$out/proof.log"
