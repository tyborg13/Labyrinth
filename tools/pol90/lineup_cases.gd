extends RefCounted

const Tables = preload("res://scripts/encounter_tables.gd")
const Rooms = preload("res://scripts/room_generator.gd")
const Dragons = preload("res://scripts/dragon_boss_library.gd")
const Specials = preload("res://scripts/special_encounter_library.gd")
const Warband = preload("res://tools/warband_inspection.gd")
const FoeLayout = preload("res://scripts/pre_battle_foe_layout.gd")
const Store = preload("res://scripts/progression_store.gd")

const REGULAR_FOE_COUNT := 5
const REGULAR_FIXTURE_COORD := Vector2i(1, 1)
const REGULAR_SEED_SEARCH_LIMIT := 1024
const DRAGON_SEED := 16
const WARBAND_TIER := 3

static func noctyrax() -> Dictionary:
	return _dragon(Rooms.new(), Dragons.SHADOW_BOSS_ID, Dragons.FINAL_BOSS_SEQUENCE_INDEX)

static func stress(engine: RefCounted) -> Dictionary:
	var generator := Rooms.new()
	var fixtures: Dictionary = {}
	var selected: Dictionary = _widest_regular()
	for seed: int in range(1, REGULAR_SEED_SEARCH_LIMIT + 1):
		var layout: Dictionary = generator.generate_room(seed, selected["room"], Vector2i.UP)
		if enemy_types(layout) == selected["types"]:
			fixtures["five_foes"] = {"seed": seed, "layout": layout}
			break

	var widest: float = -1.0
	for biome: String in Specials.definition("warband")["variants"]:
		var room: Dictionary = Warband.room_spec(biome, WARBAND_TIER, REGULAR_FIXTURE_COORD)
		var layout: Dictionary = generator.generate_room(Warband.FIXTURE_SEED, room, Vector2i.UP)
		var roster: Array = enemy_types(layout)
		if roster.size() != REGULAR_FOE_COUNT: continue
		var score: float = _width_score(roster)
		if score <= widest: continue
		widest = score
		fixtures["five_foes_warband"] = {"seed": Warband.FIXTURE_SEED, "layout": layout}

	# Use actual Guardian rooms from the generated map so the escorts and
	# depth are provided by the normal encounter setup.
	var state: Dictionary = engine.create_new_run(DRAGON_SEED, Store.default_data())
	for room: Dictionary in state["rooms"].values():
		if str(room.get("type", "")) != "guardian": continue
		var key: String = "guardian_" + str(room["guardian_id"])
		if not fixtures.has(key):
			fixtures[key] = {"seed": DRAGON_SEED, "layout": generator.generate_room(DRAGON_SEED, room, Vector2i.UP)}
	var dragon_order: Array[String] = Dragons.elemental_boss_order(DRAGON_SEED)
	for id: String in dragon_order:
		fixtures["dragon_" + id] = _dragon(generator, id, dragon_order.find(id))
	return fixtures

static func _dragon(generator: RefCounted, id: String, sequence: int) -> Dictionary:
	var depth: int = (sequence + 1) * Dragons.DEPTHS_PER_SEQUENCE
	var room: Dictionary = Warband.room_spec(Dragons.element_for_boss(id), depth, REGULAR_FIXTURE_COORD)
	room["type"] = "boss"
	room["boss_id"] = id
	room.erase("special_type")
	room.erase("special_variant")
	return {"seed": DRAGON_SEED, "layout": generator.generate_room(DRAGON_SEED, room, Vector2i.UP)}

static func enemy_types(layout: Dictionary) -> Array:
	return (layout["enemies"] as Array).map(func(enemy: Dictionary) -> String: return str(enemy["type"]))

# Compare the source widths required at the production lineup's column ratios.
static func _width_score(types: Array) -> float:
	var large: int = 0
	var widest_cell: float = 0.0
	for id: String in types:
		var metrics: Dictionary = FoeLayout.metrics(id)
		var used: Rect2 = metrics["used"]
		var anchor: Vector2 = metrics["anchor"]
		var width: float = 2.0 * maxf(anchor.x - used.position.x, used.end.x - anchor.x) * float(metrics["art_scale"])
		var weight: int = 2 if metrics["large"] else 1
		if weight == 2: large += 1
		widest_cell = maxf(widest_cell, width / weight)
	var small: int = types.size() - large
	return widest_cell * ((small if types.size() <= 3 else ceili(small / 2.0)) + 2 * large)

static func _widest_regular() -> Dictionary:
	var table: Dictionary = Tables.load()
	var elements: Array = table["element_regulars"].keys()
	elements.append("none")
	var selected: Dictionary = {}
	var best: float = -1.0
	for tier: int in [2, 3]:
		var fight: int = 4 if tier == 2 else 5
		for biome: String in Tables.BIOMES:
			var biome_groups: Array = (table["biome_groups"][biome] as Array).map(func(group: Dictionary) -> Array: return group["units"])
			for element: String in elements:
				var element_group: Array = table["element_regulars"].get(element, [])
				var groups: Dictionary = {Tables.ELEMENT_TOKEN: [element_group] if not element_group.is_empty() else [], Tables.BIOME_TOKEN: biome_groups}
				for entry: Dictionary in table["tiers"][str(tier)]:
					for roster: Array in _legal_rosters(entry["units"], groups):
						var score: float = _width_score(roster)
						if score <= best: continue
						best = score
						var room: Dictionary = Warband.room_spec(biome, tier, REGULAR_FIXTURE_COORD)
						room.merge({"type": "combat", "element": element, "encounter_biome": biome, "fight_number": fight}, true)
						room.erase("special_type")
						room.erase("special_variant")
						selected = {"room": room, "types": roster}
	return selected

static func _legal_rosters(units: Array, groups: Dictionary) -> Array:
	var expanded: Array = [{"types": [], "tokens": []}]
	for id: String in units:
		var token: bool = groups.has(id)
		var options: Array = groups[id] if token else [[id]]
		var next: Array = []
		for partial: Dictionary in expanded:
			for option: Array in options:
				var types: Array = partial["types"] + option
				var tokens: Array = partial["tokens"].duplicate()
				for _unit: String in option: tokens.append(token)
				if tokens.count(true) <= REGULAR_FOE_COUNT:
					next.append({"types": types, "tokens": tokens})
		expanded = next
	var results: Array = []
	for candidate: Dictionary in expanded:
		var types: Array = candidate["types"]
		for index: int in range(types.size() - 1, -1, -1):
			if types.size() <= REGULAR_FOE_COUNT: break
			if not candidate["tokens"][index]: types.remove_at(index)
		if types.size() == REGULAR_FOE_COUNT: results.append(types)
	return results
