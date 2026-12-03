extends RefCounted
## Resolve HUD clearance at the landing anchors, then carry each solved group
## with its actor. This keeps the same seats on the final frame and at rest.
const Badges = preload("res://scripts/intent_badges.gd")
const Groups = preload("res://scripts/board_hud_group_placement.gd")
const HudForecast = preload("res://scripts/combat_hud_forecast.gd")

var solving: bool
var anchors: Dictionary
var _geometry: Array
var _landing: Dictionary
var _seats: Dictionary
var _seat_groups: Dictionary
var _entry_indices: Dictionary
var _badge_origins: Dictionary
var _badge_offsets: Dictionary
var _parked_badges: Array[Dictionary]
var _badges: Array[Dictionary]
var _entries: Array
var _health: Dictionary
var _live_groups: Dictionary
var _offsets: Dictionary
var _shown_groups: Dictionary

func apply(board: Control, tiles: Dictionary) -> void:
	board._ensure_board_layout_cache()
	var geometry: Array = [board.size, board._board_layout_cache_origin, board._board_layout_cache_tile_width]
	var landing: Dictionary = board.presentation.get("forced_hud_landing_units", {})
	if anchors != tiles or _geometry != geometry or not is_same(_landing, landing) and _landing != landing:
		_prepare(board, tiles, geometry, landing)
	var badge_offsets: Dictionary
	for visible: Dictionary in board._visible_units():
		var key: String = visible["key"]
		if _badge_origins.has(key) and not bool(visible.get("death_animation", false)):
			badge_offsets[key] = board._unit_center(visible) - _badge_origins[key]
		if not _entry_indices.has(key): continue
		var unit: Dictionary = HudForecast.unit(visible, board.presentation)
		var index: int = _entry_indices[key]
		var seat: Dictionary = _seats["entries"][index]
		var center: Vector2 = board._unit_center(unit)
		var offset: Vector2 = center - (seat["center"] as Vector2)
		var parked: Dictionary = _seat_groups[key]
		var group: Dictionary = {}
		if not parked.is_empty():
			group = board._status_plate_layout.resolve_shown(board, unit, parked["anchor_frame"], true)
		if offset == _offsets.get(key, Vector2.INF) and is_same(group, _shown_groups.get(key)): continue
		_offsets[key] = offset
		_shown_groups[key] = group
		var entry: Dictionary = seat.duplicate(false)
		entry["center"] = center
		if entry.has("health_rect"):
			entry["health_rect"] = _rect(entry["health_rect"], offset)
			_health[key] = entry["health_rect"]
		if entry.has("layout"):
			entry["layout"] = _shift(entry["layout"], offset, ["health_rect", "intent_rect"], ["line_rects", "occupied_rects"])
		_entries[index] = entry
		if group.is_empty(): continue
		var shift: Vector2 = offset + (parked["frame"] as Rect2).position - (group["frame"] as Rect2).position
		var translated: Dictionary = _shift(group, shift, ["anchor_frame", "frame", "group_bounds", "pip_frame"],
			["group_rects", "pip_rects", "defense_rects", "status_rects"])
		for field: String in ["defenses", "statuses"]:
			var rows: Array[Dictionary]
			rows.assign(group[field].duplicate(true))
			Groups.translate_entries(rows, shift)
			translated[field] = rows
		_live_groups[key] = translated
	if badge_offsets != _badge_offsets: _update_badges(badge_offsets)
	board._hud_layout_entries_cache = _entries
	board._hud_health_rects_cache = _health
	board._status_plate_layout.motion_groups = _live_groups

func _prepare(board: Control, tiles: Dictionary, geometry: Array, landing: Dictionary) -> void:
	clear()
	anchors = tiles
	_geometry = geometry
	_landing = landing
	solving = true
	var units: Array[Dictionary] = board._hud_layout_units()
	var settled: Array[Dictionary]
	for unit: Dictionary in units:
		var final: Dictionary = landing.get(unit["key"], {})
		var parked: Dictionary = unit.duplicate(false)
		for field: String in ["hp", "block", "stoneskin", "expose", "shock", "stagger", "immobilize", "statuses"]:
			if final.has(field): parked[field] = final[field]
		settled.append(parked)
	settled.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return board._tile_draws_before(tiles.get(a["key"], a["pos"]), tiles.get(b["key"], b["pos"]))
	)
	board._status_plate_layout.motion_groups = {}
	_seats = board._build_hud_layout_data(settled)
	_entries = _seats["entries"].duplicate()
	_health = _seats["health_rects"].duplicate()
	for index: int in _entries.size():
		var key: String = _entries[index]["actor_key"]
		if not tiles.has(key): continue
		_entry_indices[key] = index
		_seat_groups[key] = board._status_plate_layout.cached_group(key)
	var old_positions: Dictionary = board.presentation.get("unit_world_positions", {})
	var parked_positions: Dictionary = old_positions.duplicate()
	for unit: Dictionary in units:
		if tiles.has(unit["key"]):
			parked_positions[unit["key"]] = board.world_position_for_unit_origin(unit, tiles[unit["key"]])
	board.presentation["unit_world_positions"] = parked_positions
	board._hud_layout_entries_cache = _entries
	board._hud_health_rects_cache = _health
	_parked_badges = Badges.layouts(board, board.presentation.get("threats_at_rest", {}).get("badges", []))
	var parked_units: Dictionary = board._units_by_key(units)
	for badge: Dictionary in _parked_badges:
		var key: String = badge["key"]
		# Guard only: every intent badge belongs to a HUD unit; a missing owner must not abort the solve.
		if not parked_units.has(key): continue
		_badge_origins[key] = board._unit_center(parked_units[key])
	board.presentation["unit_world_positions"] = old_positions
	solving = false

func _update_badges(offsets: Dictionary) -> void:
	var layouts: Array[Dictionary]
	# Keep the solved order and omit badges whose owners are no longer live.
	for parked: Dictionary in _parked_badges:
		var key: String = parked["key"]
		if not offsets.has(key): continue
		var offset: Vector2 = offsets[key]
		var badge: Dictionary = parked
		if offset != Vector2.ZERO:
			badge = _shift(parked, offset, ["rect", "order_rect"], [])
			badge["center"] += offset
		layouts.append(badge)
	_badges = layouts
	_badge_offsets = offsets

func badge_layouts() -> Array[Dictionary]:
	return _badges

func clear() -> void:
	anchors = {}
	_geometry = []
	_landing = {}
	_seats = {}
	_seat_groups = {}
	_entry_indices = {}
	_badge_origins = {}
	_badge_offsets = {}
	# Windows: typed fields take explicitly typed temporaries, never a bare [] (AGENTS.md).
	var no_parked: Array[Dictionary]
	_parked_badges = no_parked
	var no_badges: Array[Dictionary]
	_badges = no_badges
	_entries = []
	_health = {}
	_live_groups = {}
	_offsets = {}
	_shown_groups = {}

static func _rect(rect: Rect2, offset: Vector2) -> Rect2:
	return Rect2(rect.position + offset, rect.size) if rect.has_area() else rect

static func _shift(source: Dictionary, offset: Vector2, rects: Array, groups: Array) -> Dictionary:
	var result: Dictionary = source.duplicate(false)
	for name: String in rects:
		if source.has(name): result[name] = _rect(source[name], offset)
	for name: String in groups:
		if not source.has(name): continue
		var values: Array[Rect2]
		values.assign(source[name])
		result[name] = Groups.translate_rects(values, offset)
	return result
