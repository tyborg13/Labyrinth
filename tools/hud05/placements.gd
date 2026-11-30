extends RefCounted

const SIZE := Vector2i(1920, 1080)
const Facing = preload("res://scripts/enemy_cutout_facing.gd")
const Surfaces = preload("res://scripts/board_surface_rules.gd")
const Paths = preload("res://scripts/path_utils.gd")

static func read(board: CombatBoardView) -> Dictionary:
	var result: Dictionary = {}
	board._clear_hud_layout_signature_cache()
	for entry: Dictionary in board._build_hud_layout_data(board._hud_layout_units())["entries"]:
		if entry["kind"] in ["enemy", "boss"]:
			var layout: Dictionary = entry["layout"]
			result[entry["actor_key"]] = [layout["intent_rect"], layout["line_rects"], layout["offset"], layout["side"]]
	return result

static func unit_for(board: CombatBoardView, unit_type: String) -> Dictionary:
	for unit: Dictionary in board._hud_layout_units():
		if unit["type"] == unit_type:
			return unit
	return {}

static func mirrored_front(board: CombatBoardView, unit: Dictionary) -> bool:
	var renderer: Node = board.unit_cutout_renderer(unit)
	return is_instance_valid(renderer) and renderer.get("facing") == "front" and renderer.get("mirrored")

# Pick the closest legal hero tile to the real spawn that gives the required
# idle direction. The room, enemy positions and intents stay from the fixture.
static func front_state(source: Dictionary, unit_type: String, mirrored: bool) -> Dictionary:
	var unit: Dictionary = {}
	var blocked: Dictionary = {}
	var doubled_center := Vector2i.ZERO
	for enemy: Dictionary in source["enemies"]:
		var footprint: Array[Vector2i] = Surfaces.footprint_tiles(enemy)
		for tile: Vector2i in footprint:
			blocked[tile] = true
		if enemy["type"] == unit_type:
			unit = enemy
			doubled_center = footprint.front() + footprint.back()
	for group: String in ["terrain", "npcs"]:
		for prop: Dictionary in source.get(group, []):
			blocked[prop["pos"]] = true
	if unit.is_empty():
		return {}
	var grid: Array = source["grid"]
	var spawn: Vector2i = source["player"]["pos"]
	var best := Vector2i(-1, -1)
	var distance: int = 2147483647
	for y: int in grid.size():
		for x: int in (grid[y] as Array).size():
			var tile := Vector2i(x, y)
			var delta: Vector2i = tile * 2 - doubled_center
			if delta == Vector2i.ZERO or blocked.has(tile) or not Paths.is_passable(grid, tile):
				continue
			var direction: Dictionary = Facing.direction_for_delta(delta)
			if direction["facing"] != "front" or direction["mirrored"] != mirrored:
				continue
			var candidate: int = Paths.manhattan(spawn, tile)
			if candidate < distance:
				best = tile
				distance = candidate
	if best.x < 0:
		return {}
	var state: Dictionary = source.duplicate(true)
	state["player"]["pos"] = best
	return state
