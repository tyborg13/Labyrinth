# The diagnostic pack stages copies of the sources. The baseline stays read-only.
runner=(python3 tools/godot_task_runner.py --task-id fel-33 --stream)
replay_timeout=3600
replay_fps=60
reference="${FEL33_REFERENCE:-/private/tmp/labyrinth_codex/fel-30}"

prepare_inputs() {
    python3 "$tool_dir/proof.py" inputs "$reference" "$out" "$1"
    export LABYRINTH_CEL_LOOK=all LABYRINTH_OCCLUDER_EDGE=window
    export FEL30_REPLAY="$out/inputs.jsonl" FEL30_SELECTION="$out/selection.json"
    unset FEL30_SEED_START FEL30_SEED_LIMIT
}

prepare_pack() {
    python3 "$tool_dir/prepare.py" "$1" "$2" "${@:3}"
    "${runner[@]}" -- godot --headless --path . --script tools/fel31/pack.gd -- "$2"
}
