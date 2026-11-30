#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
root="$PWD"
base="$(cd "${1:?Pass the beeec56ef feature-off worktree}" && pwd)"
mkdir -p "${2:?Pass a fresh output directory}"
out="$(cd "$2" && pwd)"
reference="$(cd "${FEL37_REFERENCE_WORKTREE:-$root/../fel-37}" && pwd)"
shift 2
dry=false
short=false
for option in "$@"; do
    case "$option" in
        --dry-run) dry=true ;;
        --short) short=true ;;
        *) printf 'Unknown option %s\n' "$option" >&2; exit 2 ;;
    esac
done
status=0
record_runner_status() {
    local side="$1" take="$2" result="$3"
    if [[ "$result" == 0 ]]; then return; fi
    printf 'FEL37 NATIVE_RUNNER side=%s take=%s exit=%s\n' "$side" "$take" "$result"
    if [[ "$side" != reference ]]; then status=1; fi
}
git -C "$base" merge-base --is-ancestor beeec56ef HEAD
if git -C "$base" merge-base --is-ancestor 0169e48af HEAD ||
   git -C "$base" merge-base --is-ancestor 9dedbe17e HEAD; then
    printf 'FEL38 NATIVE_BASE feature_off=false path=%s\n' "$base" >&2
    exit 1
fi
if [[ -n "$(find "$out" -mindepth 1 -maxdepth 1 -print -quit)" ]]; then
    printf 'Expected a fresh native output directory at %s\n' "$out" >&2
    exit 1
fi
test "$(git -C "$reference" rev-parse HEAD)" = "$(git rev-parse "${FEL37_REFERENCE_REV:-9dedbe17e}")"
export LABYRINTH_CEL_LOOK=all LABYRINTH_PROBE_WINDOW=1
touch "$out/lancer-gallery"
runner=(python3 tools/godot_task_runner.py --task-id "${FEL37_TASK_ID:-fel-38}" --stream)
python3 tools/inspection_fixture.py --task-id "${FEL37_TASK_ID:-fel-38}" --run-id "fel38-depth4-$$" \
    --manifest "$out/vaeloryx-fixture.json" --scenario dragon --dragon-id vaeloryx --dragon-depth 4 \
    --dragon-case encounter > "$out/fixture.log" 2>&1
fixture="$(python3 tools/fel36/native_media.py fixture "$out/fixture.log")"
gallery="$root/tools/fel36/roster.json"
sides=(base reference branch)
if $short; then
    gallery="$root/tools/fel37/short_roster.json"
    sides=(reference branch)
fi
for side in "${sides[@]}"; do
    project="$root"
    if [[ "$side" == base ]]; then project="$base"; fi
    if [[ "$side" == reference ]]; then project="$reference"; fi
    if ! $dry; then
        python3 tools/cel_look.py build --project "$project" --if-stale
    fi
    if ! $short; then
        folder="$out/$side/idle"
        mkdir -p "$folder"
        export FEL35_MOTION_OUT="$folder"
        command=(python3 tools/visual_probe_runner.py "$root/tools/fel37/encounter.gd" --project "$project" \
            --task-id "${FEL37_TASK_ID:-fel-38}" --no-headless --display-driver macos --audio-driver Dummy --attempts 1 --timeout 240 \
            --godot "$root/tools/fel35/movie_godot.sh" --expect-size 1920x1080 \
            --proof-contract "$root/tools/fel37/idle_contract.json" --result-manifest "$folder/manifest.json" \
            -- "$fixture" "$folder/times.json")
        if $dry; then
            printf 'FEL37 PLAN idle %s' "$side"
            printf ' %q' "${command[@]}"
            printf '\n'
            "${runner[@]}" --timeout 240 -- godot --headless --fixed-fps 60 --path "$project" \
                --script "$root/tools/fel37/encounter.gd" -- "$fixture" "$folder/times.json" > "$folder/runner.log" 2>&1 || status=1
        else
            "${command[@]}" > "$folder/runner.log" 2>&1 || record_runner_status "$side" idle "$?"
        fi
    fi
    if [[ "$side" == base ]]; then continue; fi
    pack="$out/$side/still-pack"
    python3 tools/fel37/prepare.py clock "$pack" "$project"
    "${runner[@]}" -- godot --headless --path . --script tools/fel31/pack.gd -- "$pack" > "$out/$side/still-pack.log" 2>&1
    export FEL37_STILL_PACK="$pack/probe.pck"
    for take in gallery rest; do
        folder="$out/$side/$take"
        mkdir -p "$folder"
        source="$gallery"
        probe="$root/tools/fel37/lancer_gallery.gd"
        if [[ "$take" == rest ]]; then
            source="$fixture"
            probe="$root/tools/fel36/native_probe.gd"
        fi
        command=(python3 tools/visual_probe_runner.py "$probe" --project "$project" \
            --task-id "${FEL37_TASK_ID:-fel-38}" --no-headless --display-driver macos --audio-driver Dummy --attempts 1 --timeout 240 \
            --godot "$root/tools/fel37/still_godot.sh" --expect-size 1920x1080 \
            --proof-contract "$root/tools/fel36/native_contract.json" \
            --result-manifest "$folder/manifest.json" -- "$take" "$source" "$folder/takes.json")
        if $dry; then
            printf 'FEL37 PLAN %s %s' "$take" "$side"
            printf ' %q' "${command[@]}"
            printf '\n'
            "${runner[@]}" --timeout 240 -- godot --headless --fixed-fps 60 --path "$project" \
                --main-pack "$FEL37_STILL_PACK" --script "$probe" -- "$take" "$source" "$folder/takes.json" > "$folder/runner.log" 2>&1 || status=1
        else
            "${command[@]}" > "$folder/runner.log" 2>&1 || record_runner_status "$side" "$take" "$?"
        fi
    done
done
if ! $short; then
    if $dry; then
        "$root/tools/fel37/census.sh" "$reference" "$out/census" --dry-run || status=1
    else
        FEL37_DEFER_NATIVE_COMPARE=1 "$root/tools/fel37/census.sh" "$reference" "$out/census" --native || status=1
    fi
fi
if ! $dry; then
    archive_mode=full
    if $short; then archive_mode=short; fi
    # The reference diagnoses the archived renderer errors independently.
    python3 tools/fel37/proof.py native-errors "$out" --archive-mode "$archive_mode" \
        --variants "${FEL37_CENSUS_VARIANTS:-33 35}" || status=1
fi
if $dry; then
    mode=dry
    if $short; then mode=dry-short; fi
    python3 tools/fel37/proof.py "$mode" "$out" "$gallery" || status=1
elif [[ "$status" == 0 ]]; then
    mode=native
    if $short; then
        mode=native-short
    else
        read -r -a variants <<< "${FEL37_CENSUS_VARIANTS:-33 35}"
        for variant in "${variants[@]}"; do
            python3 tools/fel37/proof.py native-census "$out/census/fel$variant" || status=1
        done
    fi
    python3 tools/fel37/proof.py "$mode" "$out" "$gallery" || status=1
fi
exit "$status"
