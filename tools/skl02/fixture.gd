extends RefCounted

const Ground = preload("res://scripts/board_surface_rules.gd")
const Chain = preload("res://tests/suites/chain_attack_suite.gd")
const SEED: int = 84301
const HERO := Vector2i(2, 4)
const TARGET := Vector2i(4, 4)
const BLOCKER := Vector2i(5, 4)
const DISTANT := Vector2i(7, 4)

static func board(engine: RefCounted, ranks: Dictionary = {}) -> Dictionary:
	var state: Dictionary = Chain.fixture(engine)
	state["skill_ranks"] = ranks.duplicate()
	state["enemies"][1]["pos"] = BLOCKER
	state["enemies"][2]["pos"] = DISTANT
	state["player"]["pos"] = HERO
	return state

static func ranged(damage: int = 4) -> Dictionary:
	return {"type": "ranged", "_card_id": "chain_bolt", "range": 7, "damage": damage}

static func push() -> Dictionary:
	return {"type": "push", "range": 5, "amount": 1, "force_direction": Vector2i.RIGHT}

static func burst() -> Dictionary:
	return {"type": "detonate", "range": 5, "surface": "fire", "damage": 4, "spare_player": true}

static func place(state: Dictionary, tile: Vector2i, ground: String) -> void:
	Ground.place(state, tile, ground, {"actor_kind": "player"})

static func fire(engine: RefCounted, ranks: Dictionary) -> Dictionary:
	var state: Dictionary = board(engine, ranks)
	state["enemies"][0]["hp"] = 4
	place(state, TARGET, "fire")
	return state

static func ice(engine: RefCounted, ranks: Dictionary) -> Dictionary:
	var state: Dictionary = board(engine, ranks)
	state["enemies"][1]["pos"] = Vector2i(5, 3)
	place(state, TARGET, "ice")
	return state

static func lightning(engine: RefCounted, ranks: Dictionary) -> Dictionary:
	var state: Dictionary = board(engine, ranks)
	state["enemies"][1]["pos"] = Vector2i(4, 1)
	place(state, BLOCKER, "fire")
	place(state, Vector2i(6, 4), "rubble")
	place(state, DISTANT, "electrified")
	return state

static func enemy_air_trap(engine: RefCounted) -> Dictionary:
	var state: Dictionary = board(engine)
	var trap: Vector2i = TARGET + Vector2i.LEFT
	var start: Vector2i = trap + Vector2i.UP
	state["enemies"][0]["hp"] = 1
	state["enemies"][2]["pos"] = start
	state["grid"][BLOCKER.y][BLOCKER.x] = "wall"
	state["traps"] = [{"type": "trap", "pos": trap, "element": "air", "damage": 1, "armed": true}]
	var plan: Dictionary = {"action_index": 0, "movement_action_index": 0, "path": [start, trap], "committed": true}
	return engine._resolve_enemy_action(state, 2, {"type": "move_toward", "range": 1}, null, {}, engine._dictionary_values([]), plan)

static func set_scene(scene: Node, state: Dictionary) -> void:
	var run: Dictionary = scene.get("_run_state")
	run["mode"] = "combat"
	run["combat_state"] = state
	scene.set("_run_state", run)
	scene.set("_combat_state", state)
	scene.call("_mark_combat_preview_state_changed")
	scene.call("_reset_card_resolution")
