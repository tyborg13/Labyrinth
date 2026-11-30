extends "res://tools/drr18/live.gd"
## Extend the drr-18 live placement receipt with HUD/shadow parity and the encounter fit matrix.

const BOSS_ID := "noctyrax"
const HERO_FRONT_REST := "res://assets/units/protagonist_cutout/front/front_assembled_rest_v9.png"
const HERO_REAR_REST := "res://assets/units/protagonist_cutout/rear/rear_assembled_rest_v9.png"
const REFLECTION_DIRECTIONS := {
	"front_l": Vector2i.DOWN, "front_r": Vector2i.RIGHT,
	"rear_l": Vector2i.UP, "rear_r": Vector2i.LEFT,
}
const TEST_BOARD := Rect2(0, 0, 1920, 1080)

func _fixture() -> Dictionary:
	return _base.duplicate(true)

func _fight(board: Control, state: Dictionary, baseline: bool) -> Dictionary:
	var samples: Dictionary = await super._fight(board, state, baseline)
	if samples.is_empty():
		return {}
	for view: String in VIEW_OFFSETS:
		var actor: Dictionary = _submit(board, state, _boss(state), view)
		var point: Vector2 = board.get_global_transform_with_canvas() * Vector2(board.call("_tile_center", actor["pos"]))
		var hover := InputEventMouseMotion.new()
		hover.position = point
		hover.global_position = point
		_surface.push_input(hover, true)
		await _frame()
		board.call("enemy_intent_visual_global_rect", actor["key"])
		samples[view]["intent_lines"] = _intent_lines(board, actor["key"])
		samples[view]["footprint"] = _footprint_outline(board, actor)
	var path: String = _arg(OS.get_cmdline_user_args(), "--bounds")
	var bounds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var reach: Dictionary = _fit(board, state, bounds["clips"])
	var origin: Vector2 = board.get_global_transform_with_canvas() * Vector2(board.call("_board_origin"))
	var pixel_scales: Dictionary = {}
	for kind: String in ["player", "vyraketh", "tharokh", "iskaldra", "vaeloryx", "zekarion", BOSS_ID]:
		pixel_scales[kind] = board.call("source_pixel_scale_for_type", kind)
	var witness: FileAccess = FileAccess.open(_arg(OS.get_cmdline_user_args(), "--geometry"), FileAccess.WRITE)
	if reach.is_empty() or witness == null:
		return {}
	witness.store_string(JSON.stringify({
		"fit": reach,
		"frame": {"origin": [origin.x, origin.y], "width": board.call("_tile_width")},
		"density": pixel_scales,
		"hero_height": _hero_height(board, state),
		"encounter_placement": _encounter_placement(board, state),
		"action_bounds": _rect_values(ActorPresentation.ACTION_BOUNDS[BOSS_ID]),
	}, "\t", true, true))
	witness.close()
	return samples

func _intent_lines(board: Control, key: String) -> Array:
	var lines: Array = []
	for entry: Dictionary in board.get("_hud_layout_entries_cache"):
		if entry.get("actor_key") != key:
			continue
		for rect: Rect2 in entry["layout"].get("line_rects", []):
			lines.append(_rect_values(board.call("_visual_rect_to_global", rect)))
	return lines

func _footprint_outline(board: Control, actor: Dictionary) -> Array:
	var points := PackedVector2Array()
	for tile: Vector2i in board.call("_unit_footprint_tiles", actor):
		var polygon: PackedVector2Array = board.call("_tile_polygon", tile)
		points.append_array(polygon)
	var outline: Array = []
	var to_screen: Transform2D = board.get_global_transform_with_canvas()
	for point: Vector2 in Geometry2D.convex_hull(points):
		var screen: Vector2 = to_screen * point
		outline.append([screen.x, screen.y])
	return outline

func _encounter_placement(board: Control, state: Dictionary) -> Dictionary:
	var rows: Dictionary = {}
	for view: String in VIEW_OFFSETS:
		var snapshot: Dictionary = state.duplicate(true)
		snapshot["player"]["pos"] = (_boss(snapshot)["pos"] as Vector2i) + VIEW_OFFSETS[view]
		_scene.set("_combat_state", snapshot)
		_scene.call("_render_board_state", snapshot, {})
		for unit: Dictionary in board.call("_visible_units"):
			if unit["type"] == BOSS_ID:
				continue
			var key: String = unit["key"]
			if not rows.has(key):
				rows[key] = {}
			var entry: Dictionary = _placement(board, unit)
			entry["type"] = unit["type"]
			rows[key][view] = entry
	return rows

func _roster(board: Control, state: Dictionary) -> Dictionary:
	var roster: Dictionary = super._roster(board, state)
	if roster.is_empty():
		return {}
	roster["player"] = {}
	for view: String in VIEW_OFFSETS:
		_submit(board, state, _boss(state), view)
		for unit: Dictionary in board.call("_visible_units"):
			if unit["type"] == "player":
				roster["player"][view] = _placement(board, unit)
	return roster

func _placement(board: Control, unit: Dictionary) -> Dictionary:
	var row: Dictionary = super._placement(board, unit)
	var center: Vector2 = board.call("_unit_center", unit)
	var to_screen: Transform2D = board.get_global_transform_with_canvas()
	row["health_bar"] = _rect_values(to_screen * Rect2(board.call("_unit_health_bar_rect", unit, center)))
	row["hud_clear"] = _rect_values(to_screen * Rect2(board.call("_enemy_hud_actor_clear_rect", unit, center)))
	row["intent"] = _rect_values(board.call("enemy_intent_visual_global_rect", unit["key"]))
	if unit["type"] != BOSS_ID:
		row["shadow"] = _shadow(board, unit, false)
		row["shadow"]["polygons"] = _shadow_polygons(board, unit, center, to_screen)
	return row

func _shadow_polygons(board: Control, unit: Dictionary, center: Vector2, to_screen: Transform2D) -> Array:
	var rear: Node = board.call("_production_rear_renderer", unit)
	var texture: Texture2D = board.call("_unit_shadow_texture", unit, rear)
	if texture == null:
		return []
	var draw: Rect2 = board.call("_unit_shadow_texture_rect", unit, center, texture, rear)
	var reflected: bool = rear != null and bool(rear.get("mirrored"))
	var rows: Array = []
	for geometry: Dictionary in board.call("_unit_shadow_draw_geometry", texture, draw, unit["type"], reflected):
		var polygons: Array = []
		for name: String in ["hard", "soft"]:
			var points: Array = []
			for point: Vector2 in geometry[name]:
				var screen: Vector2 = to_screen.basis_xform(point)
				points.append([screen.x, screen.y])
			polygons.append(points)
		rows.append(polygons)
	return rows

func _hero_height(board: Control, state: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for view: String in VIEW_OFFSETS:
		_submit(board, state, _boss(state), view)
		for unit: Dictionary in board.call("_visible_units"):
			if unit["type"] != "player":
				continue
			var renderer: Node = board.call("unit_cutout_renderer", unit)
			var path: String = HERO_REAR_REST if renderer.get("facing") == "rear" else HERO_FRONT_REST
			var rest: Image = Image.load_from_file(path)
			var draw: Rect2 = board.call("_unit_draw_rect", unit)
			var screen: Rect2 = board.get_global_transform_with_canvas() * draw
			result[view] = rest.get_used_rect().size.y * screen.size.y / rest.get_height()
	return result

func _fit(board: Control, state: Dictionary, clips: Dictionary) -> Dictionary:
	var enemy: Dictionary = _boss(state)
	var origin: Vector2i = enemy["pos"]
	var grid: Array = state["grid"]
	# Ignore temporary blockers when collecting reachability. This covers
	# paths available after the hero and acolytes move out of the way.
	var reachable: Array[Vector2i] = Combat.new()._reachable_enemy_anchor_tiles(
		state, enemy, grid.size() * (grid[0] as Array).size(), {}, Vector2i(-999, -999))
	reachable.append(origin)
	var overlay: Control = _scene.get("_boss_health_overlay")
	var frame: Control = _scene.get("_boss_health_frame")
	var banner: Control = _scene.get("action_banner")
	var limit: float = maxf(overlay.get_global_rect().end.y, frame.get_global_rect().end.y)
	if banner != null and banner.is_visible_in_tree():
		limit = maxf(limit, banner.get_global_rect().end.y)
	var viewport: Rect2 = TEST_BOARD.intersection(Rect2(0, limit, SIZE.x, SIZE.y - limit))
	var result := {"worst_top": INF, "body_top": INF, "limit": limit, "violations": [], "tiles": reachable.size()}
	_scene.set("_combat_state", state)
	for tile: Vector2i in reachable:
		var with_tile: Dictionary = state.duplicate(true)
		var dragon: Dictionary = _boss(with_tile)
		dragon["pos"] = tile
		# Use actual renderer-facing paths at each legal origin. The real
		# roster stays mounted and drives the encounter's frozen frame.
		for view: String in REFLECTION_DIRECTIONS:
			var key: String = "enemy_%d" % dragon["id"]
			_scene.call("_render_board_state", with_tile, {"umbra_action_visible_actor_keys": [key],
				"expanded_enemy_actor_keys": [key],
				"noctyrax_motion": {key: {"clip": "claw", "direction": REFLECTION_DIRECTIONS[view], "phase": 0.0}}})
			var actor: Dictionary = {}
			for unit: Dictionary in board.call("_visible_units"):
				if unit["type"] == BOSS_ID:
					actor = unit
					break
			if actor.is_empty() or not _facing_matches(board, actor, view):
				push_error("Fit could not pose Noctyrax at %s in %s" % [tile, view])
				return {}
			var center: Vector2 = board.call("_unit_center", actor)
			var rect: Rect2 = board.call("_unit_draw_rect", actor)
			var to_screen: Transform2D = board.get_global_transform_with_canvas()
			var front_scale: float = board.call("source_pixel_scale_for_type", BOSS_ID)
			var facing: String = view.get_slice("_", 0)
			var hud: Rect2 = board.call("enemy_intent_visual_global_rect", actor["key"])
			if not hud.has_area():
				push_error("Fit could not measure expanded intent at %s in %s" % [tile, view])
				return {}
			_fit_record(result, hud, viewport, tile, view, "intent")
			for clip: String in clips[facing]:
				var extent: Array = clips[facing][clip]
				var low: Vector2 = Vector2(float(extent[0][0]), float(extent[0][1]))
				var high: Vector2 = Vector2(float(extent[1][0]), float(extent[1][1]))
				if view.ends_with("_r"):
					var left: float = -high.x
					high.x = -low.x
					low.x = left
				var body: Rect2 = to_screen * Rect2(center + low * front_scale, (high - low) * front_scale)
				_fit_record(result, body, viewport, tile, view, clip)
			if not rect.has_area():
				return {}
	return result

func _fit_record(result: Dictionary, rect: Rect2, viewport: Rect2, tile: Vector2i, view: String, label: String) -> void:
	var witness := {"tile": [tile.x, tile.y], "view": view, "label": label, "rect": _rect_values(rect)}
	if rect.position.y < float(result["worst_top"]):
		result["worst_top"] = rect.position.y
		result["worst"] = witness
	if label != "intent" and rect.position.y < float(result["body_top"]):
		result["body_top"] = rect.position.y
		result["body_worst"] = witness
	if not viewport.encloses(rect):
		var overlap: float = maxf(maxf(viewport.position.y - rect.position.y, rect.end.y - viewport.end.y),
			maxf(viewport.position.x - rect.position.x, rect.end.x - viewport.end.x))
		witness["overlap"] = overlap
		result["violations"].append(witness)
