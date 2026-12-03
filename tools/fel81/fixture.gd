extends RefCounted
## Proof-only staging inside a generated ordinary first fight.

const Run = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const SEED := 1
const HERO := Vector2i(3, 5)
const ENEMY := Vector2i(4, 3)
const FAR := Vector2i(3, 6)
const CASES := [
	{"card": "sidestep_slash", "near": Vector2i(4, 4)},
	{"card": "shield_charge", "near": Vector2i(4, 4)},
	{"card": "gust_step", "near": Vector2i(4, 5)},
]
const COMPANION_CARDS := ["couched_lance", "guarded_step", "quick_stab", "waning_pulse"]


static func profile() -> Dictionary:
	return Tutorial.complete_tutorial(Store.default_data())


static func ordinary_fight() -> Dictionary:
	var engine := Run.new()
	var run: Dictionary = engine.create_new_run(SEED, profile())
	for room: Vector2i in engine.available_moves(run):
		if engine.room_metadata(run, room).get("type") != "combat": continue
		var fight: Dictionary = engine.move_to_room(run, room)
		if fight.get("mode") == "combat": return _stage(fight)
	return {}


static func _stage(run: Dictionary) -> Dictionary:
	var state: Dictionary = run["combat_state"]
	if state["enemies"].is_empty(): return {}
	var enemy: Dictionary = state["enemies"][0]
	var enemies: Array[Dictionary] = [enemy]
	state["enemies"] = enemies
	# Isolate targeting on the generated floor from trap and prop targets.
	for key: String in ["terrain", "traps"]:
		(state[key] as Array).clear()
	state["player"]["pos"] = HERO
	enemy["pos"] = ENEMY
	return run


static func with_hand(base: Dictionary, card: String) -> Dictionary:
	var run: Dictionary = base.duplicate(true)
	var hand: Array[String] = [card]
	hand.append_array(COMPANION_CARDS)
	var discard: Array[String] = []
	var deck: Dictionary = run["combat_state"]["deck"]
	deck["hand"] = hand
	deck["discard"] = discard
	return run
