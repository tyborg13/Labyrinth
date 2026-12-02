extends RefCounted

const Data = preload("res://scripts/game_data.gd")
const Store = preload("res://scripts/progression_store.gd")
const Omens = preload("res://scripts/omen_rules.gd")
const Badges = preload("res://scripts/omen_badges.gd")
const Ground = preload("res://scripts/board_surface_rules.gd")
const Generator = preload("res://scripts/room_generator.gd")
const Difficulty = preload("res://scripts/difficulty_tier_rules.gd")
const BASE_DROP := 7
const CAPPED_ROSTER := [Vector2i(6, 4), Vector2i(7, 4), Vector2i(7, 5), Vector2i(7, 6), Vector2i(7, 7)]
const CHECKPOINT := "user://txt57_omens.save"


static func run(proof: SceneTree) -> void:
	var layout: Dictionary = proof.room()
	var base: Dictionary = proof.combat.create_combat(proof.SEED, layout, proof.snapshot())
	for id: String in Data.omens():
		var catalog: Dictionary = Data.omen_def(id)
		var snapshot: Dictionary = Omens.add(proof.snapshot(), id)
		var state: Dictionary = proof.combat.create_combat(proof.SEED, layout, snapshot)
		var entry: Dictionary = Omens.active(state)[0]
		var badge := Badges.Badge.new()
		badge.update_entry(entry)
		print("TXT57 OMEN %s %s" % [id, JSON.stringify(badge.tooltip_text)])
		badge.free()
		_effect(proof, id, base, state, snapshot)
		_duration(proof, id, int(catalog["fights"]), state)
	_hunted(proof)
	_save_continue(proof)


static func _effect(proof: SceneTree, id: String, base: Dictionary, state: Dictionary, snapshot: Dictionary) -> void:
	var player: Dictionary = state["player"]
	match id:
		"ember_ward":
			proof.observe(id, "effect", player["block"] - base["player"]["block"], 6)
		"stone_vow":
			proof.observe(id, "effect", player["stoneskin"] - base["player"]["stoneskin"], 4)
		"quickened_blood":
			var first: int = state["card_play_bonus_this_turn"] - base["card_play_bonus_this_turn"]
			var next: Dictionary = proof.combat._prepare_next_player_turn_in_place(state)
			proof.observe(id, "effect", [first, next["card_play_bonus_this_turn"],
				next["player_movement_capacity"] - base["player_movement_capacity"]], [1, 0, 0])
		"lantern_sight":
			var vision: Array = []
			for _step: int in range(4):
				vision.append(state["umbra"]["vision_activations"])
				state = proof.combat._tick_umbra_player_activation(state)
			proof.observe(id, "effect", vision, [3, 2, 1, 0])
		"ember_tithe", "tithe_of_ash":
			proof.observe(id, "effect", [Omens.ember_drop(state, BASE_DROP), Omens.ember_drop(state, 0)],
				[11 if id == "ember_tithe" else 4, 0])
		"dread":
			proof.observe(id, "effect", player["expose"] - base["player"]["expose"], 3)
		"leaden_limbs":
			var first: int = state["player_movement_capacity"] - base["player_movement_capacity"]
			state["turn"] = 2
			proof.observe(id, "effect", [first, Omens.first_movement(state)], [-1, 0])
		"kindled":
			proof.observe(id, "effect", Ground.has_surface(state, player["pos"], "fire"), true)
		"deepening_dark":
			var heart: Dictionary = proof.room()
			heart["umbra_stage"] = "heart"
			var capped: Dictionary = proof.combat.create_combat(proof.SEED, heart, snapshot)
			var start_stage: String = state["umbra"]["stage"]
			var next: Dictionary = proof.combat._prepare_next_player_turn_in_place(state)
			proof.observe(id, "effect", [start_stage, capped["umbra"]["stage"], next["umbra"]["stage"]],
				[proof.combat.UMBRA_STAGE_ORDER[1], "heart", proof.combat.UMBRA_STAGE_ORDER[1]])


static func _combat_rooms(proof: SceneTree) -> Array[Vector2i]:
	var coords: Array[Vector2i]
	for room: Dictionary in proof.base["rooms"].values():
		if room.get("type") == "combat": coords.append(room["coord"])
	return coords


static func _duration(proof: SceneTree, id: String, duration: int, state: Dictionary) -> void:
	var coords: Array[Vector2i] = _combat_rooms(proof)
	var next: Dictionary = Omens.add(proof.base, id)
	var combat: Dictionary = state.duplicate(true)
	combat["enemies"] = []
	combat["objective"] = {"type": "defeat_all"}
	combat["player"]["hp"] = proof.HP
	var counts: Array = [Omens.active(next)[0]["fights_left"]]
	var expected: Array = [duration]
	for index: int in range(duration):
		next["mode"] = "combat"
		next["current_room"] = coords[index]
		next["pending_reward"] = {}
		next = proof.run.finish_combat(next, combat)
		var active: Array = Omens.active(next)
		counts.append(active[0]["fights_left"] if not active.is_empty() else 0)
		expected.append(duration - index - 1)
	proof.observe(id, "duration", counts, expected)


static func _save_continue(proof: SceneTree) -> void:
	var state: Dictionary = Omens.add(proof.base, "ember_ward")
	state = Omens.tick(state)
	Store.set_run_storage_path(CHECKPOINT)
	var saved: bool = Store.save_run_state(state)
	var resumed: Dictionary = Store.load_checkpoint_for_resume()
	var restored: Dictionary = proof.run.repair_loaded_run_state(resumed)
	var after: Array = Omens.active(restored)
	var refreshed: Array = Omens.active(Omens.add(restored, "ember_ward"))
	proof.observe("omens", "save_continue", [saved, not resumed.is_empty(), _left(after), _left(refreshed)], [true, true, 2, 3])
	Store.set_run_storage_path(Store.DEFAULT_RUN_STORAGE_PATH)


static func _left(entries: Array) -> int:
	return entries[0]["fights_left"] if not entries.is_empty() else 0


static func _hunted(proof: SceneTree) -> void:
	var generator := Generator.new()
	var layout: Dictionary = proof.room()
	layout["objective"] = {"initial_enemy_count": 2}
	var room: Dictionary = {"type": "combat", "coord": Vector2i(1, 0), "depth": 1, "omen_extra_enemies": 1}
	generator._add_omen_enemies(layout, room, proof.SEED)
	var capped: Dictionary = proof.room(CAPPED_ROSTER)
	capped["objective"] = {"initial_enemy_count": 5}
	var normal: Dictionary = capped.duplicate(true)
	generator._add_omen_enemies(capped, room, proof.SEED)
	Difficulty.finalize(normal)
	Difficulty.finalize(capped)
	var guardian: Dictionary = proof.room()
	var other: Dictionary = room.duplicate()
	other["type"] = "guardian"
	generator._add_omen_enemies(guardian, other, proof.SEED)
	var normal_hp: int = normal["enemies"][0]["max_hp"]
	proof.observe("hunted", "roster", [layout["enemies"].size(), capped["enemies"].size(),
		capped["enemies"][0]["max_hp"], guardian["enemies"].size()],
		[3, 5, ceili(normal_hp * 1.2), 2])
