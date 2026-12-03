extends RefCounted
## Find an authored Fire encounter with a Crawler move ending on a three-tile wake.
const Run = preload("res://scripts/run_engine.gd")
const Game = preload("res://scripts/combat_engine.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Store = preload("res://scripts/progression_store.gd")
const Ground = preload("res://scripts/board_surface_rules.gd")
const Generator = preload("res://scripts/room_generator.gd")

const COLD_SEED := 98
const COLD_ROOM := Vector2i(1, -1)
const WARM_SEED := 100
const WARM_ROOM := Vector2i(1, -1)
const HEALTH := 100
const SPENT_TIME := 4

var run := Run.new()
var game := Game.new()
var generator := Generator.new()

func make(warm: bool) -> Dictionary:
	var seed: int = WARM_SEED if warm else COLD_SEED
	var coord: Vector2i = WARM_ROOM if warm else COLD_ROOM
	var profile: Dictionary = Tutorial.complete_tutorial(Store.default_data())
	var start: Dictionary = run.create_new_run(seed, profile)
	var room: Dictionary = run.room_metadata(start, coord)
	if room.get("type") != "combat" or room.get("element") != "fire" or int(room.get("depth", 0)) != 1:
		return {}
	return _entry(start, room, not warm)

func _entry(start: Dictionary, room: Dictionary, preferred: bool = true) -> Dictionary:
	var coord: Vector2i = room["coord"]
	var preview: Dictionary = start.duplicate(true)
	var authored: Dictionary = preview["rooms"]["%d,%d" % [coord.x, coord.y]]
	authored["revealed"] = true
	authored["visited"] = true
	authored["cleared"] = false
	authored["fight_number"] = 1
	preview["current_room"] = coord
	preview["mode"] = Run.MODE_PRE_BATTLE
	preview["pre_battle_pending"] = true
	preview["pre_battle_travel_dir"] = Vector2i.RIGHT
	preview["current_room_layout"] = run.call("_display_layout_for_room", preview["seed"], authored, Vector2i.RIGHT)
	preview["player_hp"] = HEALTH
	preview["player_max_hp"] = HEALTH
	var combat: Dictionary = run.begin_pre_battle_combat(preview)
	var state: Dictionary = combat.get("combat_state", {})
	var entered: Dictionary = run.room_metadata(combat, coord)
	if state.is_empty() or (preferred and entered.get("encounter_id") != "t1_element"):
		return {}
	if not entered.has("encounter_id"): return {}
	var stage: Dictionary = plan(state)
	if stage.is_empty():
		return {}
	return {"preview": preview, "room": coord, "encounter": entered["encounter_id"], "stage": stage}

func plan(source: Dictionary) -> Dictionary:
	var state: Dictionary = source.duplicate(true)
	state["traps"] = []
	state["player_turn_time_spent"] = SPENT_TIME
	var enemies: Array = state["enemies"]
	var turns: Dictionary = game.advance_to_next_player_turn_with_steps(game.finish_player_activation(state))
	for step: Dictionary in turns.get("steps", []):
		if step.get("kind") != "move":
			continue
		for enemy: Dictionary in enemies:
			if enemy.get("type") != "crawler" or step.get("actor_key") != "enemy_%d" % enemy["id"]:
				continue
			var tile: Vector2i = step["to"]
			if not Ground.can_place(state, tile):
				continue
			var trap: Dictionary = generator.call("_trap_for_tile", tile, "fire", 1)
			var tiles: Array[Vector2i] = game.trap_ground_tiles(state, trap)
			if tiles.size() != 3 or not _visible_move_trigger(state, trap, enemy):
				continue
			state["traps"] = [trap]
			return {"state": state, "trap": tile, "tiles": tiles, "enemy_id": enemy["id"]}
	return {}

func _visible_move_trigger(state: Dictionary, trap: Dictionary, enemy: Dictionary) -> bool:
	var candidate: Dictionary = state.duplicate(true)
	candidate["traps"] = [trap]
	var result: Dictionary = game.advance_to_next_player_turn_with_steps(game.finish_player_activation(candidate))
	for step: Dictionary in result.get("steps", []):
		for triggered: Dictionary in step.get("triggered_traps", []):
			if triggered.get("id") == trap["id"]:
				return step.get("kind") == "move" and step.get("to") == trap["pos"] and step.get("actor_key") == "enemy_%d" % enemy["id"]
	return false
