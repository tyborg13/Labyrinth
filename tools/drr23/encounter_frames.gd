extends SceneTree
## Enumerate authored encounter rosters and measure their production board fit.
## Random maps can repeat these rosters with different props and entry doors.

const Board = preload("res://scripts/combat_board_view.gd")
const Framing = preload("res://scripts/board_framing.gd")
const Rooms = preload("res://scripts/room_generator.gd")
const Tables = preload("res://scripts/encounter_tables.gd")
const Special = preload("res://scripts/special_encounter_library.gd")
const Dragon = preload("res://scripts/dragon_boss_library.gd")
const Guardian = preload("res://scripts/guardian_library.gd")
const SEED := 7262026
const SIZE := Vector2(1920, 1080)
const STANDARD_FIT := Rect2(36, 62, 1848, 676)
const BOSS_FIT := Rect2(36, 156, 1848, 582)
const LEGACY_CAP := 7

var _cases: Dictionary = {}

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Supply a framing receipt path.")
		quit(1)
		return
	var generator := Rooms.new()
	var table: Dictionary = Tables.load()
	var elements: Array[String]
	elements.assign(table["element_regulars"].keys())
	elements.append("none")
	_regular_rosters(table, elements)
	for tier: int in range(1, 4):
		for element: String in elements:
			var pool: Array = generator._base_encounter_enemy_type_pool(tier)
			generator._add_element_locked_enemy_type_pools(pool, tier, element)
			for index: int in range(pool.size()):
				_add("legacy/%d/%s/%d" % [tier, element, index], pool[index])
	if not _special_rosters():
		quit(1)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for boss: String in Dragon.BOSS_ELEMENTS:
		_add("boss/" + boss, generator._encounter_enemy_types("boss", 3, rng, Dragon.element_for_boss(boss), boss))
		_add("guardian/" + str(Guardian.for_boss(boss)["id"]), Guardian.enemy_types(boss))
	var board := Board.new()
	board.size = SIZE
	var standard_grid: Array = generator._base_grid(rng)
	generator._apply_template(standard_grid, rng)
	var boss_grid: Array = generator._base_grid(rng)
	generator._apply_boss_layout(boss_grid)
	var receipt: Dictionary = {}
	var cached: Dictionary = {}
	for key: String in _cases:
		var types: Array = _cases[key]
		var boss_room: bool = key.begins_with("boss/")
		var signature: String = JSON.stringify([boss_room, types])
		if not cached.has(signature):
			var grid: Array = boss_grid if boss_room else standard_grid
			cached[signature] = _measure(board, signature, grid, types, boss_room)
		receipt[key] = cached[signature]
	board.free()
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		push_error("Could not write framing receipt.")
		quit(1)
		return
	file.store_string(JSON.stringify(receipt, "\t", true, true))
	file.close()
	print("DRR23 FRAME SAMPLES encounters=%d distinct_fit_inputs=%d" % [receipt.size(), cached.size()])
	quit()

func _regular_rosters(table: Dictionary, elements: Array[String]) -> void:
	var fight_caps: Dictionary = table["rules"]["fight_max_units"]
	for tier_key: String in table["tiers"]:
		var tier: int = int(tier_key)
		var caps: Array[int]
		caps.append(LEGACY_CAP)
		for k: int in range(1, fight_caps.size() + 1):
			if tier > Tables.fight_number_tier(k):
				continue
			var cap: int = Tables.unit_cap(tier, k, table)
			if not caps.has(cap):
				caps.append(cap)
		for entry: Dictionary in table["tiers"][tier_key]:
			for element: String in elements:
				if not Tables.supports_element(entry, element):
					continue
				for biome: String in table["biome_groups"]:
					for units: Dictionary in _expanded(entry["units"], table, element, biome):
						for cap: int in caps:
							var roster: Array = _trim(units, cap)
							if not roster.is_empty():
								_add("regular/" + entry["id"], roster, true)

func _expanded(tokens: Array, table: Dictionary, element: String, biome: String) -> Array[Dictionary]:
	var rows: Array[Dictionary]
	rows.append({"units": [], "tokens": []})
	for token: String in tokens:
		var choices: Array = [[token]]
		var grouped: bool = token == Tables.BIOME_TOKEN or token == Tables.ELEMENT_TOKEN
		if token == Tables.ELEMENT_TOKEN:
			choices = [table["element_regulars"][element]]
		elif token == Tables.BIOME_TOKEN:
			choices = []
			for group: Dictionary in table["biome_groups"][biome]:
				choices.append(group["units"])
		var next: Array[Dictionary]
		for row: Dictionary in rows:
			for group: Array in choices:
				var units: Array = row["units"] + group
				var protected: Array = row["tokens"].duplicate()
				for index: int in group.size():
					protected.append(grouped)
				next.append({"units": units, "tokens": protected})
		rows = next
	return rows

func _trim(expansion: Dictionary, cap: int) -> Array:
	var roster: Array = expansion["units"].duplicate()
	for index: int in range(roster.size() - 1, -1, -1):
		if roster.size() <= cap:
			break
		if not bool(expansion["tokens"][index]):
			roster.remove_at(index)
	return roster if roster.size() <= cap else []

func _special_rosters() -> bool:
	for type: String in Special.enabled_types():
		var definition: Dictionary = Special.definition(type)
		if type == "ember_hoarder":
			for tier: int in range(1, 4):
				_add(type + "/" + str(tier), preload("res://scripts/hoarder_room_rules.gd").roster(tier))
			continue
		if type not in ["warband", "umbral_snare", "last_light"]:
			push_error("No roster loader for enabled special: " + type)
			return false
		for variant: String in definition["variants"]:
			var room := {"special_variant": variant}
			var key: String = type + "/" + variant
			match type:
				"warband":
					for tier: int in range(1, 4):
						_add(key + "/" + str(tier), preload("res://scripts/warband_room_rules.gd").roster(room, tier))
				"umbral_snare":
					var snare = preload("res://scripts/snare_room_rules.gd")
					for exits: int in range(1, 5):
						_add(key + "/" + str(exits), snare.roster(room, exits))
				"last_light":
					_add(key, preload("res://scripts/last_light_rules.gd").roster(room))
	return true

func _add(key: String, roster: Array, distinguish_roster: bool = false) -> void:
	var enemies: Array[Dictionary]
	for type: String in roster:
		enemies.append({"type": type})
	var types: Array[String] = Framing.possible_enemy_types({"enemies": enemies})
	if distinguish_roster:
		var members: Array = roster.duplicate()
		members.sort()
		key += "/" + ",".join(members)
	_cases[key] = types

func _measure(board: Control, signature: String, grid: Array, types: Array, boss_room: bool) -> Dictionary:
	board.set("combat_state", {"grid": grid})
	board.set("presentation", {"board_framing_mode": "combat", "board_encounter_types": types,
		"board_fit_rect": BOSS_FIT if boss_room else STANDARD_FIT})
	board.set("_navigation_content_signature", signature)
	board.call("_invalidate_board_layout_cache")
	var width: float = board.call("_tile_width")
	var origin: Vector2 = board.call("_board_origin")
	var projection: Array = []
	for tile: Vector2i in board.call("_tiles_in_draw_order", grid):
		var point: Vector2 = board.call("_tile_center", tile)
		projection.append([tile.x, tile.y, point.x, point.y])
	return {"width": width, "origin": [origin.x, origin.y], "projection": projection, "types": types}
