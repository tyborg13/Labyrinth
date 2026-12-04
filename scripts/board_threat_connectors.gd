extends RefCounted
## One baked arc per visible connected part of an airborne attack's coverage.
## The arc host sits before the effects and HUD.

const PaintSlot = preload("res://scripts/threat_connector_paint.gd")
const Style = preload("res://scripts/threat_connector_style.gd")
const Kinds = preload("res://scripts/threat_intent_kinds.gd")
const Arc = preload("res://scripts/threat_connector_arc.gd")
const FootprintClip = preload("res://scripts/threat_connector_footprint.gd")
const Areas = preload("res://scripts/boss_area_rules.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Bramble = preload("res://scripts/enemy_mechanics/bramble.gd")
const MarkedStrike = preload("res://scripts/enemy_mechanics/marked_strike.gd")
const FOCUS_KEY := "threat_connector_focus"
const ALL_KEY := "threat_connector_show_all"
const NEIGHBORS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const KEYLINE := 0
const GLOW := 1
const CORE := 2
const PASS_COUNT := 3
# Widening can emit several vertices along one straight edge. Keep the
# triangulation lean at a precision well below a raster subpixel.
const WIDENED_EDGE_EPSILON_PX := 0.001

var air: PaintSlot
var parts_by_key: Dictionary = {}
var rebuilds: int
# Cumulative native triangle-array commands, for the arc host.
var draw_submissions: Dictionary = {}

var _additive := CanvasItemMaterial.new()
var _coverage: Dictionary = {}
var _groups: Dictionary = {}
var _projection_inputs: Vector2 = Vector2.ZERO
# Baked airborne target tiles map to the occupant key, or "" at floor level.
var _arc_landing_keys: Dictionary = {}
var _isolation: Dictionary = {}
var _paint_alpha: Dictionary = {}
var _sliding: Dictionary = {}
var _alpha_targets: Dictionary = {}
var _tweens: Dictionary = {}
var _selected: Array
var _reduced_motion: bool
var _show_all: bool

func attach(board: Control) -> void:
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	air = PaintSlot.new()
	air.name = "ThreatConnectorArcs"
	air.configure("air", _paint_alpha, _additive, draw_submissions)
	board.add_child(air)

func sync(board: Control, sources_changed: bool = false) -> void:
	var coverage: Dictionary = board._floor_threat_coverage
	var groups: Dictionary = _groups
	if sources_changed or not is_same(coverage, _coverage):
		_coverage = coverage
		groups = _source_groups(board, coverage)
	if groups.is_empty() and _groups.is_empty(): return
	_sync_transit(board.presentation)
	var width: float = board._tile_width()
	var origin: Vector2 = board._board_origin() - Vector2(0.0, width * 0.25)
	var projection_inputs := Vector2(width, board._navigation_zoom)
	air.position = origin
	if groups != _groups or projection_inputs != _projection_inputs or (
		not _arc_landing_keys.is_empty() and _arc_landing_changed(board)
	):
		_groups = groups
		_projection_inputs = projection_inputs
		_rebuild(board)
		sync_visibility(board.presentation, board._intent_playback_locked, true)
	else:
		sync_visibility(board.presentation, board._intent_playback_locked)

func sync_visibility(shown: Dictionary, playback_locked: bool, rebuilt: bool = false) -> void:
	var selected: Array = shown.get(FOCUS_KEY, shown.get("isolated_enemy_actor_keys", []))
	if playback_locked: selected = []
	# Playback submissions omit the Details flag. Retain the last stage's
	# choice until the interactive presentation takes ownership again.
	var show_all: bool = bool(shown.get(ALL_KEY, shown.get("show_all_enemy_intents", playback_locked and _show_all)))
	var reduced: bool = bool(shown.get("reduced_motion", false))
	if rebuilt or show_all != _show_all or selected != _selected or reduced != _reduced_motion:
		_show_all = show_all
		_sync_isolation(selected, reduced)

static func _source_groups(board: Control, coverage: Dictionary) -> Dictionary:
	var by_source: Dictionary = {}
	var members: Dictionary = coverage.get("connector_members", {})
	for tile: Vector2i in members:
		for key: String in members[tile]:
			(by_source.get_or_add(key, {}) as Dictionary)[tile] = members[tile][key]
	var groups: Dictionary = {}
	var state: Dictionary = board.combat_state
	var shown: Dictionary = board.presentation
	var visible_ids: Array = shown.get("visible_enemy_ids", [])
	for mark: Dictionary in board.BurrowView.marks(state):
		var key: String = "enemy_%d" % int(mark["enemy_id"])
		_add_held_tiles(board, by_source.get_or_add(key, {}), [mark["tile"]], mark["declaring_intent_id"])
	for enemy: Dictionary in state.get("enemies", []):
		var id: int = int(enemy.get("id", -1))
		var key: String = "enemy_%d" % id
		if int(enemy.get("hp", 0)) <= 0: continue
		var covered: Dictionary = by_source.get(key, {})
		_add_held_tiles(board, covered, board.IcefallView.held_tiles(state, enemy), MarkedStrike.warning_intent_id(enemy, false))
		if covered.is_empty(): continue
		# The pending wall keeps the marking mechanic even after the Weaver
		# picks a new move. Its tiles are already in the announced floor rows.
		for tile: Vector2i in Areas.pending_wall_tiles(state, enemy):
			if covered.has(tile): covered[tile] = [covered[tile][0], Kinds.KINDS.get(Areas.pending_wall_intent_id(enemy), "")]
		var intent: Dictionary = Bramble.presentation_intent(state, enemy, enemy.get("intent", {}))
		var by_kind: Dictionary = {}
		var orders: Dictionary = {}
		for tile: Vector2i in covered:
			var stamp: Array = covered[tile]
			var travel: String = Kinds.KINDS.get(intent.get("id", ""), "") if stamp[1] == null else stamp[1]
			# Ground coverage still invalidates the shared arc bake. Changes
			# there can coincide with a new pose for an otherwise unchanged arc.
			if travel == Kinds.NONE or not Kinds.TRAVEL_KINDS.has(travel): continue
			(by_kind.get_or_add(travel, {}) as Dictionary)[tile] = stamp[0]
			(orders.get_or_add(travel, []) as Array).append(tile)
		if by_kind.is_empty(): continue
		groups[key] = {"tiles_by_kind": by_kind, "orders": orders, "position": enemy["pos"],
			"footprint": board._resolved_unit_footprint(enemy),
			"hidden": shown.has("visible_enemy_ids") and not visible_ids.has(id)}
	return groups

static func _add_held_tiles(board: Control, covered: Dictionary, tiles: Array, intent_id: String) -> void:
	for tile: Vector2i in tiles:
		if not preload("res://scripts/threat_tiles.gd").visible_at(board, tile): continue
		var alpha: float = covered.get(tile, [1.0])[0]
		covered[tile] = [alpha, Kinds.KINDS.get(intent_id, "")]

func _rebuild(board: Control) -> void:
	rebuilds += 1
	parts_by_key.clear()
	_arc_landing_keys.clear()
	var arc_commands: Array = _passes()
	var width: float = _projection_inputs.x
	var projection := Transform2D(Vector2(width * 0.5, width * 0.25), Vector2(-width * 0.5, width * 0.25), Vector2.ZERO)
	var inverse: Transform2D = projection.affine_inverse()
	var zoom: float = _projection_inputs.y
	for key: String in _groups:
		var group: Dictionary = _groups[key]
		for kind: String in group["tiles_by_kind"]:
			_build_group(board, key, group, kind, projection, inverse, zoom, arc_commands)
	air.submit(arc_commands)

static func kind_at_target(kind: String, bounds: Rect2, target: Vector2) -> String:
	if not Style.CONNECTOR_KINDS.has(kind) or Style.inside_large_footprint(bounds, target): return ""
	return kind

func _build_group(board: Control, key: String, group: Dictionary, kind: String, projection: Transform2D,
		inverse: Transform2D, zoom: float, arc_commands: Array) -> void:
	if not Style.CONNECTOR_KINDS.has(kind): return
	var hidden: bool = group["hidden"]
	var alphas: Dictionary = group["tiles_by_kind"][kind]
	var footprint: Vector2i = group["footprint"]
	var bounds := Rect2(Vector2(group["position"]), Vector2(footprint))
	var center: Vector2 = bounds.get_center()
	var footprint_size: float = sqrt(footprint.x * footprint.y)
	for part: Array in connected_parts(alphas):
		var group_alpha: float = 0.0
		for tile: Vector2i in part: group_alpha = maxf(group_alpha, alphas[tile])
		if group_alpha <= 0.0: continue
		var target: Vector2 = _nearest(part, _centroid(part))
		if kind_at_target(kind, bounds, target).is_empty(): continue
		var shapes: Array[Dictionary] = _build_arc(board, key, center, target, footprint_size, projection, zoom, hidden)
		var parts: Array = parts_by_key.get_or_add(key, [])
		parts.append({"kind": kind, "tiles": part, "shapes": shapes, "alpha": group_alpha})
		var paint: Array = _paint(key, shapes, group_alpha, zoom, not hidden)
		if hidden:
			for pass_index: int in PASS_COUNT:
				for command: Array in paint[pass_index]:
					for piece: PackedVector2Array in FootprintClip.outside(command[1], bounds, projection, inverse):
						arc_commands[pass_index].append([key, piece, command[2]])
		else:
			for pass_index: int in PASS_COUNT: arc_commands[pass_index].append_array(paint[pass_index])

func _build_arc(board: Control, key: String, center: Vector2, target: Vector2, footprint_size: float,
		projection: Transform2D, zoom: float, hidden: bool) -> Array[Dictionary]:
	var end: Vector2 = projection * target
	var tile_height: float = _projection_inputs.x * 0.5
	if hidden:
		return Arc.build(projection * center, end, footprint_size, tile_height, zoom, true)
	var units: Array[Dictionary] = board._visible_units()
	var attacker: Dictionary
	for unit: Dictionary in units:
		if unit.get("key", "") == key and _is_live_arc_unit(unit):
			attacker = unit
			break
	if attacker.is_empty():
		return Arc.build(projection * center, end, footprint_size, tile_height, zoom, false)
	var target_tile := Vector2i(target.floor())
	var occupant: Dictionary = _landing_occupant(board, units, target_tile)
	_arc_landing_keys[target_tile] = occupant.get("key", "")
	var offset: Vector2 = air.position
	if not occupant.is_empty():
		var feet: Vector2 = _rest_feet(board, occupant)
		end = Vector2(feet.x, board._unit_art_top_y(occupant, feet) - Style.ARC_LAND_HEAD_GAP_PX * zoom) - offset
	var feet: Vector2 = _rest_feet(board, attacker)
	var used: Rect2 = board._texture_used_draw_rect(board._unit_hud_anchor_texture(attacker),
		board._unit_draw_rect_for_center(attacker, feet))
	var lean: float = signf(end.x - (feet.x - offset.x)) * Style.ARC_ORIGIN_LEAN * used.size.x * 0.5
	var start := Vector2(feet.x + lean, board._unit_art_top_y(attacker, feet) - Style.ARC_ORIGIN_HEAD_GAP_PX * zoom)
	return Arc.build(start - offset, end, footprint_size, tile_height, zoom, false, null, true)

func _arc_landing_changed(board: Control) -> bool:
	var units: Array[Dictionary] = board._visible_units()
	for tile: Vector2i in _arc_landing_keys:
		if _landing_occupant(board, units, tile).get("key", "") != _arc_landing_keys[tile]:
			return true
	return false

static func _landing_occupant(board: Control, units: Array[Dictionary], tile: Vector2i) -> Dictionary:
	for unit: Dictionary in units:
		var key: String = unit.get("key", "")
		if key.begins_with("enemy") or not unit.has("pos") or not _is_live_arc_unit(unit): continue
		if Rect2i(unit["pos"], board._resolved_unit_footprint(unit)).has_point(tile):
			return unit
	return {}

static func _is_live_arc_unit(unit: Dictionary) -> bool:
	return int(unit.get("hp", 0)) > 0 and not bool(unit.get("death_animation", false)) \
		and not bool(unit.get("preview", false)) and unit.get("role", "") != "illusion_preview"

static func _rest_feet(board: Control, unit: Dictionary) -> Vector2:
	# A rebuild during a slide still bakes the settled tile, even while the
	# presentation is overriding the actor's feet for its moving sprite.
	if not (board.presentation.get("unit_world_positions", {}) as Dictionary).has(unit["key"]):
		return board._unit_center(unit)
	var feet: Vector2 = board.world_position_for_unit_origin(unit, unit["pos"])
	if board.MaquettePresentation.handles(unit["type"]):
		return preload("res://scripts/maquette_cutout_runtime/pixel_presentation.gd").board_center(board, unit, feet)
	return feet

static func connected_parts(members: Dictionary) -> Array[Array]:
	var remaining: Dictionary = members.duplicate()
	var ordered: Array = members.keys()
	var order: Dictionary = {}
	for i: int in ordered.size(): order[ordered[i]] = i
	var parts: Array[Array]
	for tile: Vector2i in ordered:
		if not remaining.erase(tile): continue
		var part: Array[Vector2i]
		part.append(tile)
		var index: int = 0
		while index < part.size():
			for step: Vector2i in NEIGHBORS:
				var neighbor: Vector2i = part[index] + step
				if remaining.erase(neighbor): part.append(neighbor)
			index += 1
		part.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return order[a] < order[b])
		parts.append(part)
	parts.sort_custom(func(a: Array, b: Array) -> bool:
		return a.size() > b.size() if a.size() != b.size() else order[a[0]] < order[b[0]])
	parts.resize(mini(parts.size(), Style.MAX_PARTS))
	return parts

static func _centroid(tiles: Array) -> Vector2:
	var sum := Vector2.ZERO
	for tile: Vector2i in tiles: sum += Vector2(tile) + Vector2.ONE * 0.5
	return sum / tiles.size()

static func _nearest(tiles: Array, point: Vector2) -> Vector2:
	var nearest: Vector2
	var best: float = INF
	for tile: Vector2i in tiles:
		var center: Vector2 = Vector2(tile) + Vector2.ONE * 0.5
		var distance: float = center.distance_squared_to(point)
		if distance >= best: continue
		best = distance
		nearest = center
	return nearest

static func _passes() -> Array:
	return [[], [], []]

static func _paint(key: String, shapes: Array[Dictionary], group_alpha: float, zoom: float,
		compact_edges: bool = false) -> Array:
	var ink: Array = Style.ARC_KEYLINE
	var result: Array = _passes()
	for shape: Dictionary in shapes:
		var polygon: PackedVector2Array = shape["polygon"]
		if Geometry2D.triangulate_polygon(polygon).is_empty(): continue
		var alpha: float = group_alpha * float(shape["alpha"])
		_add_widened(result[KEYLINE], key, polygon, ink[0] * zoom, Color(Palette.THREAT_INK, ink[1] * alpha), compact_edges)
		for pass_style: Array in Style.ARC_GLOW:
			_add_widened(result[GLOW], key, polygon, pass_style[0] * zoom, Color(Palette.THREAT_GLOW, pass_style[1] * alpha), compact_edges)
		result[CORE].append([key, polygon, Color(Palette.THREAT_RIM, Style.ARC_CORE_ALPHA * alpha)])
	return result

static func _add_widened(commands: Array, key: String, polygon: PackedVector2Array, width: float, color: Color,
		compact_edges: bool) -> void:
	for widened: PackedVector2Array in Geometry2D.offset_polygon(polygon, width * 0.5, Geometry2D.JOIN_ROUND):
		if compact_edges: _compact_widened_edges(widened)
		if not Geometry2D.triangulate_polygon(widened).is_empty(): commands.append([key, widened, color])

static func _compact_widened_edges(polygon: PackedVector2Array) -> void:
	var i: int = 0
	while i < polygon.size() and polygon.size() > 3:
		var point: Vector2 = polygon[i]
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, polygon[i - 1], polygon[(i + 1) % polygon.size()])
		if point.distance_squared_to(closest) <= WIDENED_EDGE_EPSILON_PX * WIDENED_EDGE_EPSILON_PX:
			polygon.remove_at(i)
		else:
			i += 1

func _sync_isolation(selected: Array, reduced: bool) -> void:
	_selected = selected.duplicate()
	_reduced_motion = reduced
	for key: String in _isolation.keys():
		if parts_by_key.has(key): continue
		_stop_tween(key)
		_isolation.erase(key)
		_paint_alpha.erase(key)
		_alpha_targets.erase(key)
	for key: String in parts_by_key:
		var target: float = Style.FOCUSED_ALPHA if _show_all or selected.has(key) else Style.ISOLATED_OUT_ALPHA
		if reduced or not _isolation.has(key):
			_stop_tween(key)
			_set_source_alpha(target, key)
		elif target != float(_alpha_targets.get(key, Style.FOCUSED_ALPHA)):
			_stop_tween(key)
			var tween: Tween = air.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tween.tween_method(_set_source_alpha.bind(key), float(_isolation[key]), target, Style.ISOLATION_SECONDS)
			_tweens[key] = tween
		_alpha_targets[key] = target

func _stop_tween(key: String) -> void:
	var tween: Tween = _tweens.get(key)
	if tween != null and tween.is_valid(): tween.kill()
	_tweens.erase(key)

func _set_source_alpha(alpha: float, key: String) -> void:
	if _isolation.get(key, Style.FOCUSED_ALPHA) == alpha and _isolation.has(key): return
	_isolation[key] = alpha
	_apply_paint_alpha(key)

func _sync_transit(shown: Dictionary) -> void:
	# Wind's short slide predates the playback roster and publishes HUD landing tiles.
	var moving: Array = shown.get("forced_slide_actors", (shown.get("forced_hud_tiles", {}) as Dictionary).keys())
	var snapped: Array = shown.get("forced_connector_transit", [])
	if moving.is_empty() and snapped.is_empty() and _sliding.is_empty(): return
	var settled: Array = shown.get("forced_resting_actors", [])
	var next: Dictionary = {}
	for key: String in snapped: next[key] = true
	if not bool(shown.get("reduced_motion", false)):
		for key: String in moving:
			if not settled.has(key): next[key] = true
	if next == _sliding: return
	var previous: Dictionary = _sliding
	_sliding = next
	for key: String in previous:
		if not next.has(key): _apply_paint_alpha(key)
	for key: String in next:
		if not previous.has(key): _apply_paint_alpha(key)

func _apply_paint_alpha(key: String) -> void:
	if not _isolation.has(key): return
	var alpha: float = 0.0 if _sliding.has(key) else float(_isolation.get(key, Style.FOCUSED_ALPHA))
	_paint_alpha[key] = alpha
	air.set_alpha(key, alpha)
