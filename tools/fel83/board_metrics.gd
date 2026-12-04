extends RefCounted

const Hud = preload("res://tools/fel83/hud_metrics.gd")
const IntentBadges = preload("res://scripts/intent_badges.gd")
const DragonBodyFx = preload("res://data/dragon_body_fx.json")

static func sample(scene: Control, committed: Dictionary, dimensions: Vector2i, headless: bool) -> Dictionary:
	var board: Control = scene.get("board_view")
	var screen := Rect2(Vector2.ZERO, Vector2(dimensions))
	var hud := Hud.groups(scene, screen)
	var tiles := _tiles(board, screen, committed, hud)
	var presentation: Dictionary = board.get("presentation")
	var badges := IntentBadges.layouts(board, presentation.get("threats_at_rest", {}).get("badges", []))
	var actors := _actors(board, committed, badges, screen, hud, headless)
	var hero: Dictionary = actors["player"]
	var enemy_heights: Array[float]
	var echoes: Array[String]
	for key: String in actors:
		if key != "player" and actors[key]["visible_height_px"] != null:
			enemy_heights.append(actors[key]["visible_height_px"])
	for unit: Dictionary in board.call("_visible_units"):
		if board.call("_unit_is_preview_echo", unit):
			echoes.append(unit["key"])
	enemy_heights.sort()
	var median: Variant = null
	if not enemy_heights.is_empty():
		var middle := enemy_heights.size() >> 1
		median = enemy_heights[middle]
		if enemy_heights.size() % 2 == 0:
			median = (median + enemy_heights[middle - 1]) * 0.5
	return {
		"tile_width_px": board.call("_tile_width"),
		"tiles": tiles,
		"hud": _hud_rows(hud, screen),
		"units": actors,
		"hero_height_px": hero["visible_height_px"],
		"hero_height_pct": _height_pct(hero["visible_height_px"], screen),
		"median_enemy_height_px": median,
		"median_enemy_height_pct": _height_pct(median, screen),
		"median_enemy_sample_count": enemy_heights.size(),
		"smallest_text": Hud.smallest_text(scene, screen, board, badges),
		"preview_echo_keys": echoes,
	}

static func _tiles(board: Control, screen: Rect2, committed: Dictionary, hud: Dictionary) -> Dictionary:
	var grid: Array = committed["grid"]
	var to_screen := board.get_global_transform_with_canvas()
	var screen_poly := _rect_polygon(screen)
	var outside: Array
	var floor_outside: Array
	var floor_count := 0
	var area := 0.0
	var drawn: Array = board.call("_rendered_tiles_in_draw_order")
	for tile: Vector2i in drawn:
		var tile_poly: PackedVector2Array = board.call("_tile_polygon", tile)
		tile_poly.resize(4) # The production diamond repeats its first point.
		var polygon := PackedVector2Array()
		var fully_on_screen := true
		for vertex: Vector2 in tile_poly:
			var point := to_screen * vertex
			polygon.append(point)
			fully_on_screen = fully_on_screen and screen.grow(0.01).has_point(point)
		var is_floor: bool = grid[tile.y][tile.x] in ["stone", "ember", "door"]
		if is_floor: floor_count += 1
		var at := [tile.x, tile.y]
		if not fully_on_screen:
			outside.append(at)
			if is_floor: floor_outside.append(at)
		for clipped: PackedVector2Array in Geometry2D.intersect_polygons(polygon, screen_poly):
			area += _polygon_area(clipped)
		for name: String in hud:
			var group: Dictionary = hud[name]
			for part: Rect2 in group["parts"].values():
				var clipped := part.intersection(screen)
				if clipped.has_area() and not Geometry2D.intersect_polygons(polygon, _rect_polygon(clipped)).is_empty():
					if not group.has("overlap_tiles"): group["overlap_tiles"] = []
					group["overlap_tiles"].append(at)
					break
	return {
		"fully_on_screen": drawn.size() - outside.size(), "total": drawn.size(), "off_screen": outside,
		"floor_fully_on_screen": floor_count - floor_outside.size(), "floor_total": floor_count, "floor_off_screen": floor_outside,
		"projected_area_pct": 100.0 * area / screen.get_area(),
	}

static func _actors(board: Control, combat: Dictionary, badges: Array, screen: Rect2, hud: Dictionary, headless: bool) -> Dictionary:
	var by_key: Dictionary = {"player": {"type": "player"}}
	for enemy: Dictionary in combat["enemies"]:
		if int(enemy["hp"]) > 0: by_key["enemy_%d" % enemy["id"]] = {"type": enemy["type"]}
	var visible: Dictionary = {}
	for unit: Dictionary in board.call("_visible_units"):
		if by_key.has(unit["key"]): visible[unit["key"]] = unit
	var to_screen := board.get_global_transform_with_canvas()
	for key: String in by_key:
		var row: Dictionary = by_key[key]
		row.merge({"rendered": visible.has(key), "body": null, "visible_height_px": null, "intents": {}})
		if not visible.has(key): continue
		var unit: Dictionary = visible[key]
		var center: Vector2 = board.call("_unit_center", unit)
		var sprite: Rect2 = board.call("_unit_texture_draw_rect", unit, center)
		if not headless:
			var alpha_bounds := _alpha_rect(board, unit, sprite)
			if alpha_bounds.has_area():
				var body := to_screen * alpha_bounds
				row["body"] = _visibility(body, screen, hud)
				row["visible_height_px"] = body.intersection(screen).size.y
				row["projected_height_px"] = body.size.y
		# Keep a separately labelled draw rectangle in dry runs. Its
		# transparent padding means it cannot stand in for body pixels.
		row["texture_rect"] = _rect(to_screen * sprite)
	for badge: Dictionary in badges:
		var key: String = badge["key"]
		if by_key.has(key) and float(badge.get("alpha", 1.0)) > 0.0:
			by_key[key]["intents"]["badge"] = _visibility(to_screen * (badge["rect"] as Rect2), screen, hud)
	for entry: Dictionary in board.get("_hud_layout_entries_cache"):
		var key: String = entry["actor_key"]
		var layout: Dictionary = entry.get("layout", {})
		if not by_key.has(key): continue
		var lines: Array = layout.get("line_rects", [])
		for index: int in range(lines.size()):
			var rect: Rect2 = lines[index]
			if rect.has_area():
				by_key[key]["intents"]["detail_%d" % index] = _visibility(to_screen * rect, screen, hud)
	return by_key

static func _alpha_rect(board: Control, unit: Dictionary, draw_rect: Rect2) -> Rect2:
	var texture: Texture2D = board.call("_texture_for_unit", unit)
	if texture == null: return Rect2()
	if DragonBodyFx.data["dragons"].has(unit["type"]):
		var renderer: Node = board.call("unit_cutout_renderer", unit)
		if is_instance_valid(renderer) and renderer.has_method("body_fx_display_texture"):
			texture = renderer.call("body_fx_display_texture", texture)
	if texture is CanvasTexture: texture = texture.diffuse_texture
	if texture == null: return Rect2()
	var image := texture.get_image()
	if image == null or image.is_empty(): return Rect2()
	if image.is_compressed() and image.decompress() != OK: return Rect2()
	var alpha := image.get_used_rect()
	if not alpha.has_area(): return Rect2()
	var factor := draw_rect.size / Vector2(image.get_size())
	return Rect2(draw_rect.position + Vector2(alpha.position) * factor, Vector2(alpha.size) * factor)

static func _visibility(rect: Rect2, screen: Rect2, hud: Dictionary) -> Dictionary:
	var covered_by: Array[String]
	var visible := rect.intersection(screen)
	for name: String in hud:
		for part: Rect2 in hud[name]["parts"].values():
			if visible.intersects(part):
				covered_by.append(name)
				break
	return {
		"rect": _rect(rect), "under_hud": covered_by,
		"off_screen": not screen.grow(0.01).encloses(rect),
		"entirely_off_screen": not visible.has_area(),
	}

static func _hud_rows(hud: Dictionary, screen: Rect2) -> Dictionary:
	var rows: Dictionary = {}
	for name: String in hud:
		var group: Dictionary = hud[name]
		var rect: Rect2 = group["rect"]
		var parts: Dictionary = {}
		for key: String in group["parts"]:
			var part: Rect2 = group["parts"][key]
			parts[key] = {"rect": _rect(part), "area_pct": _area_pct(part, screen)}
		rows[name] = {"rect": _rect(rect), "area_pct": _area_pct(rect, screen),
			"parts": parts, "overlap_tiles": group.get("overlap_tiles", [])}
	return rows

static func _area_pct(rect: Rect2, screen: Rect2) -> float:
	return 100.0 * rect.intersection(screen).get_area() / screen.get_area()

static func _height_pct(value: Variant, screen: Rect2) -> Variant:
	return null if value == null else 100.0 * float(value) / screen.size.y

static func _rect(rect: Rect2) -> Array:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]

static func _rect_polygon(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])

static func _polygon_area(polygon: PackedVector2Array) -> float:
	var twice_area := 0.0
	for index: int in range(polygon.size()):
		twice_area += polygon[index].cross(polygon[(index + 1) % polygon.size()])
	return absf(twice_area) * 0.5
