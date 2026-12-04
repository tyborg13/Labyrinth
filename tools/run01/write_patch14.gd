extends SceneTree
## Run under the patch-14 source snapshot. Writes a production-format fixture
## at the middle Hearth of Section V, with a completed path to that point.
const Store = preload("res://scripts/progression_store.gd")
const Run = preload("res://scripts/run_engine.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Chronicle = preload("res://scripts/chronicle_rules.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const SEED: int = 16302
const SECTION_V: int = 4

func _initialize() -> void:
	Runtime.apply_from_environment()
	var args := OS.get_cmdline_user_args()
	assert(args.size() == 1)
	var output: String = args[0]
	DirAccess.make_dir_recursive_absolute(output)
	Store.set_storage_path(output.path_join("progression.json"))
	Store.set_run_storage_path(output.path_join("run.save"))
	var profile: Dictionary = Store.prepare_for_new_run(Store.default_data())
	profile[Tutorial.PROGRESSION_KEY] = {"version": Tutorial.VERSION, "status": "dismissed", "completed_steps": []}
	var engine := Run.new()
	var state: Dictionary = engine.create_new_run(SEED, profile)
	assert(state["section_map_layout_revision"] == 8 and state["map_sections"].size() == 6)
	var coord := Vector2i.ZERO
	while true:
		var room: Dictionary = Graph.room(state, coord)
		room.merge({"visited": true, "cleared": true, "revealed": true}, true)
		state["current_room"] = coord
		Graph.refresh_knowledge(state)
		Chronicle.enter_room(state, room)
		if room["type"] == "boss":
			state["run_stats"]["dragons_slain"].append(room["boss_id"])
		if int(room["section_index"]) == SECTION_V and int(room["map_step"]) == Graph.V7_MID_HEARTH_STEP:
			break
		coord = room["connections"][0]["coord"]
	state[Run.FIRST_COMBAT_WON_KEY] = true
	state["current_room_layout"] = engine._display_layout_for_room(SEED, Graph.room(state, coord), Vector2i.ZERO)
	var saved: bool = Store.save_data(state["progression"]) and Store.save_run_state(state)
	print("PATCH 14 FIXTURE: saved=%s revision=%d sections=%d section=V room=%s" % [saved, state["section_map_layout_revision"], state["map_sections"].size(), str(coord)])
	quit(int(not saved))
