#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
root="$PWD"
base="$(cd "${1:?Pass the 9dedbe17e reference worktree}" && pwd)"
mkdir -p "${2:?Pass a fresh output directory}"
out="$(cd "$2" && pwd)"
mode="${3:---headless}"
reference="${FEL37_CENSUS_INPUTS:-/private/tmp/labyrinth_codex/fel-30}"
[[ "$mode" == --headless || "$mode" == --native || "$mode" == --dry-run ]]
read -r -a variants <<< "${FEL37_CENSUS_VARIANTS:-33 35}"
status=0
runner=(python3 tools/godot_task_runner.py --task-id fel-38 --stream)
export LABYRINTH_CEL_LOOK=all LABYRINTH_OCCLUDER_EDGE=window LABYRINTH_PROBE_WINDOW=1
for variant in "${variants[@]}"; do
    folder="$out/fel$variant"
    mkdir -p "$folder"
    tool="$root/tools/fel$variant"
    selection=native
    if [[ "$mode" == --headless ]]; then selection=headless; fi
    python3 "$tool/proof.py" inputs "$reference" "$folder" "$selection" > "$folder/plan.log"
    export FEL30_REPLAY="$folder/inputs.jsonl" FEL30_SELECTION="$folder/selection.json"
    replays=()
    for side in base branch; do
        if [[ "$mode" == --headless && "$side" == base && -n "${FEL37_CENSUS_BASE_CACHE:-}" ]]; then
            ln -s "$(cd "$FEL37_CENSUS_BASE_CACHE/fel$variant/base" && pwd)" "$folder/base"
            continue
        fi
        project="$root"
        if [[ "$side" == base ]]; then project="$base"; fi
        pack="$folder/$side-pack"
        python3 "$tool/prepare.py" "$project" "$pack"
        if [[ "$mode" != --headless || "${FEL37_SYNC_CLOCK:-0}" == 1 ]]; then
            python3 tools/fel37/prepare.py clock "$pack" "$project"
        fi
        "${runner[@]}" -- godot --headless --path . --script tools/fel31/pack.gd -- "$pack" > "$folder/$side-pack.log" 2>&1
        export FEL30_OVERLAY="$pack/probe.pck" FEL31_SIDE="$side"
        if [[ "$mode" == --headless ]]; then
            for start in 0 2 4; do
                dest="$folder/$side/$start"
                mkdir -p "$dest"
                FEL30_OUTPUT="$dest" FEL30_SEED_START="$start" FEL30_SEED_LIMIT=2 \
                    "${runner[@]}" --timeout 3600 -- godot --headless --fixed-fps 60 --path "$project" \
                    --main-pack "$FEL30_OVERLAY" --script res://tools/fel30/census.gd > "$dest/runner.log" 2>&1 &
                replays+=("$!")
            done
        else
            export FEL30_OUTPUT="$folder/$side-frames"
            mkdir -p "$FEL30_OUTPUT"
            command=(python3 tools/visual_probe_runner.py --project "$project" --task-id fel-38 --no-headless \
                --display-driver macos --audio-driver Dummy --attempts 1 --godot "$root/tools/fel37/census_godot.sh" \
                --timeout 3600 --expect-size 1920x1080 --proof-contract "$folder/native-contract.json" \
                --result-manifest "$folder/$side-manifest.json" res://tools/fel30/census.gd)
            if [[ "$mode" == --dry-run ]]; then
                printf 'FEL37 PLAN FEL3%s %s' "${variant:1}" "$side"
                printf ' %q' "${command[@]}"
                printf '\n'
            else
                mkdir -p "$folder/$side"
                if "${command[@]}" > "$folder/$side/runner.log" 2>&1; then
                    :
                else
                    printf 'FEL37 NATIVE_RUNNER side=census-%s take=fel%s exit=%s\n' "$side" "$variant" "$?"
                    if [[ "$side" == branch ]]; then status=1; fi
                fi
            fi
        fi
    done
    if [[ "$mode" == --headless ]]; then
        for replay in "${replays[@]}"; do wait "$replay" || status=1; done
        python3 tools/fel37/proof.py census "$folder" || status=1
    fi
done
if [[ "$mode" == --native ]]; then
    python3 tools/fel37/proof.py native-errors "$out" --archive-mode census --variants "${variants[*]}" || status=1
    if [[ "$status" == 0 && "${FEL37_DEFER_NATIVE_COMPARE:-0}" != 1 ]]; then
        for variant in "${variants[@]}"; do
            python3 tools/fel37/proof.py native-census "$out/fel$variant" || status=1
        done
    fi
fi
exit "$status"
