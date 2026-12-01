extends "res://tools/drr24/merge_parity.gd"
## Reuse the six live fight receipts and support Vaeloryx's pre-merge shadow path.

const VAELORYX_FRONT := "res://assets/units/vaeloryx_cutout/front/rest.png"

func _install(state: Dictionary) -> void:
	super._install(state)
	if _dragon != "vaeloryx":
		return
	var board: Control = _scene.get("board_view")
	var tile: Vector2i = _boss(state)["pos"]
	var point: Vector2 = board.get_global_transform_with_canvas() * Vector2(board.call("_tile_center", tile))
	var hover := InputEventMouseMotion.new()
	hover.position = point
	hover.global_position = point
	_surface.push_input(hover, true)

func _measure(board: Control, unit: Dictionary, pose: Dictionary) -> Dictionary:
	var row: Dictionary = super._measure(board, unit, pose)
	if _dragon == "vaeloryx" and pose["facing"] == "front" and pose["mirrored"]:
		row["painted_texels_under_intent"] = _painted_texels_under_intent(board, unit["key"], row["rect"])
	return row

func _measure_shadow(board: Control, unit: Dictionary, center: Vector2, body: Rect2, pose: Dictionary) -> Dictionary:
	var row: Dictionary = super._measure_shadow(board, unit, center, body, pose)
	if not board.has_method("_vaeloryx_rear_hud_renderer"):
		return row
	var rear: Node = board.call("_vaeloryx_rear_hud_renderer", unit)
	if rear == null:
		return row
	var texture: Texture2D = board.call("_unit_shadow_texture", unit, rear)
	var rect: Rect2 = board.call("_unit_shadow_texture_rect", unit, center, texture, rear)
	var geometry: Array = board.call("_unit_shadow_draw_geometry", texture, rect, _dragon, pose["mirrored"])
	row["texture"] = Shadow.source_path(texture)
	row["rect"] = rect
	row["origin"] = center + Vector2(0.0, float(board.call("_tile_height")) * board.UNIT_SHADOW_FOOT_OFFSET_Y_RATIO)
	row["silhouette"] = var_to_str(geometry).sha256_text()
	return row

func _painted_texels_under_intent(board: Control, key: String, body: Rect2) -> int:
	var lines: Array[Rect2]
	for entry: Dictionary in board.get("_hud_layout_entries_cache"):
		if entry.get("actor_key") == key:
			for line: Rect2 in entry["layout"].get("line_rects", []):
				lines.append(board.call("_visual_rect_to_global", line))
			break
	var painted: Image = Image.load_from_file(VAELORYX_FRONT)
	if lines.is_empty() or painted == null or painted.is_empty():
		push_error("Missing expanded Vaeloryx intent or front rest")
		return -1
	var scale_px: Vector2 = body.size / Vector2(painted.get_size())
	var overlap: int = 0
	var used: Rect2i = painted.get_used_rect()
	for y: int in range(used.position.y, used.end.y):
		for x: int in range(used.position.x, used.end.x):
			if painted.get_pixel(x, y).a == 0.0:
				continue
			var point: Vector2 = body.position + Vector2(painted.get_width() - x - 0.5, y + 0.5) * scale_px
			for line: Rect2 in lines:
				if line.has_point(point):
					overlap += 1
					break
	return overlap
