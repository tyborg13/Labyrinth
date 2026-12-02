extends RefCounted

const EngineScript = preload("res://scripts/combat_engine.gd")
const GameData = preload("res://scripts/game_data.gd")
const Ground = preload("res://scripts/board_surface_rules.gd")
const Rules = preload("res://scripts/battlefield_rules/dispatcher.gd")
const CommittedRules = preload("res://scripts/battlefield_rules/committed.gd")
const SEED: int = 83
const BOARD_SIZE: int = 11
const HERO := Vector2i(3, 6)
const ADJACENT := Vector2i(4, 6)
const ENEMY_ROOM := Vector2i(4, 1)
const RETREAT_ROOM := Vector2i(3, 1)
const MAX_HERO_HP: int = 24
const ENEMY_HP: int = 25
const Progression = preload("res://scripts/progression_store.gd")
const Run = preload("res://scripts/run_engine.gd")
const SkillFixture = preload("res://tests/suites/skill_run_suite.gd")
const CASES := [
	"capacitor_arc", "melee", "area", "zekarion_storm", "iskaldra_frostbite", "room_frostbite",
	"fire_entry", "fire_start", "trap", "collision", "health_cost", "fatigue", "last_enemy_burst",
	"enemy_death_burst", "pointer_refresh", "continued_checkpoint", "continued_legacy_checkpoint", "last_door", "reduced_motion", "nonlethal",
]

static func build(label: String) -> Dictionary:
	var hp: int = 1
	var hero: Vector2i = HERO
	var enemy: Vector2i = ADJACENT
	var enemy_type: String = "crawler"
	var intent_id: String = "lunge"
	var card: String = "quick_stab"
	var enemy_hp: int = ENEMY_HP
	var route: String = "pass"
	var target: Vector2i = ADJACENT
	var killer: String = ""
	match label:
		"capacitor_arc", "reduced_motion", "nonlethal":
			hp = 12 if label == "nonlethal" else 4
			enemy_type = "lightning_wisp"
			intent_id = "blinding_arc"
		"area":
			enemy_type = "ashen_reaver"
			intent_id = "hooked_sweep"
		"zekarion_storm":
			hp = 4
			enemy_type = "zekarion"
			intent_id = "tempest_breath"
			enemy = Vector2i(5, 4)
		"iskaldra_frostbite":
			enemy_type = "iskaldra"
			intent_id = "rime_talon"
			enemy = Vector2i(7, 2)
		"fire_entry", "pointer_refresh", "trap":
			route = "move"
			target = HERO + Vector2i.UP
		"collision":
			hero = Vector2i(1, 6)
			enemy = Vector2i(2, 6)
		"continued_checkpoint", "continued_legacy_checkpoint":
			route = label
		"health_cost":
			card = "thorn_crown_pact"
			route = "card"
		"enemy_death_burst":
			enemy_type = "ember_tick"
			intent_id = "scuttle"
			enemy_hp = 1
			route = "card"
		"last_enemy_burst":
			card = "cinder_second"
			enemy_hp = 1
			route = "card"
	var grid: Array = []
	for y: int in range(BOARD_SIZE):
		var row: Array = []
		for x: int in range(BOARD_SIZE):
			row.append("wall" if x in [0, BOARD_SIZE - 1] or y in [0, BOARD_SIZE - 1] else "stone")
		grid.append(row)
	var traps: Array = []
	if label in ["trap", "last_enemy_burst"]:
		traps.append({"id": "lethal_probe", "pos": target, "element": "fire", "damage": 4, "base_damage": 4, "armed": true})
	var layout: Dictionary = {"name": "fel-71 proof", "type": "combat", "element": "none", "grid": grid,
		"coord": ENEMY_ROOM, "player_start": hero,
		"enemies": [{"id": 1, "type": enemy_type, "pos": enemy, "hp": enemy_hp, "max_hp": enemy_hp}],
		"traps": traps, "terrain": [], "loot": []}
	var engine := EngineScript.new()
	var state: Dictionary = engine.create_combat(SEED, layout, {"hp": hp, "max_hp": MAX_HERO_HP, "deck_cards": [card], "relics": []})
	state["defiance_remaining"] = 0
	state["umbra"]["radius"] = 99
	state["current_actor"] = {"kind": "player", "key": "player"}
	state["player_turn_time_spent"] = 20
	var deck: Dictionary = state["deck"]
	deck["hand"] = [card]
	deck["draw"] = []
	deck["discard"] = []
	for source: Dictionary in GameData.enemy_def(enemy_type)["intents"]:
		if source["id"] == intent_id:
			state["enemies"][0]["intent"] = source.duplicate(true)
			break
	match label:
		"capacitor_arc", "reduced_motion", "nonlethal":
			for tile: Vector2i in [hero, enemy, enemy + Vector2i.UP, enemy + Vector2i.RIGHT]:
				Ground.place(state, tile, "electrified")
		"zekarion_storm", "iskaldra_frostbite", "room_frostbite":
			var rule_id: String = enemy_type if label != "room_frostbite" else "snare_ice"
			state["battlefield_rule"] = Rules.instance_for(rule_id, 1)
			Ground.place(state, hero, "electrified" if label == "zekarion_storm" else "ice")
			state["turn"] += 1 # Beats sample ground that was already observed.
			Rules.prepare(engine, state)
		"fire_entry", "pointer_refresh", "fire_start":
			Ground.place(state, hero if label == "fire_start" else target, "fire")
			state["turn"] += 1
		"collision":
			# Isolate Collision from the melee packet. The standard enemy action,
			# push keyword, collision resolver and throw playback still execute.
			state["enemies"][0]["intent"]["actions"] = [
				{"type": "melee", "damage": 0, "range": 1, "push": 2}
			]
		"fatigue":
			deck["discard"] = [card]
		"last_enemy_burst":
			Ground.place(state, enemy, "fire")
	if label in ["fire_start", "fatigue"]:
		for entry: Dictionary in state["turn_queue"]:
			entry["time"] = 100
		state["player_turn_time_spent"] = 0
	if label in ["fire_start", "fire_entry", "pointer_refresh"]: killer = "surface"
	if label == "fatigue": killer = "fatigue"
	if label == "health_cost": killer = "card_health_cost"
	if label == "last_enemy_burst": killer = "detonate"
	if label == "enemy_death_burst": killer = "death_burst"
	if label == "trap": killer = "trap"
	if label in ["zekarion_storm", "iskaldra_frostbite", "room_frostbite"]: killer = "battlefield_rule"
	return {"layout": layout, "state": state, "route": route, "target": target, "hp": hp,
		"expected_killer": killer, "card": card, "label": label}

static func resolve(fixture: Dictionary) -> Dictionary:
	var engine := EngineScript.new()
	var state: Dictionary = fixture["state"]
	match fixture["route"]:
		"pass", "continued_checkpoint", "continued_legacy_checkpoint":
			return CommittedRules.advance_to_player(engine, CommittedRules.finish_player_activation(engine, state))
		"move":
			var action: Dictionary = engine.player_movement_action(state)
			return {"state": engine.apply_player_action(state, action, fixture["target"])}
	return {}


static func install(scene: Node, fixture: Dictionary, reduced: bool = false, gear: Dictionary = {}) -> void:
	var profile: Dictionary = Progression.default_data()
	var engine := Run.new()
	var run: Dictionary = engine.create_new_run(SEED, profile)
	if fixture["label"] == "last_door":
		run = SkillFixture._new_run(engine, ["last_door"])
		run = SkillFixture._with_room(run, ENEMY_ROOM, "combat", false)
		run = SkillFixture._with_room(run, RETREAT_ROOM, "room", false)
		run["rooms"]["4,1"]["connections"] = [{"coord": RETREAT_ROOM, "door_dir": Vector2i.LEFT}]
		run["skill_state"]["previous_room"] = RETREAT_ROOM
		run["defiance_remaining"] = 0
		Progression.save_data(run["progression"])
		scene.set("_progression", run["progression"])
	run["mode"] = "combat"
	run["current_room"] = ENEMY_ROOM
	run["current_room_layout"] = fixture["layout"]
	run["combat_state"] = fixture["state"]
	run["player_hp"] = fixture["hp"]
	if not gear.is_empty():
		run["equipped_equipment"].merge(gear, true)
		run["combat_state"]["equipped_equipment"].merge(gear, true)
	if fixture["route"] in ["continued_checkpoint", "continued_legacy_checkpoint"]:
		var combat := EngineScript.new()
		var scheduled: Dictionary = CommittedRules.finish_player_activation(combat, fixture["state"])
		run["combat_state"] = scheduled
		if fixture["route"] == "continued_legacy_checkpoint":
			var phase: Dictionary = CommittedRules.advance_to_player(combat, scheduled)
			run["pending_combat_checkpoints"] = scene.call("_combat_commit_checkpoints", phase["steps"])
		else:
			run["pending_combat_checkpoints"] = [scene.call("_enemy_phase_continuation_checkpoint")]
		if Progression.save_run_state(run): run = Progression.load_saved_run()
	scene.call("_load_run_state", run)
	scene.call("_close_dialogue")
	if fixture["label"] == "last_door":
		# The qualifying profile grants Defiance on load. Stage it as spent so
		# this impact reaches Last Door rather than consuming a prevention charge.
		(scene.get("_combat_state") as Dictionary)["defiance_remaining"] = 0
		(scene.get("_run_state") as Dictionary)["combat_state"]["defiance_remaining"] = 0
	var settings: Dictionary = (scene.get("_settings") as Dictionary).duplicate(false)
	settings["reduced_motion"] = reduced
	scene.set("_settings", settings)

static func start(scene: Node, fixture: Dictionary) -> void:
	match fixture["route"]:
		"pass":
			scene.call("_on_pass_turn_pressed")
		"move":
			scene.call("_begin_player_movement_selection")
			scene.call("_on_board_tile_clicked", fixture["target"])
		"card":
			await scene.call("_on_card_pressed", 0)
			if fixture["card"] == "thorn_crown_pact":
				scene.call("_on_confirm_card_play_pressed")
			else:
				scene.call("_on_board_tile_clicked", fixture["target"])
