extends RefCounted
## Small combat setup adapted from tools/fel28/fixtures.gd. The run graph,
## persistence, card resolution, reward creation and Continue are production.
const Combat = preload("res://scripts/combat_engine.gd")
const Surfaces = preload("res://scripts/board_surface_rules.gd")
const Map = preload("res://scripts/section_map_graph.gd")

const HERO := Vector2i(4, 4)
const ENEMY := Vector2i(5, 4)
const ENEMY_HEALTH := 1
const HERO_HEALTH := 24
const HOVER_ENEMY_HEALTH := 24
const METEOR_DAMAGE := 50
const LATE_ENEMY_TIME := 100
const BOARD_WIDTH := 9
const REACH_EXIT := Vector2i(4, 3)
const CARD := "whirlwind_slash"
const FULL_HAND := [CARD, "pale_spark", "hamstring_shot", "brace", CARD, "pale_spark", CARD]

static func install(scene: Node, seed: int, kind: String) -> Dictionary:
	var run: Dictionary = scene._run_state.duplicate(true)
	var coord: Vector2i = run.get("current_room", Vector2i.ZERO)
	var room: Dictionary = Map.room(run, coord)
	room["type"] = "combat"
	room["cleared"] = false
	var grid: Array = []
	for y: int in range(BOARD_WIDTH):
		var row: Array = []
		for x: int in range(BOARD_WIDTH):
			row.append("wall" if x in [0, BOARD_WIDTH - 1] or y in [0, BOARD_WIDTH - 1] else "stone")
		grid.append(row)
	var enemy: String = "cinder_ooze" if kind == "ooze_split" else "crawler"
	var enemy_health: int = HOVER_ENEMY_HEALTH if kind == "hover" else ENEMY_HEALTH
	var layout := {"grid": grid, "player_start": HERO, "terrain": [], "loot": [], "traps": [],
		"enemies": [{"id": 1, "type": enemy, "pos": ENEMY, "hp": enemy_health, "max_hp": enemy_health, "block": 0}]}
	if kind == "hero_move":
		layout["objective"] = {"type": "reach_exit", "exits": [{"target_tile": REACH_EXIT, "door_tile": REACH_EXIT, "coord": Vector2i.RIGHT}]}
	var hand: Array[String]
	hand.assign(FULL_HAND if kind == "hover" else [CARD])
	var combat: Dictionary = Combat.new().create_combat(seed, layout,
		{"hp": HERO_HEALTH, "max_hp": HERO_HEALTH, "deck_cards": hand, "hand_size": hand.size(), "relics": []})
	combat["deck"]["hand"] = hand
	combat["deck"]["draw"] = ["quick_stab"] if kind == "hover" else []
	combat["deck"]["discard"] = []
	combat["umbra"]["radius"] = 99
	if kind in ["enemy_turn", "skill_receipt"]:
		Surfaces.place(combat, ENEMY, "fire", {"actor_kind": "player"})
	if kind in ["turn_start", "ooze_split"]:
		for entry: Dictionary in combat["turn_queue"]:
			if entry.get("kind") == "enemy": entry["time"] = int(combat.get("initiative_clock", 0)) + LATE_ENEMY_TIME
		combat["meteor_marks"] = [{"tiles": [ENEMY], "damage": METEOR_DAMAGE, "element": "fire", "surface": "fire", "card_id": "meteorfall"}]
	run["mode"] = "combat"
	run["combat_state"] = combat
	run["current_room_layout"] = layout
	run["player_hp"] = HERO_HEALTH
	run["player_max_hp"] = HERO_HEALTH
	scene._load_run_state(run)
	scene._close_dialogue()
	scene._save_run_progress()
	return run
