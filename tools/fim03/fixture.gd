extends RefCounted

const Combat = preload("res://scripts/combat_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const Events = preload("res://scripts/event_rules.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Run = preload("res://scripts/run_engine.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")

const SEED: int = 144201
const SIZE := Vector2i(1920, 1080)
const FIRST_PICKUP := Vector2i(3, 4)
const SECOND_PICKUP := Vector2i(4, 4)
const HERO := Vector2i(2, 4)
const ENEMY := Vector2i(5, 4)
const ENEMY_HEALTH: int = 1
const BOARD_SIZE: int = 9
const FIGHT_CARD: String = "whirlwind_slash"
const SHOP_BUDGET: int = 1500
const VISIBILITY_RADIUS: int = 99
const EVENT_ID: String = "hanged_knight"
const EVENT_CHOICE: String = "boots"

static func state() -> Dictionary:
	return Run.new().create_new_run(SEED, Tutorial.complete_tutorial(Store.default_data()))

static func fight(ids: Array) -> Dictionary:
	var run: Dictionary = state()
	var engine := Run.new()
	for link: Dictionary in Graph.room(run, Vector2i.ZERO).get("connections", []):
		var destination: Vector2i = link["coord"]
		if engine.room_metadata(run, destination).get("type") == "combat":
			Graph.room(run, destination)["revealed"] = true
			run = engine.move_to_room(run, destination)
			break
	var coord: Vector2i = run["current_room"]
	var room: Dictionary = Graph.room(run, coord)
	room.merge({"type": "combat", "cleared": false}, true)
	var grid: Array = []
	for y: int in BOARD_SIZE:
		var row: Array = []
		for x: int in BOARD_SIZE:
			row.append("wall" if x in [0, BOARD_SIZE - 1] or y in [0, BOARD_SIZE - 1] else "stone")
		grid.append(row)
	var loot: Array = []
	var tiles := [FIRST_PICKUP, SECOND_PICKUP]
	for index: int in ids.size():
		loot.append({"kind": "equipment", "equipment_id": ids[index], "pos": tiles[index]})
	var layout := {"grid": grid, "player_start": HERO, "terrain": [], "loot": loot, "traps": [],
		"enemies": [{"id": 1, "type": "crawler", "pos": ENEMY, "hp": ENEMY_HEALTH, "max_hp": ENEMY_HEALTH, "block": 0}]}
	var hand: Array[String]
	hand.append(FIGHT_CARD)
	var combat: Dictionary = Combat.new().create_combat(SEED, layout, {"hp": run["player_hp"],
		"max_hp": run["player_max_hp"], "deck_cards": hand, "hand_size": hand.size(), "relics": []})
	combat["room_coord"] = coord
	combat["deck"]["hand"] = hand
	combat["deck"]["draw"] = []
	combat["deck"]["discard"] = []
	combat["umbra"]["radius"] = VISIBILITY_RADIUS
	run["mode"] = "combat"
	run["combat_state"] = combat
	run["current_room_layout"] = layout
	return run

static func shop(progression: Dictionary = {}) -> Dictionary:
	var engine := Run.new()
	var run: Dictionary = state() if progression.is_empty() else engine.create_new_run(SEED, progression)
	for room: Dictionary in run["rooms"].values():
		if room.get("type") != Run.MERCHANT_SCAVENGER or room.get("section_index") != 0:
			continue
		run["current_room"] = room["coord"]
		run["current_room_layout"] = engine._display_layout_for_room(SEED, room, Vector2i.ZERO)
		return engine.set_held_embers(run, SHOP_BUDGET)
	return {}

static func cleared_room() -> Dictionary:
	var run: Dictionary = fight([])
	run["mode"] = "room"
	run["combat_state"] = {}
	run["current_room_layout"]["enemies"] = []
	var room: Dictionary = Graph.room(run, run["current_room"])
	room["cleared"] = true
	return run

static func event() -> Dictionary:
	var run: Dictionary = cleared_room()
	Graph.room(run, run["current_room"]).merge({"type": "event", "cleared": false, "event_id": EVENT_ID}, true)
	return Events.enter_event(run)
