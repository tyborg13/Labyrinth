# Shared diagnostic pack setup. The baseline project is only read.
runner=(python3 tools/godot_task_runner.py --task-id fel-31 --stream)
replay_timeout=3600
replay_fps=60

prepare_inputs() {
    python3 "$tool_dir/proof.py" inputs "$1" "$2" "$3"
    export LABYRINTH_CEL_LOOK=all LABYRINTH_OCCLUDER_EDGE=window
    export FEL30_REPLAY="$2/inputs.jsonl" FEL30_SELECTION="$2/selection.json"
    unset FEL30_SEED_START FEL30_SEED_LIMIT
}

prepare_pack() {
    python3 "$tool_dir/prepare.py" "$1" "$2" "${@:3}"
    "${runner[@]}" -- godot --headless --path . --script "$tool_dir/pack.gd" -- "$2"
}
