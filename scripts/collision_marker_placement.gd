extends RefCounted

const Chips = preload("res://scripts/intent_chip_placement.gd")
const EdgeGroup = preload("res://scripts/collision_marker_edge_group.gd")
const Facing = preload("res://scripts/enemy_cutout_facing.gd")
const StaticFacing = preload("res://scripts/static_enemy_facing.gd")
const Wind = preload("res://scripts/enemy_mechanics/wind_view.gd")
const INVALID_TILE: Vector2i = preload("res://scripts/combat_engine.gd").INVALID_TILE
const CACHE_META: StringName = &"collision_marker_placement"
const EDGE_SAMPLES: int = 9
const EDGE_MIN: float = 0.25
const EDGE_MAX: float = 0.75
const SCORE_TIE: float = 1.0
# Diamond corners are ordered top, right, bottom, left.
const EDGE_BY_DIRECTION: Dictionary = {
	Vector2i.UP: 0,
	Vector2i.RIGHT: 1,
	Vector2i.DOWN: 2,
	Vector2i.LEFT: 3,
}
const CAMERA_EDGES: PackedInt32Array = [2, 1]

var solve_count: int = 0
var silhouette_rebuild_count: int = 0
var _silhouettes: Array[Dictionary]
var _geometry: Array
var _contacts: Dictionary = {}
var _settled_units: Dictionary = {}
var _shown_markers: Array[Dictionary]
var _shared_edges: Dictionary = {}
var _shared_layouts: Dictionary = {}
var _rest_cache: Dictionary = {}
var _disc_centers := PackedVector2Array()
var _disc_centers_valid: bool = false

static func for_board(board: Control) -> RefCounted:
	var cache: RefCounted = board.get_meta(CACHE_META, null) if board.has_meta(CACHE_META) else null
	if cache == null:
		cache = new()
		board.set_meta(CACHE_META, cache)
	return cache

static func needs_redraw(board: Control) -> bool:
	var markers: Array[Dictionary] = _visible_markers(board)
	if not board.has_meta(CACHE_META): return not markers.is_empty()
	var cache: RefCounted = board.get_meta(CACHE_META)
	if cache._shown_markers != markers:
		cache._refresh_groups(board, markers)
		return true
	return not markers.is_empty() and cache._settled_units != cache._unit_inputs(board, board._visible_units())

func prepare(board: Control, icon_size: float) -> void:
	var units: Array[Dictionary] = board._visible_units()
	var signature: Dictionary = _unit_inputs(board, units)
	var geometry: Array = [board._tile_center(Vector2i.ZERO), board._tile_width(), icon_size]
	if _geometry != geometry or _settled_units != signature:
		_geometry = geometry
		_settled_units = signature
		_silhouettes = _rest_bodies(board, units)
		silhouette_rebuild_count += 1
		_contacts.clear()
		_shared_layouts.clear()
		_disc_centers_valid = false
	_refresh_groups(board, _visible_markers(board))

func _unit_inputs(board: Control, units: Array[Dictionary]) -> Dictionary:
	var result: Dictionary = {}
	var shown: Dictionary = board.presentation
	var static_facings: Dictionary = shown.get("static_enemy_facings", {})
	var moving: Dictionary = shown.get("unit_world_positions", {})
	var hero_tile: Vector2i = board.combat_state.get("player", {}).get("pos", Vector2i.ZERO)
	for unit: Dictionary in units:
		if board._unit_is_preview_echo(unit): continue
		var key: String = unit["key"]
		var tile: Vector2i = unit["pos"]
		var direction: Dictionary = {}
		if StaticFacing.handles(unit["type"]):
			direction = static_facings.get(key, {})
		else:
			var renderer: Node = board.unit_cutout_renderer(unit)
			if is_instance_valid(renderer):
				direction = {"facing": renderer.get("facing"), "mirrored": renderer.get("mirrored")}
			elif board._unit_uses_cutout(unit):
				direction = Facing.direction_for_delta(hero_tile - tile)
		var old: Array = _settled_units.get(key, [])
		var facing: Array = [str(direction.get("facing", "front")), bool(direction.get("mirrored", false))]
		if moving.has(key) and not old.is_empty() and old[0] == tile: facing = old[1]
		result[key] = [tile, facing, unit["type"], unit["role"], board._resolved_unit_footprint(unit),
			bool(unit.get("death_animation", false)), not (board._umbra_actor_clip_for_unit(unit) as Dictionary).is_empty()]
	return result

func _rest_bodies(board: Control, units: Array[Dictionary]) -> Array[Dictionary]:
	# Use the same settled pose for the signature and the projection. The
	# shared API reads synchronously from the board and its rig properties.
	var shown: Dictionary = board.presentation
	var pixel_centers: Dictionary = board._maquette_pixel_centers_cache
	var had_chip_cache: bool = board.has_meta(Chips.REST_CACHE_META)
	var chip_cache: Dictionary = board.get_meta(Chips.REST_CACHE_META, {})
	var facings: Dictionary = (shown.get("static_enemy_facings", {}) as Dictionary).duplicate(false)
	var saved_poses: Dictionary = {}
	var bodies: Array[Dictionary]
	for unit: Dictionary in units:
		var key: String = unit["key"]
		if not _settled_units.has(key): continue
		var facing: Array = _settled_units[key][1]
		bodies.append(unit)
		if StaticFacing.handles(unit["type"]):
			facings[key] = {"facing": facing[0], "mirrored": facing[1]}
		else:
			var renderer: Node = board.unit_cutout_renderer(unit)
			if not is_instance_valid(renderer): continue
			var pose: Array = [renderer.get("facing"), renderer.get("mirrored")]
			if pose == facing: continue
			saved_poses[renderer] = pose
			renderer.set("facing", facing[0])
			renderer.set("mirrored", facing[1])
	var settled: Dictionary = shown.duplicate(false)
	settled.erase("unit_world_positions")
	settled.erase("unit_throw_ground_positions")
	settled["static_enemy_facings"] = facings
	board.presentation = settled
	board._maquette_pixel_centers_cache = {}
	# Chip queries may be using live motion positions. Keep their dictionary
	# and all of its entries intact across the marker's separate rest cache.
	board.set_meta(Chips.REST_CACHE_META, _rest_cache)
	var result: Array[Dictionary]
	for shape: Dictionary in Chips.rest_silhouettes(board, bodies):
		if shape.has("key"): result.append(shape)
	if had_chip_cache: board.set_meta(Chips.REST_CACHE_META, chip_cache)
	else: board.remove_meta(Chips.REST_CACHE_META)
	board.presentation = shown
	board._maquette_pixel_centers_cache = pixel_centers
	for renderer: Node in saved_poses:
		var pose: Array = saved_poses[renderer]
		renderer.set("facing", pose[0])
		renderer.set("mirrored", pose[1])
	return result

static func _visible_markers(board: Control) -> Array[Dictionary]:
	var markers: Array[Dictionary]
	for marker: Variant in board.presentation.get("collision_markers", []):
		if marker is Dictionary and _marker_is_visible(board, marker): markers.append(marker)
	for marker: Dictionary in Wind.collision_markers(board):
		if _marker_is_visible(board, marker): markers.append(marker)
	return markers

static func _marker_is_visible(board: Control, marker: Dictionary) -> bool:
	var tile: Vector2i = marker.get("tile", INVALID_TILE)
	return tile.x >= 0 and board._board_tile_is_visible_to_player(tile)

func _refresh_groups(board: Control, markers: Array[Dictionary]) -> void:
	# Isolated canvases can receive one marker at a time. Allocate from the
	# full forecast so all painters use the same centres and numeral bounds.
	if _shown_markers == markers: return
	_shown_markers.assign(markers.duplicate(true))
	_shared_edges.clear()
	_shared_layouts.clear()
	_disc_centers_valid = false
	for marker: Dictionary in markers:
		var tile: Vector2i = marker["tile"]
		var blocked: Vector2i = marker.get("blocked_tile", INVALID_TILE)
		if _contact_edge(board, tile, blocked) < 0: continue
		var key: Vector4i = _edge_key(tile, blocked)
		if not _shared_edges.has(key): _shared_edges[key] = []
		_shared_edges[key].append(marker)

func disc_centers(board: Control, icon_size: float, radius: float) -> PackedVector2Array:
	if _disc_centers_valid: return _disc_centers
	_disc_centers.clear()
	for marker: Dictionary in _shown_markers:
		var tile: Vector2i = marker["tile"]
		var blocked: Vector2i = marker.get("blocked_tile", INVALID_TILE)
		var key: Vector4i = _edge_key(tile, blocked)
		var group: Array = _shared_edges.get(key, [])
		if group.size() < 2:
			_disc_centers.append((placement(board, tile, blocked, icon_size)["rect"] as Rect2).get_center())
		elif not _shared_layouts.has(key):
			_build_shared_layout(board, key, group, icon_size, radius)
	for group: Array in _shared_layouts.values():
		for entry: Dictionary in group:
			_disc_centers.append((entry["rect"] as Rect2).get_center())
	_disc_centers_valid = true
	return _disc_centers

static func tooltip_at(sources: Array, point: Vector2) -> String:
	var nearest: float = INF
	var tooltip: String = ""
	for source: Control in sources:
		if not source.is_visible_in_tree(): continue
		var regions: Array[Dictionary] = source._tooltip_regions
		for index: int in range(regions.size() - 1, -1, -1):
			var region: Dictionary = regions[index]
			if region.get("loop_term") != "collision": continue
			var rect: Rect2 = region["rect"]
			if not region.has("collision_radius"):
				if rect.has_point(point): return str(region["tooltip"])
				continue
			var radius: float = region["collision_radius"]
			var distance: float = rect.get_center().distance_squared_to(point)
			if distance <= radius * radius and distance < nearest:
				nearest = distance
				tooltip = str(region["tooltip"])
	return tooltip

static func _tile_order(a: Vector2i, b: Vector2i) -> bool:
	return a.x < b.x or (a.x == b.x and a.y < b.y)

static func _edge_key(tile: Vector2i, blocked: Vector2i) -> Vector4i:
	if _tile_order(tile, blocked): return Vector4i(tile.x, tile.y, blocked.x, blocked.y)
	return Vector4i(blocked.x, blocked.y, tile.x, tile.y)

func placement_for_marker(board: Control, marker: Dictionary, tile: Vector2i, blocked: Vector2i, icon_size: float, radius: float) -> Dictionary:
	var key: Vector4i = _edge_key(tile, blocked)
	var group: Array = _shared_edges.get(key, [])
	if group.size() < 2: return placement(board, tile, blocked, icon_size)
	if not _shared_layouts.has(key): _build_shared_layout(board, key, group, icon_size, radius)
	for entry: Dictionary in _shared_layouts[key]:
		if is_same(entry["marker"], marker): return entry
	for entry: Dictionary in _shared_layouts[key]:
		if entry["marker"] == marker: return entry
	return placement(board, tile, blocked, icon_size)

func _build_shared_layout(board: Control, key: Vector4i, group: Array, icon_size: float, radius: float) -> void:
	var tile := Vector2i(key.x, key.y)
	var blocked := Vector2i(key.z, key.w)
	var centers: PackedVector2Array = candidate_centers(board, tile, blocked)
	var size: Vector2 = Vector2.ONE * icon_size
	var scores: PackedFloat64Array = _score(centers, size)
	var chosen: PackedVector2Array = EdgeGroup.choose(centers, scores, group.size(), radius * 2.0, SCORE_TIE)
	var min_score: float = INF
	var max_score: float = -INF
	for score: float in scores:
		min_score = minf(min_score, score)
		max_score = maxf(max_score, score)
	# Partition by target tile while retaining submission order for contacts
	# with the same target. Avoid relying on sort_custom's stability.
	var ordered: Array[Dictionary]
	for target: Vector2i in [tile, blocked]:
		for marker: Dictionary in group:
			if marker["tile"] == target: ordered.append(marker)
	var entries: Array[Dictionary]
	for index: int in range(ordered.size()):
		var rect := Rect2(chosen[index] - size * 0.5, size)
		entries.append({"marker": ordered[index], "rect": rect, "fallback": "",
			"min_score": min_score, "max_score": max_score})
	_shared_layouts[key] = entries
	solve_count += entries.size()

func _score(centers: PackedVector2Array, size: Vector2) -> PackedFloat64Array:
	var scores := PackedFloat64Array()
	for center: Vector2 in centers:
		scores.append(Chips.coverage(Rect2(center - size * 0.5, size), _silhouettes))
	return scores

func _contact_edge(_board: Control, tile: Vector2i, blocked: Vector2i) -> int:
	# An off-board blocker is the board's edge wall: still the shared edge.
	if blocked == INVALID_TILE: return -1
	return int(EDGE_BY_DIRECTION.get(blocked - tile, -1))

func candidate_centers(board: Control, tile: Vector2i, blocked: Vector2i) -> PackedVector2Array:
	return _centers(board._tile_polygon(tile), _contact_edge(board, tile, blocked))

func _centers(diamond: PackedVector2Array, contact_edge: int) -> PackedVector2Array:
	var edges: PackedInt32Array = CAMERA_EDGES if contact_edge < 0 else PackedInt32Array([contact_edge])
	var centers := PackedVector2Array()
	for edge: int in edges:
		for sample: int in range(EDGE_SAMPLES):
			var t: float = lerpf(EDGE_MIN, EDGE_MAX, float(sample) / (EDGE_SAMPLES - 1))
			centers.append(diamond[edge].lerp(diamond[edge + 1], t))
	return centers

func get_cached(tile: Vector2i, blocked: Vector2i) -> Dictionary:
	for entry: Dictionary in _shared_layouts.get(_edge_key(tile, blocked), []):
		if entry["marker"]["tile"] == tile: return entry
	return _contacts.get(Vector4i(tile.x, tile.y, blocked.x, blocked.y), {})

func placement(board: Control, tile: Vector2i, blocked: Vector2i, icon_size: float) -> Dictionary:
	var key := Vector4i(tile.x, tile.y, blocked.x, blocked.y)
	var contact_edge: int = _contact_edge(board, tile, blocked)
	var fallback: String = ""
	if blocked == INVALID_TILE: fallback = "invalid_tile"
	elif contact_edge < 0: fallback = "non_neighbour"
	var cached: Dictionary = _contacts.get(key, {})
	if cached.get("fallback") == fallback: return cached
	var centers: PackedVector2Array = _centers(board._tile_polygon(tile), contact_edge)
	var size: Vector2 = Vector2.ONE * icon_size
	var scores: PackedFloat64Array = _score(centers, size)
	var min_score: float = INF
	var max_score: float = -INF
	for score: float in scores:
		min_score = minf(min_score, score)
		max_score = maxf(max_score, score)
	var best_index: int = 0
	var best_distance: int = EDGE_SAMPLES
	for index: int in range(scores.size()):
		@warning_ignore("integer_division")
		var distance: int = absi(index % EDGE_SAMPLES - EDGE_SAMPLES / 2)
		if scores[index] <= min_score + SCORE_TIE and distance < best_distance:
			best_index = index
			best_distance = distance
	var result: Dictionary = {
		"rect": Rect2(centers[best_index] - size * 0.5, size),
		"fallback": fallback,
		"min_score": min_score,
		"max_score": max_score
	}
	_contacts[key] = result
	solve_count += 1
	return result
