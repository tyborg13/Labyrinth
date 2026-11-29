extends RefCounted

const Store = preload("res://scripts/progression_store.gd")
const EngineRules = preload("res://scripts/run_engine.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Objectives = preload("res://scripts/combat_objective_rules.gd")

const CHECKPOINT := {"map_prebattle": "00007", "start": "00008", "event": "00066", "event_continue": "00066", "board": "00115", "reach_exit": "00115", "reward_exit": "00115", "continue": "00019"}
const DESTINATION := {
	"map_prebattle": Vector2i(1, -1), "event": Vector2i(2, -2),
	"board": Vector2i(-2, -2), "reach_exit": Vector2i(-2, -2),
}
const PROFILE_FILES := ["run.save", "progression.json", "recent_events.json"]

static func destination(label: String) -> Vector2i:
	return DESTINATION[label]

static func stage(checkpoints: String, profile: String, label: String) -> bool:
	if not CHECKPOINT.has(label): return false
	var source: String = checkpoints.path_join(CHECKPOINT[label])
	for file: String in PROFILE_FILES:
		if FileAccess.file_exists(source.path_join(file)):
			if DirAccess.copy_absolute(source.path_join(file), profile.path_join(file)) != OK: return false
	return FileAccess.file_exists(profile.path_join("run.save"))

static func stage_escape() -> bool:
	# Reuse the census board-to-board destination and stage only the previous
	# combat's legal crossed threshold. RunEngine builds the ordinary reward.
	var run: Dictionary = Store.load_saved_run()
	var rules := EngineRules.new()
	var combat := Combat.new()
	var coord: Vector2i = run["current_room"]
	var target: Vector2i = destination("reach_exit")
	var route: Dictionary
	for option: Dictionary in rules.exit_options(run):
		if option.get("coord") == target: route = option
	if route.is_empty(): return false
	var direction: Vector2i = route["dir"]
	var door: Vector2i = route["door_tile"]
	var target_tile: Vector2i = door - direction
	var layout: Dictionary = run["current_room_layout"].duplicate(true)
	layout["coord"] = coord
	layout["objective"] = {"type": Objectives.REACH_EXIT, "exits": [{
		"target_tile": target_tile, "door_tile": door, "direction": direction, "coord": target, "kind": "outward",
	}]}
	var state: Dictionary = combat.create_combat(int(run["seed"]), layout, rules._player_snapshot(run))
	state["player"]["pos"] = target_tile
	run["mode"] = "combat"
	run["combat_state"] = state
	var reward: Dictionary = rules.finish_combat(run, state)
	return reward.get("mode") == "reward" and not rules.pending_escape(reward).is_empty() and Store.save_run_state(reward)

static func stable_checkpoint(saved: Dictionary) -> Dictionary:
	var state: Dictionary = saved.duplicate(true)
	# Separate processes have different elapsed play time. Keep the rest of
	# the checkpoint, including its room, progression and analytics cursors.
	if state.has("run_stats"): state["run_stats"].erase("run_seconds")
	return state
