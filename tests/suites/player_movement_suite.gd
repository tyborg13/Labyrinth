extends RefCounted

const CombatEngine = preload("res://scripts/combat_engine.gd")
const GameData = preload("res://scripts/game_data.gd")
const Paths = preload("res://scripts/path_utils.gd")

static func run(expect: Callable) -> void:
	# Other suites reuse _state without running these Snare regressions.
	load("res://tests/suites/snare_regression_suite.gd").run_vault(expect)
	_test_default_pool_and_split_spending(expect)
	_test_card_play_interleaving(expect)
	_test_turn_resource_exhaustion(expect)
	_test_turn_reset_and_relic_capacity(expect)

static func _test_default_pool_and_split_spending(expect: Callable) -> void:
	var combat := CombatEngine.new()
	var state: Dictionary = _state(combat)
	expect.call(combat.player_movement_capacity(state) == 2, "Player turns should start with a two-tile movement capacity")
	expect.call(combat.player_movement_remaining(state) == 2, "The complete movement pool should be available at turn start")
	var origin: Vector2i = (state.get("player", {}) as Dictionary).get("pos", Vector2i.ZERO)
	var invalid_state: Dictionary = combat.apply_player_movement(state, Vector2i(0, 0))
	expect.call(invalid_state == state, "An invalid movement click should not mutate combat state or spend movement")
	state = combat.apply_player_movement(state, origin + Vector2i(1, 0))
	expect.call(combat.player_movement_remaining(state) == 1, "Moving one traversed tile should spend exactly one movement")
	expect.call(int(state.get("cards_played_this_turn", -1)) == 0 and not state.has("pending_card_payment"), "Independent movement should not spend or reserve a card play")
	var invalid_after_move: Dictionary = combat.apply_player_movement(state, Vector2i(0, 0))
	expect.call(not invalid_after_move.has("last_player_movement"), "An invalid movement request should not retain an older successful movement result")
	expect.call(combat.player_movement_remaining(invalid_after_move) == 1, "An invalid movement request should preserve the remaining pool")
	var after_one: Vector2i = (state.get("player", {}) as Dictionary).get("pos", Vector2i.ZERO)
	state = combat.apply_player_movement(state, after_one + Vector2i(0, 1))
	expect.call(combat.player_movement_remaining(state) == 0, "The second one-tile move should exhaust the pool")
	expect.call(combat.player_movement_action(state).is_empty() and combat.player_movement_targets(state).is_empty(), "Exhausted movement should expose no further movement targets")

static func _test_card_play_interleaving(expect: Callable) -> void:
	var combat := CombatEngine.new()
	var state: Dictionary = _state(combat)
	var origin: Vector2i = (state.get("player", {}) as Dictionary).get("pos", Vector2i.ZERO)
	state = combat.apply_player_movement(state, origin + Vector2i(1, 0))
	state = combat.finish_player_card(state, 0)
	expect.call(combat.player_movement_remaining(state) == 1, "Playing a card between moves should preserve unused movement")
	expect.call(combat.cards_remaining_this_turn(state) == 1, "Movement should not alter the card-play budget")
	var after_card: Vector2i = (state.get("player", {}) as Dictionary).get("pos", Vector2i.ZERO)
	state = combat.apply_player_movement(state, after_card + Vector2i(0, 1))
	expect.call(combat.player_movement_remaining(state) == 0, "Movement should remain usable after a card play")

static func _test_turn_resource_exhaustion(expect: Callable) -> void:
	var combat := CombatEngine.new()
	var state: Dictionary = _state(combat)
	expect.call(not combat.player_turn_resources_exhausted(state), "A fresh activation should not be exhausted")
	state["cards_played_this_turn"] = combat.cards_remaining_this_turn(state)
	expect.call(not combat.player_turn_resources_exhausted(state), "Exhausting card plays alone should preserve the movement phase")
	state["cards_played_this_turn"] = 0
	state["player_movement_remaining"] = 0
	expect.call(not combat.player_turn_resources_exhausted(state), "Exhausting movement alone should preserve card plays")
	state["cards_played_this_turn"] = combat.cards_remaining_this_turn(state)
	expect.call(combat.player_turn_resources_exhausted(state), "Exhausting both movement and card plays should end the activation automatically")

static func _test_turn_reset_and_relic_capacity(expect: Callable) -> void:
	var combat := CombatEngine.new()
	var state: Dictionary = _state(combat)
	var origin: Vector2i = (state.get("player", {}) as Dictionary).get("pos", Vector2i.ZERO)
	state = combat.apply_player_movement(state, origin + Vector2i(2, 0))
	expect.call(int((state.get("last_player_movement", {}) as Dictionary).get("spent", 0)) == 2, "A two-tile destination should spend the two traversed path tiles")
	state = combat.prepare_next_player_turn(state)
	expect.call(combat.player_movement_remaining(state) == 2, "A new player activation should refill the movement pool")
	var boots_state: Dictionary = _state(combat, ["pilgrim_boots"])
	expect.call(combat.player_movement_capacity(boots_state) == 3 and combat.player_movement_remaining(boots_state) == 3, "Pilgrim Boots should translate to one extra movement each turn")

static func _state(combat: CombatEngine, relics: Array = [], _skills: Array = []) -> Dictionary:
	return combat.create_combat(611, _room(), {
		"hp": GameData.fixed_point_amount(30),
		"max_hp": GameData.fixed_point_amount(30),
		"deck_cards": ["quick_stab", "brace"],
		"relics": relics,
		"hand_size": 2,
		"heal_bonus": 0
	})

static func _room() -> Dictionary:
	var grid: Array = []
	for y: int in range(8):
		var row: Array[String]
		for x: int in range(8):
			row.append("wall" if x == 0 or y == 0 or x == 7 or y == 7 else "stone")
		grid.append(row)
	return {
		"name": "Movement Test Room",
		"coord": Vector2i(1, 0),
		"depth": 1,
		"type": "combat",
		"grid": grid,
		"player_start": Vector2i(2, 4),
		"enemies": [{"id": 1, "type": "crawler", "pos": Vector2i(6, 2), "hp": 100, "max_hp": 100, "block": 0}],
		"loot": [],
		"traps": []
	}
