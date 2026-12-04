extends RefCounted

const Run = preload("res://scripts/run_engine.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Progression = preload("res://scripts/progression_store.gd")
const Dragons = preload("res://scripts/dragon_boss_library.gd")

const SCENES := ["early", "crowded", "dragon", "aim"]
const EARLY_SEED := 2
const EARLY_ROOM := Vector2i(1, 1)
const CROWDED_SEED := 4
const CROWDED_ROOM := Vector2i(-1, -2)
const DRAGON_SEED := 1
const DRAGON_ROOM := Vector2i(4, 0)
const AIM_CARD := "sidestep_slash"
const AIM_BOOTS := "skirmisher_boots"
const DRAGON_APPROACH := [
	Vector2i(1, -1), Vector2i(2, -2), Vector2i(0, 2), Vector2i(-2, -1),
	Vector2i(0, -2), Vector2i(3, -3), Vector2i(3, 1), Vector2i(-1, 3), Vector2i(-3, -1),
]
const CROWDED_APPROACH := [
	Vector2i(1, 0), Vector2i(-1, -1), Vector2i(2, 1), Vector2i(-1, 2), Vector2i(-2, 0),
]

static func make() -> Dictionary:
	var engine := Run.new()
	var early := engine.create_new_run(EARLY_SEED, Progression.default_data())
	var crowded := engine.create_new_run(CROWDED_SEED, Progression.default_data())
	# Use the equipment and deck APIs so the real seeded opening draw owns the hand.
	crowded["equipment_inventory"].append(AIM_BOOTS)
	crowded["collected_equipment"].append(AIM_BOOTS)
	crowded = engine.equip_equipment(crowded, AIM_BOOTS)
	var dragon := engine.create_new_run(DRAGON_SEED, Progression.default_data())
	var fights := {
		"early": _enter(engine, early, [], EARLY_ROOM),
		"crowded": _enter(engine, crowded, CROWDED_APPROACH, CROWDED_ROOM),
		"dragon": _enter(engine, dragon, DRAGON_APPROACH, DRAGON_ROOM),
	}
	fights["aim"] = fights["crowded"]
	return fights

static func _enter(engine: Run, state: Dictionary, approach: Array, destination: Vector2i) -> Dictionary:
	# Stage cleared route metadata. The final entrance and all encounter data
	# come from the production pre-battle transition and combat factory.
	for coord: Vector2i in approach:
		var room := Graph.room(state, state["current_room"])
		if not room.get("connections", []).any(func(link: Dictionary) -> bool: return link["coord"] == coord):
			push_error("fel83 fixture route is disconnected at %s" % coord)
			return {}
		var previous := Graph.room(state, coord)
		if previous["type"] == "mystery":
			previous["type"] = previous["mystery_type"]
		previous["cleared"] = true
		previous["visited"] = true
		state["current_room"] = coord
	if not approach.is_empty():
		state[Run.FIRST_COMBAT_WON_KEY] = true
		Graph.refresh_knowledge(state)
	var entry := engine.move_to_pre_battle(state, destination)
	if entry.get("mode") != Run.MODE_PRE_BATTLE:
		push_error("fel83 fixture could not enter pre-battle at %s" % destination)
		return {}
	return engine.begin_pre_battle_combat(entry)

static func floor_count(combat: Dictionary) -> int:
	var count := 0
	for row: Array in combat["grid"]:
		for tile: String in row:
			if tile in ["stone", "ember", "door"]:
				count += 1
	return count

static func verify(fights: Dictionary) -> bool:
	for name: String in SCENES:
		if fights[name].get("mode") != "combat":
			return false
	var early: Dictionary = fights["early"]["combat_state"]
	var crowded: Dictionary = fights["crowded"]["combat_state"]
	var dragon: Dictionary = fights["dragon"]["combat_state"]
	var first: Dictionary = Graph.room(fights["early"], EARLY_ROOM)
	return (
		early["room_type"] == "combat" and first["section_index"] == 0 and first["fight_number"] == 1
		and early["enemies"].size() in [2, 3]
		and crowded["room_type"] == "combat" and crowded["enemies"].size() == 5
		and floor_count(crowded) > floor_count(early)
		and AIM_CARD in crowded["deck"]["hand"]
		and dragon["room_type"] == "boss" and not Dragons.element_for_boss(dragon["boss_id"]).is_empty()
	)
