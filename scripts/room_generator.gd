extends RefCounted
class_name RoomGenerator

const Length = preload("res://scripts/descent_length_rules.gd")
const Difficulty = preload("res://scripts/difficulty_tier_rules.gd")
const TypedArrays = preload("res://scripts/typed_arrays.gd")
const Specials = preload("res://scripts/special_encounter_library.gd")
const SnareRooms = preload("res://scripts/snare_room_rules.gd")
const WarbandRooms = preload("res://scripts/warband_room_rules.gd")
const LastLightRooms = preload("res://scripts/last_light_rules.gd")

const DepthRules = preload("res://scripts/depth_rules.gd")
const ElementData = preload("res://scripts/element_data.gd")
const DragonBossLibrary = preload("res://scripts/dragon_boss_library.gd")
const GameData = preload("res://scripts/game_data.gd")
const PathUtils = preload("res://scripts/path_utils.gd")
const EncounterTables = preload("res://scripts/encounter_tables.gd")
const CombatObjectiveRules = preload("res://scripts/combat_objective_rules.gd")

const ROOM_WIDTH: int = 9
const ROOM_HEIGHT: int = 9
const DEPTHS_PER_SEQUENCE: int = 4
const OMEN_ROSTER_SEED_SALT: int = 1901
const ENEMY_SPAWN_SAFE_RADIUS: int = 2
const ENEMY_SPAWN_PICK_WINDOW: int = 6
const ENEMY_HP_SCALE_PER_SEQUENCE: float = 0.08
const ENEMY_HP_FLAT_BONUS_PER_SEQUENCE: int = 0
const ENEMY_HP_SCALE_DEPTH_ONE: float = 0.85
const ENEMY_HP_SCALE_DEPTH_THREE: float = 1.12
const ITEM_ZERO_CHANCE_PERCENT: int = 15
const ITEM_TWO_CHANCE_PERCENT: int = 20
const PICKUP_SPACING_TILES: int = 5
const TERRAIN_HP: int = 3
const TERRAIN_TARGET_COUNT_MIN: int = 5
const TERRAIN_TARGET_COUNT_MAX: int = 7
# Boss-depth traps stay below first-boss wisp HP while still beating weak ranged pokes.
const TRAP_DAMAGE_BY_ENCOUNTER_DEPTH: Array[int] = Array([6, 7, 8, 5], TYPE_INT, "", null)
const TRAP_DAMAGE_BONUS_BY_SEQUENCE: Array[int] = Array([0, 1, 1, 2, 2, 3], TYPE_INT, "", null)

const TILE_STONE: String = "stone"
const TILE_EMBER: String = "ember"
const TILE_WALL: String = "wall"
const TILE_PILLAR: String = "pillar"
const TILE_DOOR: String = "door"

const ENTRANCE_BY_TRAVEL_DIR := {
	Vector2i(0, -1): Vector2i(4, 7),
	Vector2i(1, 0): Vector2i(1, 4),
	Vector2i(0, 1): Vector2i(4, 1),
	Vector2i(-1, 0): Vector2i(7, 4),
	Vector2i.ZERO: Vector2i(4, 7)
}

const DOOR_BY_DIRECTION := {
	Vector2i(0, -1): Vector2i(4, 0),
	Vector2i(1, 0): Vector2i(8, 4),
	Vector2i(0, 1): Vector2i(4, 8),
	Vector2i(-1, 0): Vector2i(0, 4)
}

const TEMPLATE_LIBRARY: Array = [
	[
		{"tile": TILE_PILLAR, "cells": [Vector2i(2, 2), Vector2i(6, 2), Vector2i(2, 6), Vector2i(6, 6)]}
	],
	[
		{"tile": TILE_WALL, "cells": [Vector2i(3, 2), Vector2i(3, 3), Vector2i(5, 5), Vector2i(5, 6)]},
		{"tile": TILE_PILLAR, "cells": [Vector2i(6, 3), Vector2i(2, 5)]}
	],
	[
		{"tile": TILE_WALL, "cells": [Vector2i(2, 4), Vector2i(3, 4), Vector2i(5, 4), Vector2i(6, 4)]}
	],
	[
		{"tile": TILE_PILLAR, "cells": [Vector2i(4, 2), Vector2i(2, 4), Vector2i(6, 4), Vector2i(4, 6)]}
	],
	[
		{"tile": TILE_WALL, "cells": [Vector2i(2, 3), Vector2i(3, 3), Vector2i(5, 5), Vector2i(6, 5)]},
		{"tile": TILE_PILLAR, "cells": [Vector2i(5, 2), Vector2i(3, 6)]}
	],
	[
		{"tile": TILE_WALL, "cells": [Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 5), Vector2i(4, 6)]},
		{"tile": TILE_PILLAR, "cells": [Vector2i(2, 4), Vector2i(6, 4)]}
	]
]

const ROOM_NAME_PREFIXES: Array[String] = Array([
	"Quiet",
	"Bleak",
	"Shuttered",
	"Fevered",
	"Crooked",
	"Hollow",
	"Sooted",
	"Sealed"
], TYPE_STRING, "", null)

const ROOM_NAME_SUFFIXES: Array[String] = Array([
	"Vault",
	"Gallery",
	"Antechamber",
	"Spine",
	"Passage",
	"Sanctum",
	"Hall",
	"Grotto"
], TYPE_STRING, "", null)

func generate_room(run_seed: int, room: Dictionary, travel_dir: Vector2i) -> Dictionary:
	var depth: int = int(room.get("depth", 1))
	var encounter_depth: int = _encounter_depth_for_global_depth(depth)
	var room_type: String = str(room.get("type", "combat"))
	var room_element: String = str(room.get("element", "none"))
	var coord: Vector2i = room.get("coord", Vector2i.ZERO)
	var npc_specs: Array = room.get("npcs", [])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = _room_seed(run_seed, coord, 101)

	var grid: Array = _base_grid(rng)
	var entrance_tile: Vector2i = ENTRANCE_BY_TRAVEL_DIR.get(travel_dir, ENTRANCE_BY_TRAVEL_DIR[Vector2i.ZERO])
	_apply_available_doors(grid, room)
	if room_type == "campfire" or room_type == "treasure" or room_type == "scavenger" or room_type == "graftwright":
		_apply_corner_pillar_layout(grid)
	elif room_type == "boss":
		_apply_boss_layout(grid)
	else:
		_apply_template(grid, rng)
	var moss: Dictionary = _generate_moss_overlays(grid, run_seed, coord, room_type)

	var player_start: Vector2i = entrance_tile
	var boss_id: String = str(room.get("boss_id", ""))
	var objective: Dictionary = CombatObjectiveRules.build_for_room(run_seed, room, travel_dir)
	var encounter: Dictionary = {}
	var snare: bool = SnareRooms.is_room(room)
	var warband: bool = Specials.is_warband(room)
	var last_light: bool = LastLightRooms.is_room(room)
	var hoarder: bool = preload("res://scripts/hoarder_room_rules.gd").is_room(room)
	var table_encounter: bool = _uses_encounter_tables(room)
	var enemy_types: Array = []
	if table_encounter:
		var tier: int = clampi(encounter_depth, 1, 3)
		if not _uses_legacy_encounter_picker(room):
			tier = mini(tier, EncounterTables.fight_number_tier(int(room["fight_number"])))
		encounter = _section_encounter(room, tier, rng)
		if not encounter.is_empty(): encounter["tier"] = tier
		# Invalid table loads and unavailable entries must take the complete legacy
		# path, including placement. An empty combat is never a valid fallback.
		table_encounter = not (encounter.get("units", []) as Array).is_empty()
		if table_encounter: enemy_types = encounter["units"]
	if snare:
		enemy_types = SnareRooms.roster(room, objective["exits"].size())
	elif warband:
		enemy_types = WarbandRooms.roster(room, clampi(encounter_depth, 1, 3))
	elif last_light:
		enemy_types = LastLightRooms.roster(room)
	elif hoarder:
		enemy_types = preload("res://scripts/hoarder_room_rules.gd").roster(clampi(encounter_depth, 1, 3))
	elif not table_encounter and npc_specs.is_empty():
		enemy_types = _encounter_enemy_types(room_type, encounter_depth, rng, room_element, boss_id)
	if not warband and not snare and not last_light:
		enemy_types = _objective_adjusted_enemy_types(enemy_types, objective, encounter_depth, rng)
	if str(objective.get("type", "")) == CombatObjectiveRules.SURVIVE:
		objective["reinforcement_pool"] = _unique_enemy_types(enemy_types)
	objective["initial_enemy_count"] = enemy_types.size()
	var objective_exit_tiles: Array[Vector2i] = CombatObjectiveRules.exit_target_tiles(objective)
	var braziers: Array[Vector2i] = TypedArrays.vector2i(_last_light_braziers(grid, room, player_start, rng) if last_light else _empty_tiles())
	if last_light: moss = _generate_moss_overlays(grid, run_seed, coord, room_type)
	var placement_grid: Array = _grid_without_tiles(grid, braziers) if last_light else grid
	var enemy_positions: Array[Vector2i] = TypedArrays.vector2i(_pick_boss_enemy_positions(enemy_types) if room_type == "boss" else _pick_enemy_positions(placement_grid, player_start, enemy_types.size(), rng, objective_exit_tiles, table_encounter))
	if warband or hoarder:
		for attempt: int in range(WarbandRooms.MAX_PLACEMENT_ATTEMPTS):
			enemy_positions = WarbandRooms.positions(grid, player_start, enemy_types.size(), ENEMY_SPAWN_SAFE_RADIUS, rng, enemy_types[0] == "storm_capacitor")
			if enemy_positions.size() == enemy_types.size(): break
			# Retry the existing room template with the same seeded RNG.
			grid = _base_grid(rng)
			_apply_available_doors(grid, room)
			_apply_template(grid, rng)
		if enemy_positions.size() != enemy_types.size():
			enemy_positions = WarbandRooms.fallback_positions(grid, player_start, enemy_types.size(), ENEMY_SPAWN_SAFE_RADIUS, enemy_types[0] == "storm_capacitor")
		if enemy_positions.size() != enemy_types.size():
			# The deterministic fallback retains this room's floor and doors,
			# clearing interior template blockers before exhaustive placement.
			for y: int in range(1, ROOM_HEIGHT - 1):
				for x: int in range(1, ROOM_WIDTH - 1): grid[y][x] = TILE_STONE
			enemy_positions = WarbandRooms.fallback_positions(grid, player_start, enemy_types.size(), ENEMY_SPAWN_SAFE_RADIUS, enemy_types[0] == "storm_capacitor")
		assert(enemy_positions.size() == enemy_types.size(), "No legal Warband formation")
		moss = _generate_moss_overlays(grid, run_seed, coord, room_type)
	if snare:
		var formation: Dictionary = {}
		for attempt: int in range(SnareRooms.MAX_PLACEMENT_ATTEMPTS):
			formation = _snare_formation(grid, player_start, objective)
			if not formation.is_empty(): break
			grid = _base_grid(rng)
			_apply_available_doors(grid, room)
			_apply_template(grid, rng)
		if formation.is_empty():
			for y: int in range(1, ROOM_HEIGHT - 1):
				for x: int in range(1, ROOM_WIDTH - 1): grid[y][x] = TILE_STONE
			formation = _snare_formation(grid, player_start, objective)
		assert(not formation.is_empty(), "No legal Snare formation")
		enemy_positions = TypedArrays.vector2i(formation["positions"])
		objective["exits"] = formation["exits"]
		moss = _generate_moss_overlays(grid, run_seed, coord, room_type)
	if table_encounter: assert(enemy_positions.size() == enemy_types.size(), "Section encounter placement lost units")
	var enemies: Array[Dictionary]
	for index: int in range(enemy_types.size()):
		var enemy_type: String = str(enemy_types[index])
		var enemy_max_hp: int = _scaled_enemy_max_hp(enemy_type, depth, Length.revision(room))
		var enemy: Dictionary = {
			"id": index + 1,
			"type": enemy_type,
			"element": room_element,
			"pos": enemy_positions[index],
			"hp": enemy_max_hp,
			"max_hp": enemy_max_hp,
			"block": 0,
			"stoneskin": 0
		}
		var footprint: Array = GameData.enemy_def(enemy_type).get("footprint", [])
		if footprint.size() >= 2:
			enemy["footprint"] = Vector2i(int(footprint[0]), int(footprint[1]))
		enemies.append(enemy)
	_apply_leader_objective(enemies, objective)

	var occupied: Dictionary = {player_start: true}
	for enemy: Dictionary in enemies:
		for tile: Vector2i in _enemy_footprint_tiles(enemy):
			occupied[tile] = true
	for tile: Vector2i in braziers: occupied[tile] = true
	var npcs: Array[Dictionary] = _build_room_npcs(grid, player_start, npc_specs, rng, occupied)
	for npc: Dictionary in npcs:
		occupied[npc.get("pos", Vector2i(-1, -1))] = true
	var traps: Array[Dictionary] = _generate_traps(grid, room_type, room_element, encounter_depth, Length.dial_index(_depth_sequence_index(depth), Length.revision(room)), player_start, rng, occupied)
	for trap: Dictionary in traps:
		occupied[trap.get("pos", Vector2i(-1, -1))] = true
	var loot: Array[Dictionary] = _generate_loot(grid, room, rng, occupied)
	for loot_entry: Dictionary in loot:
		occupied[loot_entry.get("pos", Vector2i(-1, -1))] = true
	if snare:
		for exit: Dictionary in objective["exits"]:
			for tile: Vector2i in PathUtils.find_path(grid, player_start, exit["target_tile"]): occupied[tile] = true
	var terrain: Array[Dictionary] = _generate_terrain(grid, room_type, player_start, rng, occupied, objective)

	var layout: Dictionary = {
		"name": _room_name(coord, room_type, rng, boss_id),
		"coord": coord,
		"depth": depth,
		"type": room_type,
		"element": room_element,
		"boss_id": boss_id,
		"grid": grid,
		"moss": moss,
		"player_start": player_start,
		"npcs": npcs,
		"enemies": enemies,
		"traps": traps,
		"loot": loot,
		"terrain": terrain,
		"objective": objective,
		"theme": TILE_STONE
	}
	if Length.revision(room) >= Length.FOUR_SECTION_REVISION:
		layout[Length.REVISION_KEY] = Length.revision(room)
	if warband:
		layout["special_type"] = "warband"
		layout["special_variant"] = room["special_variant"]
		assert(WarbandRooms.validate(layout, ENEMY_SPAWN_SAFE_RADIUS), "Illegal Warband placement")
	if hoarder: preload("res://scripts/hoarder_room_rules.gd").mark_layout(layout, ENEMY_SPAWN_SAFE_RADIUS)
	if table_encounter:
		layout["encounter_id"] = encounter["id"]
		if not _uses_legacy_encounter_picker(room): layout["encounter_tier"] = encounter["tier"]
		layout["biome"] = room["encounter_biome"]
	if room_type == "boss": DragonBossLibrary.configure_layout(layout)
	if room_type == "guardian":
		preload("res://scripts/guardian_library.gd").configure_layout(layout)
		if room_element == "air":
			for tile: Vector2i in [Vector2i(3,5), Vector2i(5,4)]:
				layout["traps"].append(_trap_for_tile(preload("res://scripts/guardian_library.gd").oriented_tile(layout,tile),"air",encounter_depth,Length.dial_index(_depth_sequence_index(depth), Length.revision(room))))
		preload("res://scripts/guardian_library.gd").stage_loot(layout)
	if not snare: _add_omen_enemies(layout, room, run_seed)
	_apply_umbra_depth(layout, room)
	if hoarder: preload("res://scripts/hoarder_room_rules.gd").configure(layout)
	if snare: SnareRooms.configure(layout, clampi(encounter_depth, 1, 3))
	if last_light: LastLightRooms.configure(layout, braziers)
	if table_encounter and int(encounter.get("trimmed_enemies", 0)) > 0: layout["encounter_trimmed_enemies"] = int(encounter["trimmed_enemies"])
	if room.has("difficulty_stats"):
		layout["difficulty_stats"] = (room["difficulty_stats"] as Dictionary).duplicate(true)
		layout["difficulty_tier"] = str(room.get("difficulty_tier", ""))
	_finalize_difficulty(layout)
	return layout

# This final boundary also lets legacy golden fixtures retain their original
# layout pin while exercising the new cap on the returned production layout.
func _finalize_difficulty(layout: Dictionary) -> void:
	Difficulty.finalize(layout)

# Retry the room's own template with the same seeded RNG, as Warband and Snare
# formations do; the last resort keeps floor and doors but clears blockers.
func _last_light_braziers(grid: Array, room: Dictionary, player_start: Vector2i, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var count: int = int(LastLightRooms.definition()["braziers"]["count"])
	var tiles: Array[Vector2i] = LastLightRooms.brazier_tiles(grid, player_start)
	var attempt: int = 0
	while tiles.size() != count and attempt < LastLightRooms.MAX_PLACEMENT_ATTEMPTS:
		_replace_grid(grid, _base_grid(rng))
		_apply_available_doors(grid, room)
		_apply_template(grid, rng)
		tiles = LastLightRooms.brazier_tiles(grid, player_start)
		attempt += 1
	if tiles.size() != count:
		for y: int in range(1, ROOM_HEIGHT - 1):
			for x: int in range(1, ROOM_WIDTH - 1): grid[y][x] = TILE_STONE
		tiles = LastLightRooms.brazier_tiles(grid, player_start)
	assert(tiles.size() == count, "No legal Last Light brazier placement")
	return tiles

func _replace_grid(grid: Array, source: Array) -> void:
	for y: int in range(grid.size()): grid[y] = source[y]

func _grid_without_tiles(grid: Array, tiles: Array[Vector2i]) -> Array:
	var result: Array = grid.duplicate(true)
	for tile: Vector2i in tiles: result[tile.y][tile.x] = TILE_PILLAR
	return result

func _empty_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i]
	return tiles

func _snare_formation(grid: Array, entry: Vector2i, objective: Dictionary) -> Dictionary:
	return SnareRooms.formation(grid, entry, objective)

func _apply_umbra_depth(layout: Dictionary, room: Dictionary) -> void:
	if not DepthRules.active(room): return
	DepthRules.copy_modifiers(room, layout)
	layout["section_index"] = int(room.get("section_index", (maxi(1, int(room.get("depth", 1))) - 1) / DEPTHS_PER_SEQUENCE))
	if str(layout.get("type", "")) == "guardian":
		_add_depth_guardian_helpers(layout, room)
	for enemy: Dictionary in layout["enemies"]:
		enemy["max_hp"] = DepthRules.enemy_hp(room, enemy, int(enemy["max_hp"]))
		enemy["hp"] = enemy["max_hp"]

func _add_depth_guardian_helpers(layout: Dictionary, room: Dictionary) -> void:
	var count: int = DepthRules.amount(room, "guardian_extra_helper")
	if count <= 0: return
	var type: String = DepthRules.extra_helper_type(str(layout.get("guardian_id", "")))
	if type.is_empty(): return
	var occupied: Dictionary = {layout["player_start"]: true}
	for list: String in ["enemies", "traps", "loot", "terrain", "npcs", "guardian_braziers"]:
		for entry: Dictionary in layout.get(list, []):
			for tile: Vector2i in _enemy_footprint_tiles(entry): occupied[tile] = true
	for tile: Vector2i in CombatObjectiveRules.exit_target_tiles(layout.get("objective", {})): occupied[tile] = true
	for tile: Vector2i in _floor_tiles(layout["grid"]):
		if count <= 0: break
		if occupied.has(tile) or PathUtils.manhattan(tile, layout["player_start"]) <= ENEMY_SPAWN_SAFE_RADIUS: continue
		var hp: int = _scaled_enemy_max_hp(type, int(layout["depth"]), Length.revision(layout))
		layout["enemies"].append({"id": (layout["enemies"] as Array).size() + 1, "type": type, "element": layout["element"], "pos": tile, "hp": hp, "max_hp": hp, "block": 0, "stoneskin": 0, "guardian_helper": true, "summoned": type in ["lightning_wisp", "wick_shade"], "reward_embers": 0})
		layout["objective"]["initial_enemy_count"] = int(layout["objective"].get("initial_enemy_count", 0)) + 1
		occupied[tile] = true
		count -= 1

func _uses_encounter_tables(room: Dictionary) -> bool:
	return int(room.get("section_map_layout_revision", 0)) >= 4 and room.has("section_index") and str(room.get("type", "")) == "combat" and (room.get("npcs", []) as Array).is_empty() and not bool(room.get("encounter_tables_exempt", false))

# Missing k identifies direct/tool calls and pre-change rooms. Preserve their
# original depth tier, weighted expansion/RNG and complete layout key shape.
func _uses_legacy_encounter_picker(room: Dictionary) -> bool:
	return not room.has("fight_number") or bool(room.get("encounter_legacy", false))

func _section_encounter(room: Dictionary, tier: int, rng: RandomNumberGenerator) -> Dictionary:
	return EncounterTables.pick(tier, str(room.get("element", ElementData.NONE)), str(room["encounter_biome"]), room.get("encounter_history", []), rng, _uses_legacy_encounter_picker(room), int(room.get("fight_number", 0)))

func _add_omen_enemies(layout: Dictionary, room: Dictionary, run_seed: int) -> void:
	var count: int = int(room.get("omen_extra_enemies", 0))
	if count <= 0 or str(room.get("type", "")) != "combat": return
	var before_count: int = (layout["enemies"] as Array).size()
	var rng := RandomNumberGenerator.new()
	rng.seed = _room_seed(run_seed, room.get("coord", Vector2i.ZERO), OMEN_ROSTER_SEED_SALT)
	var depth: int = int(room.get("depth", 1))
	var groups: Array = _base_encounter_enemy_type_pool(_encounter_depth_for_global_depth(depth))
	_add_element_locked_enemy_type_pools(groups, _encounter_depth_for_global_depth(depth), str(room.get("element", "none")))
	var pool: Array[String]
	for group: Array in groups:
		for type: String in group: pool.append(type)
	var occupied: Dictionary = {layout["player_start"]: true}
	for key: String in ["enemies", "traps", "loot", "terrain", "npcs"]:
		for entry: Dictionary in layout.get(key, []):
			for tile: Vector2i in _enemy_footprint_tiles(entry): occupied[tile] = true
	for tile: Vector2i in CombatObjectiveRules.exit_target_tiles(layout.get("objective", {})): occupied[tile] = true
	var free: Array[Vector2i]
	for tile: Vector2i in _floor_tiles(layout["grid"]):
		if not occupied.has(tile) and PathUtils.manhattan(tile, layout["player_start"]) > ENEMY_SPAWN_SAFE_RADIUS: free.append(tile)
	for _index: int in range(count):
		if Difficulty.starter_count(layout) >= Difficulty.MAX_STARTERS or free.is_empty():
			layout["omen_enemy_hp_compensations"] = int(layout.get("omen_enemy_hp_compensations", 0)) + 1
			continue
		if pool.is_empty(): break
		var type: String = pool[rng.randi_range(0, pool.size() - 1)]
		var pos: Vector2i = free.pop_at(rng.randi_range(0, free.size() - 1))
		var hp: int = _scaled_enemy_max_hp(type, depth, Length.revision(room))
		layout["enemies"].append({"id": (layout["enemies"] as Array).size() + 1, "type": type, "element": room.get("element", "none"), "pos": pos, "hp": hp, "max_hp": hp, "block": 0, "stoneskin": 0})
		layout["objective"]["initial_enemy_count"] = int(layout["objective"].get("initial_enemy_count", 0)) + 1
	var added: int = (layout["enemies"] as Array).size() - before_count
	if added > 0: layout["omen_extra_enemies_added"] = added

func _base_grid(rng: RandomNumberGenerator) -> Array:
	# Preserve the old theme roll so later room RNG stays aligned.
	rng.randf()
	var grid: Array = []
	for y: int in range(ROOM_HEIGHT):
		var row: Array[String]
		for x: int in range(ROOM_WIDTH):
			var tile_id: String = TILE_STONE
			if x == 0 or y == 0 or x == ROOM_WIDTH - 1 or y == ROOM_HEIGHT - 1:
				tile_id = TILE_WALL
			row.append(tile_id)
		grid.append(row)
	return grid

func _apply_available_doors(grid: Array, room: Dictionary) -> void:
	for connection_var: Variant in room.get("connections", []):
		if typeof(connection_var) != TYPE_DICTIONARY:
			continue
		var connection: Dictionary = connection_var
		var door_dir: Vector2i = connection.get("door_dir", Vector2i.ZERO)
		var door_tile: Vector2i = DOOR_BY_DIRECTION.get(door_dir, Vector2i(-1, -1))
		if door_tile.x < 0:
			continue
		grid[door_tile.y][door_tile.x] = TILE_DOOR

func _apply_template(grid: Array, rng: RandomNumberGenerator) -> void:
	var protected_tiles: Dictionary = {}
	for entry_tile: Vector2i in ENTRANCE_BY_TRAVEL_DIR.values():
		protected_tiles[entry_tile] = true
	var template_index: int = rng.randi_range(0, TEMPLATE_LIBRARY.size() - 1)
	var rotation_steps: int = rng.randi_range(0, 3)
	var mirrored: bool = rng.randf() < 0.5
	var template: Array = TEMPLATE_LIBRARY[template_index]
	for element: Dictionary in template:
		var tile_id: String = str(element.get("tile", TILE_PILLAR))
		if tile_id == TILE_WALL:
			tile_id = TILE_PILLAR
		for cell_var: Variant in element.get("cells", []):
			if typeof(cell_var) != TYPE_VECTOR2I:
				continue
			var transformed: Vector2i = _transform_cell(cell_var, rotation_steps, mirrored)
			if protected_tiles.has(transformed):
				continue
			if transformed.x <= 0 or transformed.y <= 0 or transformed.x >= ROOM_WIDTH - 1 or transformed.y >= ROOM_HEIGHT - 1:
				continue
			if tile_id == TILE_PILLAR and _pillar_has_cardinal_neighbor(grid, transformed):
				continue
			grid[transformed.y][transformed.x] = tile_id
	if _reachable_floor_count(grid, Vector2i(4, 7)) < 18:
		for y: int in range(ROOM_HEIGHT):
			for x: int in range(ROOM_WIDTH):
				if str(grid[y][x]) == TILE_WALL or str(grid[y][x]) == TILE_PILLAR:
					if x == 0 or y == 0 or x == ROOM_WIDTH - 1 or y == ROOM_HEIGHT - 1:
						continue
					grid[y][x] = TILE_STONE

func _apply_corner_pillar_layout(grid: Array) -> void:
	for y: int in range(1, ROOM_HEIGHT - 1):
		for x: int in range(1, ROOM_WIDTH - 1):
			grid[y][x] = TILE_STONE
	for pillar_tile: Vector2i in _corner_pillar_tiles():
		grid[pillar_tile.y][pillar_tile.x] = TILE_PILLAR

func _pillar_has_cardinal_neighbor(grid: Array, tile: Vector2i) -> bool:
	for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var neighbor: Vector2i = tile + dir
		if neighbor.x < 0 or neighbor.y < 0 or neighbor.y >= grid.size():
			continue
		var row: Array = grid[neighbor.y]
		if neighbor.x >= row.size():
			continue
		if str(row[neighbor.x]) == TILE_PILLAR:
			return true
	return false

func _corner_pillar_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = TypedArrays.vector2i([
		Vector2i(2, 2),
		Vector2i(ROOM_WIDTH - 3, 2),
		Vector2i(2, ROOM_HEIGHT - 3),
		Vector2i(ROOM_WIDTH - 3, ROOM_HEIGHT - 3)
	])
	return tiles

func _apply_boss_layout(grid: Array) -> void:
	for y: int in range(1, ROOM_HEIGHT - 1):
		for x: int in range(1, ROOM_WIDTH - 1):
			grid[y][x] = TILE_STONE
	for pillar_tile: Vector2i in [
		Vector2i(1, 1),
		Vector2i(7, 1),
		Vector2i(1, 7),
		Vector2i(7, 7)
	]:
		grid[pillar_tile.y][pillar_tile.x] = TILE_PILLAR

func _campfire_inner_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i]
	for y: int in range(3, 6):
		for x: int in range(3, 6):
			tiles.append(Vector2i(x, y))
	return tiles

func _generate_moss_overlays(grid: Array, run_seed: int, coord: Vector2i, room_type: String = "") -> Dictionary:
	return {
		"floor": _select_floor_moss_tiles(grid, run_seed, coord, room_type),
		"wall": _select_wall_moss_tiles(grid, run_seed, coord),
		"pillar": _select_pillar_moss_tiles(grid, run_seed, coord)
	}

func _select_floor_moss_tiles(grid: Array, run_seed: int, coord: Vector2i, room_type: String = "") -> Array[Vector2i]:
	var protected_tiles: Dictionary = {}
	for entry_tile: Vector2i in ENTRANCE_BY_TRAVEL_DIR.values():
		protected_tiles[entry_tile] = true
	if room_type == "campfire":
		for campfire_tile: Vector2i in _campfire_inner_tiles():
			protected_tiles[campfire_tile] = true
	var candidates: Array[Vector2i]
	for y: int in range(1, ROOM_HEIGHT - 1):
		for x: int in range(1, ROOM_WIDTH - 1):
			var tile := Vector2i(x, y)
			if protected_tiles.has(tile):
				continue
			if str(grid[y][x]) != TILE_STONE:
				continue
			candidates.append(tile)
	if candidates.is_empty():
		return TypedArrays.vector2i([])
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return _floor_accent_score(run_seed, coord, a) < _floor_accent_score(run_seed, coord, b)
	)
	var target_count: int = clampi(int(round(float(candidates.size()) * 0.24)), 4, 9)
	target_count = mini(target_count + (_floor_accent_score(run_seed, coord, Vector2i(4, 4), 37) % 3), candidates.size())
	var chosen: Dictionary = {}
	for tile: Vector2i in candidates:
		if chosen.size() >= target_count:
			break
		if _selected_moss_neighbor_count(chosen, tile) > 0:
			continue
		chosen[tile] = true
	if chosen.size() < target_count:
		for tile: Vector2i in candidates:
			if chosen.has(tile):
				continue
			if _selected_moss_neighbor_count(chosen, tile) > 1:
				continue
			chosen[tile] = true
			if chosen.size() >= target_count:
				break
	return _vector2i_keys(chosen)

func _select_wall_moss_tiles(grid: Array, run_seed: int, coord: Vector2i) -> Array[Vector2i]:
	var candidates: Array[Vector2i]
	for y: int in range(ROOM_HEIGHT):
		for x: int in range(ROOM_WIDTH):
			var tile := Vector2i(x, y)
			if str(grid[y][x]) != TILE_WALL:
				continue
			if _is_corner_boundary_tile(tile):
				continue
			if _tile_touches_door(grid, tile):
				continue
			candidates.append(tile)
	if candidates.is_empty():
		return TypedArrays.vector2i([])
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return _floor_accent_score(run_seed, coord, a, 101) < _floor_accent_score(run_seed, coord, b, 101)
	)
	var target_count: int = clampi(int(round(float(candidates.size()) * 0.26)), 1, 3)
	var chosen: Dictionary = {}
	for tile: Vector2i in candidates:
		if chosen.size() >= target_count:
			break
		if _selected_moss_neighbor_count(chosen, tile) > 0:
			continue
		chosen[tile] = true
	return _vector2i_keys(chosen)

func _select_pillar_moss_tiles(grid: Array, run_seed: int, coord: Vector2i) -> Array[Vector2i]:
	var candidates: Array[Vector2i]
	for y: int in range(1, ROOM_HEIGHT - 1):
		for x: int in range(1, ROOM_WIDTH - 1):
			var tile := Vector2i(x, y)
			if str(grid[y][x]) != TILE_PILLAR:
				continue
			candidates.append(tile)
	if candidates.is_empty():
		return TypedArrays.vector2i([])
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return _floor_accent_score(run_seed, coord, a, 211) < _floor_accent_score(run_seed, coord, b, 211)
	)
	var target_count: int = clampi(int(round(float(candidates.size()) * 0.5)), 1, 3)
	var chosen: Dictionary = {}
	for tile: Vector2i in candidates:
		if chosen.size() >= target_count:
			break
		if _selected_moss_neighbor_count(chosen, tile) > 0:
			continue
		chosen[tile] = true
	return _vector2i_keys(chosen)

func _floor_accent_score(run_seed: int, coord: Vector2i, tile: Vector2i, salt: int = 0) -> int:
	var mixed: int = _room_seed(run_seed, coord, 701 + salt)
	mixed = int((mixed + tile.x * 92821 + tile.y * 68917 + tile.x * tile.y * 137 + (tile.x - tile.y) * 59) & 0x7fffffff)
	return mixed

func _selected_moss_neighbor_count(chosen: Dictionary, tile: Vector2i) -> int:
	var neighbors: int = 0
	for offset_y: int in range(-1, 2):
		for offset_x: int in range(-1, 2):
			if offset_x == 0 and offset_y == 0:
				continue
			if chosen.has(tile + Vector2i(offset_x, offset_y)):
				neighbors += 1
	return neighbors

func _vector2i_keys(source: Dictionary) -> Array[Vector2i]:
	var result: Array[Vector2i]
	for tile_var: Variant in source.keys():
		if typeof(tile_var) == TYPE_VECTOR2I:
			result.append(tile_var)
	result.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a.y == b.y:
			return a.x < b.x
		return a.y < b.y
	)
	return result

func _is_corner_boundary_tile(tile: Vector2i) -> bool:
	return (tile.x == 0 or tile.x == ROOM_WIDTH - 1) and (tile.y == 0 or tile.y == ROOM_HEIGHT - 1)

func _tile_touches_door(grid: Array, tile: Vector2i) -> bool:
	for dir: Vector2i in PathUtils.DIRS_4:
		var neighbor: Vector2i = tile + dir
		if not PathUtils.is_in_bounds(grid, neighbor):
			continue
		if str((grid[neighbor.y] as Array)[neighbor.x]) == TILE_DOOR:
			return true
	return false

func _transform_cell(cell: Vector2i, rotation_steps: int, mirrored: bool) -> Vector2i:
	var centered: Vector2i = cell - Vector2i(4, 4)
	if mirrored:
		centered.x = -centered.x
	for _i: int in range(rotation_steps):
		centered = Vector2i(-centered.y, centered.x)
	return centered + Vector2i(4, 4)

func _reachable_floor_count(grid: Array, start: Vector2i) -> int:
	var queue: Array[Vector2i]
	queue.append(start)
	var visited: Dictionary = {start: true}
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		for dir: Vector2i in PathUtils.DIRS_4:
			var next_tile: Vector2i = current + dir
			if visited.has(next_tile):
				continue
			if not PathUtils.is_passable(grid, next_tile):
				continue
			visited[next_tile] = true
			queue.append(next_tile)
	return visited.size()

func _encounter_depth_for_global_depth(depth: int) -> int:
	return posmod(maxi(1, depth) - 1, DEPTHS_PER_SEQUENCE) + 1

func _depth_sequence_index(depth: int) -> int:
	return int((maxi(1, depth) - 1) / DEPTHS_PER_SEQUENCE)

func _scaled_enemy_max_hp(enemy_type: String, depth: int, revision: int = 0) -> int:
	var base_hp: int = int(GameData.enemy_def(enemy_type).get("max_hp", 1))
	var local_scale: float = _local_enemy_hp_scale(depth)
	var scaled_hp: int = ceili(float(base_hp) * local_scale)
	var sequence_index: int = Length.dial_index(_depth_sequence_index(depth), revision)
	if sequence_index <= 0:
		return scaled_hp
	scaled_hp = ceili(float(scaled_hp) * (1.0 + ENEMY_HP_SCALE_PER_SEQUENCE * float(sequence_index)))
	return scaled_hp + ENEMY_HP_FLAT_BONUS_PER_SEQUENCE * sequence_index

func _local_enemy_hp_scale(depth: int) -> float:
	match _encounter_depth_for_global_depth(depth):
		1:
			return ENEMY_HP_SCALE_DEPTH_ONE
		3:
			return ENEMY_HP_SCALE_DEPTH_THREE
		_:
			return 1.0

func _encounter_enemy_types(room_type: String, depth: int, rng: RandomNumberGenerator, room_element: String = ElementData.NONE, boss_id: String = "") -> Array:
	if room_type == "start" or room_type == "campfire" or room_type == "treasure" or room_type == "scavenger" or room_type == "graftwright":
		return []
	if room_type == "guardian":
		return preload("res://scripts/guardian_library.gd").enemy_types(boss_id)
	if room_type == "boss":
		var resolved_boss_id: String = boss_id if DragonBossLibrary.is_dragon_boss_id(boss_id) else DragonBossLibrary.LIGHTNING_BOSS_ID
		if resolved_boss_id == DragonBossLibrary.LIGHTNING_BOSS_ID:
			return [resolved_boss_id, "lightning_wisp", "lightning_wisp"]
		if resolved_boss_id == DragonBossLibrary.SHADOW_BOSS_ID:
			return [resolved_boss_id, "veilbound_acolyte", "veilbound_acolyte"]
		return [resolved_boss_id] + GameData.enemy_def(resolved_boss_id).get("dragon_helpers", [])
	var pool: Array = _base_encounter_enemy_type_pool(depth)
	_add_element_locked_enemy_type_pools(pool, depth, room_element)
	return pool[rng.randi_range(0, pool.size() - 1)].duplicate()

func _objective_adjusted_enemy_types(enemy_types: Array, objective: Dictionary, encounter_depth: int, rng: RandomNumberGenerator) -> Array:
	var adjusted: Array = enemy_types.duplicate()
	if str(objective.get("type", "")) != CombatObjectiveRules.REACH_EXIT or adjusted.is_empty():
		return adjusted
	var extra_count: int = int(objective.get("extra_enemy_count", 0))
	if extra_count <= 0:
		return adjusted
	if not adjusted.has("chainbound_gaoler"):
		adjusted.append("chainbound_gaoler")
		extra_count -= 1
	var blocker_pool: Array[String] = TypedArrays.strings(["warden", "harrier", "crawler", "acolyte"])
	while extra_count > 0:
		var pool_index: int = posmod(rng.randi() + encounter_depth + extra_count, blocker_pool.size())
		adjusted.append(blocker_pool[pool_index])
		extra_count -= 1
	return adjusted

func _unique_enemy_types(enemy_types: Array) -> Array[String]:
	var unique: Array[String]
	for enemy_type_var: Variant in enemy_types:
		var enemy_type: String = str(enemy_type_var)
		if not enemy_type.is_empty() and not unique.has(enemy_type):
			unique.append(enemy_type)
	return unique

func _apply_leader_objective(enemies: Array[Dictionary], objective: Dictionary) -> void:
	if str(objective.get("type", "")) != CombatObjectiveRules.KILL_LEADER or enemies.is_empty():
		return
	var leader_index: int = 0
	var highest_hp: int = -1
	for index: int in range(enemies.size()):
		if str(objective.get("special_type", "")) in ["warband", "ember_hoarder"]: break
		var max_hp: int = int(enemies[index].get("max_hp", 0))
		if max_hp > highest_hp:
			highest_hp = max_hp
			leader_index = index
	var leader: Dictionary = enemies[leader_index]
	var multiplier: float = float(objective.get("leader_health_multiplier", 1.5))
	var leader_max_hp: int = maxi(1, ceili(float(leader.get("max_hp", 1)) * multiplier))
	leader["max_hp"] = leader_max_hp
	leader["hp"] = leader_max_hp
	leader["stoneskin"] = int(leader.get("stoneskin", 0)) + int(objective.get("leader_stoneskin", 0))
	leader["is_leader"] = true
	if objective.has("leader_display_name"):
		leader["display_name"] = objective["leader_display_name"]
	enemies[leader_index] = leader
	objective["leader_id"] = int(leader.get("id", -1))
	objective["leader_type"] = str(leader.get("type", ""))
	objective["name"] = CombatObjectiveRules.title_for_objective(objective)
	objective["description"] = CombatObjectiveRules.description_for_objective(objective)

func _base_encounter_enemy_type_pool(depth: int) -> Array:
	var pool: Array = []
	match depth:
		1:
			pool = [
				["crawler", "crawler", "harrier"],
				["crawler", "harrier", "acolyte"],
				["crawler", "crawler", "acolyte"],
				["warden", "crawler", "harrier"],
				["grave_surgeon", "crawler", "harrier"],
				["warden", "acolyte", "crawler"],
				["grave_surgeon", "acolyte", "harrier"]
			]
		2:
			pool = [
				["warden", "crawler", "crawler", "harrier"],
				["acolyte", "harrier", "crawler", "grave_surgeon"],
				["warden", "acolyte", "harrier", "crawler"]
			]
		_:
			pool = [
				["warden", "harrier", "acolyte", "crawler", "grave_surgeon"],
				["warden", "warden", "crawler", "crawler", "harrier"],
				["warden", "acolyte", "harrier", "crawler", "grave_surgeon"]
			]
	return pool

func _add_element_locked_enemy_type_pools(pool: Array, depth: int, room_element: String) -> void:
	match depth:
		1:
			match room_element:
				ElementData.FIRE:
					pool.append(["cinder_ooze", "harrier", "crawler"])
				ElementData.EARTH:
					pool.append(["bile_bloomer", "crawler", "harrier"])
				ElementData.ICE:
					pool.append(["frostglass_lancer", "crawler", "harrier"])
					pool.append(["frostglass_lancer", "acolyte", "crawler"])
				ElementData.AIR:
					pool.append(["chainbound_gaoler", "harrier", "crawler"])
		2:
			match room_element:
				ElementData.FIRE:
					pool.append(["cinder_ooze", "acolyte", "harrier", "crawler"])
				ElementData.EARTH:
					pool.append(["bile_bloomer", "crawler", "harrier", "acolyte"])
				ElementData.ICE:
					pool.append(["warden", "crawler", "frostglass_lancer", "harrier"])
					pool.append(["acolyte", "harrier", "crawler", "frostglass_lancer"])
				ElementData.AIR:
					pool.append(["chainbound_gaoler", "harrier", "crawler", "crawler"])
		_:
			match room_element:
				ElementData.FIRE:
					pool.append(["warden", "cinder_ooze", "harrier", "crawler", "crawler"])
				ElementData.EARTH:
					pool.append(["bile_bloomer", "warden", "harrier", "crawler", "acolyte"])
				ElementData.ICE:
					pool.append(["warden", "frostglass_lancer", "acolyte", "crawler", "harrier"])
					pool.append(["warden", "warden", "crawler", "frostglass_lancer", "harrier"])
					pool.append(["warden", "acolyte", "harrier", "frostglass_lancer", "crawler"])
				ElementData.AIR:
					pool.append(["chainbound_gaoler", "acolyte", "harrier", "crawler", "crawler"])

func _pick_boss_enemy_positions(enemy_types: Array) -> Array[Vector2i]:
	var positions: Array[Vector2i]
	var minion_slots: Array[Vector2i]
	minion_slots.append(Vector2i(2, 3))
	minion_slots.append(Vector2i(6, 5))
	var minion_index: int = 0
	for enemy_type_var: Variant in enemy_types:
		var enemy_type: String = str(enemy_type_var)
		if bool(GameData.enemy_def(enemy_type).get("boss_bar", false)):
			positions.append(Vector2i(4, 3))
		else:
			positions.append(minion_slots[minion_index % minion_slots.size()])
			minion_index += 1
	return positions

func _pick_enemy_positions(grid: Array, player_start: Vector2i, count: int, rng: RandomNumberGenerator, objective_exit_tiles: Array[Vector2i], section_encounter: bool = false) -> Array[Vector2i]:
	var floor_tiles: Array[Vector2i] = _floor_tiles(grid)
	# Table fights can contain seven units before objective extras. Restrict only
	# this path so legacy door placement and RNG consumption remain identical.
	if section_encounter:
		var reachable: Dictionary = {player_start: true}
		var queue: Array[Vector2i]
		queue.append(player_start)
		while not queue.is_empty():
			var current: Vector2i = queue.pop_front()
			for direction: Vector2i in PathUtils.DIRS_4:
				var next: Vector2i = current + direction
				if reachable.has(next) or not PathUtils.is_passable(grid, next): continue
				reachable[next] = true
				queue.append(next)
		var safe_floor: Array[Vector2i]
		for tile: Vector2i in floor_tiles:
			if reachable.has(tile) and str(grid[tile.y][tile.x]) != TILE_DOOR: safe_floor.append(tile)
		floor_tiles = safe_floor
	var candidates: Array[Vector2i]
	for tile: Vector2i in floor_tiles:
		if tile == player_start:
			continue
		if PathUtils.manhattan(tile, player_start) <= ENEMY_SPAWN_SAFE_RADIUS:
			continue
		candidates.append(tile)
	for index: int in range(candidates.size() - 1, 0, -1):
		var swap_index: int = rng.randi_range(0, index)
		var tmp: Vector2i = candidates[index]
		candidates[index] = candidates[swap_index]
		candidates[swap_index] = tmp
	var chosen: Array[Vector2i]
	while chosen.size() < count and not candidates.is_empty():
		var scored: Array[Dictionary]
		for index: int in range(candidates.size()):
			var tile: Vector2i = candidates[index]
			scored.append({
				"index": index,
				"score": _enemy_spawn_score(tile, player_start, chosen, rng, objective_exit_tiles)
			})
		scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a.get("score", 0.0)) > float(b.get("score", 0.0))
		)
		var pick_window: int = mini(ENEMY_SPAWN_PICK_WINDOW, scored.size())
		var best_score: float = float(scored[0].get("score", 0.0))
		var worst_score: float = float(scored[pick_window - 1].get("score", 0.0))
		var total_weight: float = 0.0
		for rank: int in range(pick_window):
			total_weight += maxf(0.05, float(scored[rank].get("score", 0.0)) - worst_score + 0.05)
		var roll: float = rng.randf() * total_weight
		var picked_rank: int = 0
		for rank: int in range(pick_window):
			var weight: float = maxf(0.05, float(scored[rank].get("score", 0.0)) - worst_score + 0.05)
			roll -= weight
			if roll <= 0.0:
				picked_rank = rank
				break
		if best_score - worst_score < 0.001:
			picked_rank = rng.randi_range(0, pick_window - 1)
		var picked_index: int = int(scored[picked_rank].get("index", 0))
		var tile: Vector2i = candidates[picked_index]
		candidates.remove_at(picked_index)
		chosen.append(tile)
		if chosen.size() >= count:
			break
	if chosen.size() < count:
		for tile: Vector2i in floor_tiles:
			if tile == player_start or chosen.has(tile):
				continue
			if PathUtils.manhattan(tile, player_start) <= ENEMY_SPAWN_SAFE_RADIUS:
				continue
			chosen.append(tile)
			if chosen.size() >= count:
				break
	return chosen

func _enemy_spawn_score(tile: Vector2i, player_start: Vector2i, chosen: Array[Vector2i], rng: RandomNumberGenerator, objective_exit_tiles: Array[Vector2i]) -> float:
	var score: float = rng.randf() * 1.4
	var player_distance: int = PathUtils.manhattan(tile, player_start)
	score -= absf(float(player_distance - 4)) * 0.08
	score -= float(_room_edge_count(tile)) * 0.12
	if not objective_exit_tiles.is_empty():
		var nearest_exit_distance: int = 99
		for exit_tile: Vector2i in objective_exit_tiles:
			nearest_exit_distance = mini(nearest_exit_distance, PathUtils.manhattan(tile, exit_tile))
		score += maxf(0.0, 4.0 - float(nearest_exit_distance)) * 0.22
	if chosen.is_empty():
		return score
	var nearest_distance: int = 99
	var same_corner_count: int = 0
	var same_wall_band_count: int = 0
	var tile_corner: Vector2i = _room_corner_band(tile)
	for existing: Vector2i in chosen:
		var distance: int = PathUtils.manhattan(tile, existing)
		nearest_distance = mini(nearest_distance, distance)
		if tile_corner != Vector2i.ZERO and tile_corner == _room_corner_band(existing):
			same_corner_count += 1
		if _shares_wall_band(tile, existing):
			same_wall_band_count += 1
	if nearest_distance <= 1:
		score -= 3.0
	elif nearest_distance == 2:
		score -= 1.0
	elif nearest_distance == 3:
		score += 0.2
	else:
		score += 0.35
	score -= float(same_corner_count) * 0.9
	score -= float(same_wall_band_count) * 0.22
	return score

func _room_edge_count(tile: Vector2i) -> int:
	var edges: int = 0
	if tile.x == 1 or tile.x == ROOM_WIDTH - 2:
		edges += 1
	if tile.y == 1 or tile.y == ROOM_HEIGHT - 2:
		edges += 1
	return edges

func _room_corner_band(tile: Vector2i) -> Vector2i:
	var band_x: int = 0
	if tile.x <= 2:
		band_x = -1
	elif tile.x >= ROOM_WIDTH - 3:
		band_x = 1
	var band_y: int = 0
	if tile.y <= 2:
		band_y = -1
	elif tile.y >= ROOM_HEIGHT - 3:
		band_y = 1
	if band_x == 0 or band_y == 0:
		return Vector2i.ZERO
	return Vector2i(band_x, band_y)

func _shares_wall_band(a: Vector2i, b: Vector2i) -> bool:
	return (
		(a.x <= 2 and b.x <= 2)
		or (a.x >= ROOM_WIDTH - 3 and b.x >= ROOM_WIDTH - 3)
		or (a.y <= 2 and b.y <= 2)
		or (a.y >= ROOM_HEIGHT - 3 and b.y >= ROOM_HEIGHT - 3)
	)

func _build_room_npcs(grid: Array, player_start: Vector2i, npc_specs: Array, rng: RandomNumberGenerator, occupied: Dictionary) -> Array[Dictionary]:
	var results: Array[Dictionary]
	var occupied_tiles: Dictionary = occupied.duplicate(true)
	for index: int in range(npc_specs.size()):
		if typeof(npc_specs[index]) != TYPE_DICTIONARY:
			continue
		var spec: Dictionary = npc_specs[index]
		var npc_id: String = str(spec.get("id", ""))
		if npc_id.is_empty():
			continue
		var pos: Vector2i = spec.get("pos", Vector2i(-1, -1))
		if not _can_place_room_actor(grid, pos, occupied_tiles) or pos == player_start:
			pos = _fallback_npc_position(grid, player_start, occupied_tiles, rng)
		if not _can_place_room_actor(grid, pos, occupied_tiles):
			continue
		occupied_tiles[pos] = true
		var npc_def: Dictionary = GameData.npc_def(npc_id)
		results.append({
			"id": npc_id,
			"name": str(npc_def.get("name", npc_id)),
			"pos": pos,
			"accent": str(npc_def.get("accent", "#d2c2a7"))
		})
	return results

func _can_place_room_actor(grid: Array, tile: Vector2i, occupied: Dictionary) -> bool:
	return tile.x >= 0 and tile.y >= 0 and PathUtils.is_passable(grid, tile) and not occupied.has(tile)

func _fallback_npc_position(grid: Array, player_start: Vector2i, occupied: Dictionary, rng: RandomNumberGenerator) -> Vector2i:
	var best_tile: Vector2i = Vector2i(-1, -1)
	var best_score: float = -INF
	var room_center: Vector2 = Vector2((ROOM_WIDTH - 1) * 0.5, (ROOM_HEIGHT - 1) * 0.5)
	for tile: Vector2i in _floor_tiles(grid):
		if occupied.has(tile) or tile == player_start:
			continue
		var score: float = -tile.distance_to(room_center)
		score += float(PathUtils.manhattan(tile, player_start)) * 0.8
		score += rng.randf() * 0.15
		if score > best_score:
			best_score = score
			best_tile = tile
	return best_tile

func _generate_loot(grid: Array, room: Dictionary, rng: RandomNumberGenerator, occupied: Dictionary) -> Array[Dictionary]:
	var loot: Array[Dictionary]
	var room_type: String = str(room.get("type", "combat"))
	if room_type not in ["combat", "boss"]:
		return loot
	var candidates: Array[Vector2i]
	for tile: Vector2i in _floor_tiles(grid):
		if not occupied.has(tile):
			candidates.append(tile)
	var occupied_pickups: Dictionary = occupied.duplicate(true)
	var pickup_tiles: Array[Vector2i]
	var equipment_id: String = str(room.get("equipment_drop", ""))
	if room_type == "combat" and not equipment_id.is_empty():
		var pickup: Dictionary = _equipment_pickup(equipment_id, candidates, occupied_pickups, rng)
		if not pickup.is_empty():
			var equipment_tile: Vector2i = pickup["pos"]
			occupied_pickups[equipment_tile] = true
			pickup_tiles.append(equipment_tile)
			loot.append(pickup)
	var count_roll: int = rng.randi_range(1, 100)
	var item_count: int = 0 if count_roll <= ITEM_ZERO_CHANCE_PERCENT else (2 if count_roll > 100 - ITEM_TWO_CHANCE_PERCENT else 1)
	var item_ids: Array = GameData.item_card_ids()
	for index: int in range(item_count):
		var tile: Vector2i = _pick_pickup_tile(candidates, occupied_pickups, rng, pickup_tiles)
		if tile.x < 0 or item_ids.is_empty():
			break
		var card_id: String = _roll_item_pickup(item_ids, rng)
		occupied_pickups[tile] = true
		pickup_tiles.append(tile)
		loot.append({"id": "loot_item_%d_%d_%d" % [index, tile.x, tile.y], "kind": "item", "card_id": card_id, "pos": tile})
	return loot

func equipment_pickup(grid: Array, equipment_id: String, rng: RandomNumberGenerator, occupied: Dictionary) -> Dictionary:
	return _equipment_pickup(equipment_id, _floor_tiles(grid), occupied, rng)

func _equipment_pickup(equipment_id: String, candidates: Array[Vector2i], occupied: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var tile: Vector2i = _pick_pickup_tile(candidates, occupied, rng)
	if tile.x < 0:
		return {}
	return {
		"id": "loot_equipment_%s_%d_%d" % [equipment_id, tile.x, tile.y],
		"kind": "equipment", "equipment_id": equipment_id, "pos": tile
	}

func _roll_item_pickup(item_ids: Array, rng: RandomNumberGenerator) -> String:
	var total_weight: int = 0
	for card_var: Variant in item_ids:
		total_weight += GameData.item_offer_weight(str(card_var))
	var roll: int = rng.randi_range(1, total_weight)
	for card_var: Variant in item_ids:
		roll -= GameData.item_offer_weight(str(card_var))
		if roll <= 0:
			return str(card_var)
	return str(item_ids.back())

func _pick_pickup_tile(candidates: Array[Vector2i], occupied: Dictionary, rng: RandomNumberGenerator, pickup_tiles: Array[Vector2i] = TypedArrays.vector2i([])) -> Vector2i:
	var best_tile: Vector2i = Vector2i(-1, -1)
	var best_score: float = -INF
	for tile: Vector2i in candidates:
		if occupied.has(tile):
			continue
		# Only pickups enter the spacing score, not enemies or the player.
		# Prefer five tiles apart; cramped layouts choose the best legal gap.
		var distance: int = PICKUP_SPACING_TILES
		for pickup_tile: Vector2i in pickup_tiles:
			distance = mini(distance, PathUtils.manhattan(tile, pickup_tile))
		var score: float = float(distance) + rng.randf() * 0.5
		if score > best_score:
			best_score = score
			best_tile = tile
	return best_tile

func _generate_terrain(grid: Array, room_type: String, player_start: Vector2i, rng: RandomNumberGenerator, occupied: Dictionary, objective: Dictionary) -> Array[Dictionary]:
	var terrain: Array[Dictionary]
	if room_type not in ["combat", "boss"]:
		return terrain
	var target_count: int = rng.randi_range(TERRAIN_TARGET_COUNT_MIN, TERRAIN_TARGET_COUNT_MAX)
	if room_type == "boss":
		target_count = maxi(3, target_count - 2)
	target_count += int(objective.get("terrain_bonus", 0))
	var objective_exit_tiles: Array[Vector2i] = CombatObjectiveRules.exit_target_tiles(objective)
	var candidates: Array[Vector2i] = _terrain_candidates(grid, player_start, occupied, objective_exit_tiles)
	var terrain_blocked: Dictionary = {}
	while terrain.size() < target_count and not candidates.is_empty():
		var safe_candidates: Dictionary = _terrain_safe_candidate_lookup(grid, player_start, terrain_blocked, candidates)
		var best_index: int = -1
		var best_score: float = -INF
		for index: int in range(candidates.size()):
			var tile: Vector2i = candidates[index]
			if terrain_blocked.has(tile):
				continue
			if not safe_candidates.has(tile):
				continue
			var score: float = _terrain_spawn_score(tile, player_start, terrain_blocked, rng)
			if not objective_exit_tiles.is_empty():
				var nearest_exit_distance: int = 99
				for exit_tile: Vector2i in objective_exit_tiles:
					nearest_exit_distance = mini(nearest_exit_distance, PathUtils.manhattan(tile, exit_tile))
				score += maxf(0.0, 4.0 - float(nearest_exit_distance)) * 0.14
			if score > best_score:
				best_score = score
				best_index = index
		if best_index < 0:
			break
		var terrain_tile: Vector2i = candidates[best_index]
		candidates.remove_at(best_index)
		terrain_blocked[terrain_tile] = true
		var terrain_kind: String = "wooden_box" if rng.randf() < 0.5 else "wooden_crate"
		terrain.append({
			"id": "terrain_%d_%d" % [terrain_tile.x, terrain_tile.y],
			"kind": terrain_kind,
			"pos": terrain_tile,
			"hp": TERRAIN_HP,
			"max_hp": TERRAIN_HP
		})
	return terrain

func _terrain_candidates(grid: Array, player_start: Vector2i, occupied: Dictionary, objective_exit_tiles: Array[Vector2i]) -> Array[Vector2i]:
	var protected_tiles: Dictionary = {}
	for tile: Vector2i in PathUtils.diamond_tiles(player_start, 1, grid):
		protected_tiles[tile] = true
	for exit_tile: Vector2i in objective_exit_tiles:
		protected_tiles[exit_tile] = true
	var candidates: Array[Vector2i]
	for tile: Vector2i in _floor_tiles(grid):
		if occupied.has(tile) or protected_tiles.has(tile):
			continue
		candidates.append(tile)
	return candidates

func _terrain_spawn_score(tile: Vector2i, player_start: Vector2i, chosen: Dictionary, rng: RandomNumberGenerator) -> float:
	var score: float = rng.randf()
	score -= absf(float(PathUtils.manhattan(tile, player_start) - 4)) * 0.06
	var neighbor_count: int = 0
	for dir: Vector2i in PathUtils.DIRS_4:
		if chosen.has(tile + dir):
			neighbor_count += 1
	if neighbor_count == 1:
		score += 0.25
	elif neighbor_count > 1:
		score -= float(neighbor_count) * 1.4
	return score

func _terrain_safe_candidate_lookup(grid: Array, start: Vector2i, blocked: Dictionary, candidates: Array[Vector2i]) -> Dictionary:
	var safe_candidates: Dictionary = {}
	if blocked.has(start):
		return safe_candidates
	var open_tiles: Dictionary = {}
	for tile: Vector2i in _floor_tiles(grid):
		if not blocked.has(tile):
			open_tiles[tile] = true
	if open_tiles.is_empty():
		return safe_candidates
	# For a connected graph, removing a non-start floor tile preserves reachability
	# exactly when it is not an articulation point. Analyze that graph once per
	# placement round instead of flood-filling it for every candidate. Candidate
	# iteration and scoring stay below in their original order so RNG is unchanged.
	var discovered: Dictionary = {}
	var lowest: Dictionary = {}
	var cut_tiles: Dictionary = {}
	if open_tiles.has(start):
		_terrain_find_cut_tiles(start, start, open_tiles, discovered, lowest, cut_tiles)
	# Authored/disconnected grids need the original predicate: removing a lone
	# disconnected tile can itself restore connectivity. Preserve its behavior for
	# a non-passable start too, rather than assuming all caller inputs are valid.
	if discovered.size() != open_tiles.size():
		return _terrain_safe_candidates_by_flood_fill(grid, start, blocked, candidates)
	for candidate: Vector2i in candidates:
		if candidate == start:
			continue
		if not open_tiles.has(candidate) or (open_tiles.size() > 1 and not cut_tiles.has(candidate)):
			safe_candidates[candidate] = true
	return safe_candidates

func _terrain_find_cut_tiles(tile: Vector2i, parent: Vector2i, open_tiles: Dictionary, discovered: Dictionary, lowest: Dictionary, cut_tiles: Dictionary) -> void:
	var discovery_index: int = discovered.size()
	discovered[tile] = discovery_index
	lowest[tile] = discovery_index
	var child_count: int = 0
	for direction: Vector2i in PathUtils.DIRS_4:
		var neighbor: Vector2i = tile + direction
		if not open_tiles.has(neighbor):
			continue
		if not discovered.has(neighbor):
			child_count += 1
			_terrain_find_cut_tiles(neighbor, tile, open_tiles, discovered, lowest, cut_tiles)
			lowest[tile] = mini(int(lowest[tile]), int(lowest[neighbor]))
			if parent != tile and int(lowest[neighbor]) >= discovery_index:
				cut_tiles[tile] = true
		elif neighbor != parent:
			lowest[tile] = mini(int(lowest[tile]), int(discovered[neighbor]))
	if parent == tile and child_count > 1:
		cut_tiles[tile] = true

func _terrain_safe_candidates_by_flood_fill(grid: Array, start: Vector2i, blocked: Dictionary, candidates: Array[Vector2i]) -> Dictionary:
	var safe_candidates: Dictionary = {}
	for candidate: Vector2i in candidates:
		var proposed_blocked: Dictionary = blocked.duplicate(true)
		proposed_blocked[candidate] = true
		if _terrain_layout_stays_connected(grid, start, proposed_blocked):
			safe_candidates[candidate] = true
	return safe_candidates

func _terrain_layout_stays_connected(grid: Array, start: Vector2i, blocked: Dictionary) -> bool:
	if blocked.has(start):
		return false
	var open_tiles: int = 0
	for tile: Vector2i in _floor_tiles(grid):
		if blocked.has(tile):
			continue
		open_tiles += 1
	if open_tiles <= 0:
		return false
	var reachable: int = _reachable_floor_count_with_blocked(grid, start, blocked)
	return reachable == open_tiles

func _reachable_floor_count_with_blocked(grid: Array, start: Vector2i, blocked: Dictionary) -> int:
	var queue: Array[Vector2i]
	queue.append(start)
	var visited: Dictionary = {start: true}
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		for dir: Vector2i in PathUtils.DIRS_4:
			var next_tile: Vector2i = current + dir
			if visited.has(next_tile):
				continue
			if blocked.has(next_tile):
				continue
			if not PathUtils.is_passable(grid, next_tile):
				continue
			visited[next_tile] = true
			queue.append(next_tile)
	return visited.size()

func _generate_traps(grid: Array, room_type: String, room_element: String, encounter_depth: int, sequence_index: int, player_start: Vector2i, rng: RandomNumberGenerator, occupied: Dictionary) -> Array[Dictionary]:
	var traps: Array[Dictionary]
	if room_type not in ["combat", "boss"]:
		return traps
	if not ElementData.is_elemental(room_element):
		return traps
	var candidates: Array[Vector2i]
	for tile: Vector2i in _floor_tiles(grid):
		if occupied.has(tile):
			continue
		if PathUtils.manhattan(tile, player_start) < 2:
			continue
		candidates.append(tile)
	if candidates.is_empty():
		return traps
	var trap_count: int = rng.randi_range(2, 3)
	var chosen: Array[Vector2i]
	while chosen.size() < trap_count and not candidates.is_empty():
		var best_index: int = 0
		var best_score: float = -INF
		for index: int in range(candidates.size()):
			var tile: Vector2i = candidates[index]
			var score: float = _trap_spawn_score(tile, player_start, chosen, rng)
			if score > best_score:
				best_score = score
				best_index = index
		var trap_tile: Vector2i = candidates[best_index]
		candidates.remove_at(best_index)
		chosen.append(trap_tile)
		traps.append(_trap_for_tile(trap_tile, room_element, encounter_depth, sequence_index))
	return traps

func _trap_spawn_score(tile: Vector2i, player_start: Vector2i, chosen: Array[Vector2i], rng: RandomNumberGenerator) -> float:
	var player_distance: int = PathUtils.manhattan(tile, player_start)
	var score: float = rng.randf()
	score -= absf(float(player_distance - 4)) * 0.06
	if not chosen.is_empty():
		var nearest_distance: int = 99
		for existing: Vector2i in chosen:
			nearest_distance = mini(nearest_distance, PathUtils.manhattan(tile, existing))
		if nearest_distance <= 1:
			score -= 4.0
		else:
			score -= absf(float(nearest_distance - 3)) * 0.28
	return score

func _trap_for_tile(tile: Vector2i, room_element: String, encounter_depth: int, sequence_index: int = 0) -> Dictionary:
	var base_damage: int = GameData.fixed_point_amount(_trap_damage_scale(encounter_depth, sequence_index))
	var trap: Dictionary = {
		"id": "trap_%d_%d" % [tile.x, tile.y],
		"pos": tile,
		"element": room_element,
		"damage": base_damage,
		"base_damage": base_damage
	}
	# Center damage is fixed. CombatEngine derives the four-cardinal surface
	# wake (or Air push) from the element; there are no direct status riders.
	return trap

func _trap_damage_scale(encounter_depth: int, sequence_index: int) -> int:
	var depth_index: int = clampi(encounter_depth, 1, TRAP_DAMAGE_BY_ENCOUNTER_DEPTH.size()) - 1
	var bounded_sequence: int = mini(maxi(0, sequence_index), TRAP_DAMAGE_BONUS_BY_SEQUENCE.size() - 1)
	return TRAP_DAMAGE_BY_ENCOUNTER_DEPTH[depth_index] + TRAP_DAMAGE_BONUS_BY_SEQUENCE[bounded_sequence]

func _floor_tiles(grid: Array) -> Array[Vector2i]:
	var tiles: Array[Vector2i]
	for y: int in range(grid.size()):
		var row: Array = grid[y]
		for x: int in range(row.size()):
			var tile: Vector2i = Vector2i(x, y)
			if PathUtils.is_passable(grid, tile):
				tiles.append(tile)
	return tiles

func _enemy_footprint_tiles(enemy: Dictionary) -> Array[Vector2i]:
	var origin: Vector2i = enemy.get("pos", Vector2i(-1, -1))
	var footprint: Vector2i = enemy.get("footprint", Vector2i.ONE)
	var tiles: Array[Vector2i]
	for y: int in range(maxi(1, footprint.y)):
		for x: int in range(maxi(1, footprint.x)):
			tiles.append(origin + Vector2i(x, y))
	return tiles

func _room_name(coord: Vector2i, room_type: String, rng: RandomNumberGenerator, boss_id: String = "") -> String:
	if room_type == "boss":
		return DragonBossLibrary.room_name_for_boss(boss_id)
	if room_type == "graftwright":
		return "The Graftwright"
	if room_type == "campfire":
		return "Ember Hearth"
	if room_type == "treasure":
		return "Relic Cache"
	return "%s %s" % [
		ROOM_NAME_PREFIXES[(absi(coord.x) + rng.randi_range(0, ROOM_NAME_PREFIXES.size() - 1)) % ROOM_NAME_PREFIXES.size()],
		ROOM_NAME_SUFFIXES[(absi(coord.y) + rng.randi_range(0, ROOM_NAME_SUFFIXES.size() - 1)) % ROOM_NAME_SUFFIXES.size()]
	]

func _room_seed(run_seed: int, coord: Vector2i, salt: int) -> int:
	var value: int = run_seed
	value = int((value * 1103515245 + 12345 + salt) & 0x7fffffff)
	value = int((value + coord.x * 92821 + coord.y * 68917) & 0x7fffffff)
	return value

static func door_tile_for_direction(dir: Vector2i) -> Vector2i:
	return DOOR_BY_DIRECTION.get(dir, Vector2i(-1, -1))

static func entry_tile_for_direction(dir: Vector2i) -> Vector2i:
	return ENTRANCE_BY_TRAVEL_DIR.get(dir, ENTRANCE_BY_TRAVEL_DIR[Vector2i.ZERO])
