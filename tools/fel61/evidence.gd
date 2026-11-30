extends RefCounted

const GLYPH_ALPHA_THRESHOLD: float = 0.5

const Type = preload("res://scripts/ui_typography.gd")
const Contour = preload("res://scripts/board_contour_text.gd")
const FloatingText = preload("res://scripts/floating_combat_text.gd")

var board: Control
var intents: Dictionary = {}
var popups: Array[Dictionary]

func intent(canvas: Control, layout: Dictionary, paint: bool) -> void:
	if canvas != board and canvas._render_instrumentation_owner != board: return
	var key: String = str(layout.get("actor_key", ""))
	if not key.is_empty(): intents[key] = {"canvas": weakref(canvas), "layout": layout, "paint": paint}

func popup(canvas: Control, placed: Dictionary) -> void:
	if canvas == board or canvas._render_instrumentation_owner == board: popups.append(placed)

func observe_native_frame() -> void:
	intents.clear()
	popups.clear()
	for record: Dictionary in board._aim_focus.canvases.values():
		if not bool(record.get("hud", false)) or not is_instance_valid(record.get("canvas")): continue
		var canvas: Control = record["canvas"]
		if not canvas.is_visible_in_tree() or canvas._render_slice_ops.is_empty(): continue
		var operation: Array = canvas._render_slice_ops[0]
		if operation[0] != "_draw_enemy_intent_layout": continue
		var unit: Dictionary = record["unit"]
		intent(canvas, operation[1][0], not board._closed_enemy_move_text_keys.has(unit.get("key", "")))
	if (board.presentation.get("floating_texts", []) as Array).is_empty(): return
	var effects: Control = board._effects_render_layer
	if not is_instance_valid(effects): return
	for canvas: Control in effects._layer_slices.canvases:
		if canvas.is_visible_in_tree(): popups.append_array(canvas._floating_text_last_layout)
	popups.append_array(effects._floating_text_last_layout)

func move_text(key: String) -> String:
	var entry: Dictionary = intents.get(key, {})
	if not entry.is_empty() and entry["paint"]:
		var canvas: Control = entry["canvas"].get_ref()
		if is_instance_valid(canvas) and canvas.is_visible_in_tree(): return "DRAWN"
	return "HIDDEN"

func overlap_px(key: String, placed: Dictionary) -> int:
	var layout: Dictionary = intents[key]["layout"]
	var entry: Dictionary = placed["entry"]
	var font: Font = placed["font"]
	var size: int = int(entry.get("font_size", 16))
	var scale: float = placed["font_scale"]
	var origin: Vector2 = placed["origin"] + placed.get("layout_offset", Vector2.ZERO)
	var inset: float = placed["glyph_inset"]
	if (placed["icon_rect"] as Rect2).has_area(): inset += float(placed["icon_advance"])
	var number: Dictionary = _glyph_pixels(font, str(entry["text"]), size, origin + Vector2(inset * scale, 0), scale)
	var number_offsets: Array[Vector2]
	number_offsets.append_array(FloatingText.outline_offsets(int(entry.get("outline_size", 2))))
	number_offsets.append(entry.get("shadow_offset", Vector2.ZERO))
	number = _with_contour(number, number_offsets, scale)
	var rows: Array = layout["line_rects"]
	var title_rect: Rect2 = rows[0]
	var title_x: float = 8.0 if layout["side"] == "left" else 2.0
	var title_origin: Vector2 = title_rect.position + Vector2(title_x, 32.0)
	var title: Dictionary = _glyph_pixels(Type.display_font(), layout["intent_name"], board.INTENT_POPUP_TITLE_FONT_SIZE, title_origin, 1.0)
	var title_offsets: Array[Vector2]
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2.ONE]:
		title_offsets.append(direction * Contour.OUTLINE_SIZE)
	title_offsets.append(Contour.SHADOW_OFFSET)
	title = _with_contour(title, title_offsets, 1.0)
	# For rows, use the occupied token rectangles rather than the surrounding
	# contour. The title uses traced glyphs, including its outline and shadow.
	var row_rects: Array[Rect2]
	for index: int in range(1, rows.size()): row_rects.append(rows[index])
	var count: int = 0
	for pixel: Vector2i in number:
		if title.has(pixel) or _inside_rows(pixel, row_rects): count += 1
	return count

func _with_contour(fill: Dictionary, offsets: Array[Vector2], scale: float) -> Dictionary:
	var result: Dictionary = fill.duplicate()
	var shifts: Dictionary = {}
	for offset: Vector2 in offsets: shifts[Vector2i((offset * scale).round())] = true
	for shift: Vector2i in shifts:
		for pixel: Vector2i in fill: result[pixel + shift] = true
	return result

func _inside_rows(pixel: Vector2i, rows: Array[Rect2]) -> bool:
	for rect: Rect2 in rows:
		if rect.has_point(Vector2(pixel) + Vector2(0.5, 0.5)): return true
	return false

func _glyph_pixels(font: Font, value: String, size: int, origin: Vector2, scale: float) -> Dictionary:
	var line := TextLine.new()
	line.add_string(value, font, size)
	var server: TextServer = TextServerManager.get_primary_interface()
	var pixels: Dictionary = {}
	var pen: float = 0.0
	for glyph: Dictionary in server.shaped_text_get_glyphs(line.get_rid()):
		var rid: RID = glyph["font_rid"]
		var glyph_index: int = glyph["index"]
		var font_size := Vector2i(glyph["font_size"], 0)
		if rid.is_valid():
			var atlas_index: int = server.font_get_glyph_texture_idx(rid, font_size, glyph_index)
			if atlas_index >= 0:
				var atlas: Image = server.font_get_texture_image(rid, font_size, atlas_index)
				var uv := Rect2i(server.font_get_glyph_uv_rect(rid, font_size, glyph_index))
				var offset: Vector2 = server.font_get_glyph_offset(rid, font_size, glyph_index)
				var glyph_size: Vector2 = server.font_get_glyph_size(rid, font_size, glyph_index)
				var position: Vector2 = origin + (glyph["offset"] + offset + Vector2(pen, 0.0)) * scale
				_raster_glyph(pixels, atlas, uv, Rect2(position, glyph_size * scale))
		pen += float(glyph["advance"]) * int(glyph["repeat"])
	return pixels

func _raster_glyph(pixels: Dictionary, atlas: Image, uv: Rect2i, rect: Rect2) -> void:
	if atlas == null or not uv.has_area() or not rect.has_area(): return
	for y: int in range(floori(rect.position.y), ceili(rect.end.y)):
		for x: int in range(floori(rect.position.x), ceili(rect.end.x)):
			var pixel := Vector2i(x, y)
			var relative: Vector2 = (Vector2(pixel) + Vector2(0.5, 0.5) - rect.position) / rect.size
			var atlas_point: Vector2i = uv.position + Vector2i(relative * Vector2(uv.size))
			if Rect2(Vector2.ZERO, Vector2.ONE).has_point(relative) and atlas.get_pixelv(atlas_point).a > GLYPH_ALPHA_THRESHOLD:
				pixels[pixel] = true

func board_digest() -> Dictionary:
	assert((board.presentation.get("floating_texts", []) as Array).is_empty())
	var result: Dictionary = {}
	_canvas_digest(board, "board", result)
	return result

func _canvas_digest(node: Node, path: String, result: Dictionary) -> void:
	if node is CanvasItem and not node.visible: return
	if node.get_script() == board.get_script():
		var inputs: Array = [node._render_slice_ops, node._hud_direct_ops, node._tooltip_regions,
			node._tile_tooltip_regions, node._render_layer_kind, node._render_layer_tile]
		if node == board:
			inputs.append_array([node._hud_layout_entries_cache, node._hud_health_rects_cache,
				node.move_tiles, node.attack_tiles, node.selected_tile, node.presentation.get("threats_at_rest", {})])
		result[path] = var_to_str(_portable(inputs)).sha256_text()
		# Record intent paint at the canvas alongside its layout and tooltip inputs.
		if not node._render_slice_ops.is_empty() and node._render_slice_ops[0][0] == "_draw_enemy_intent_layout":
			var key: String = node._render_slice_ops[0][1][0].get("actor_key", "")
			result[path + "/ink"] = move_text(key)
	var index: int = 0
	for child: Node in node.get_children():
		_canvas_digest(child, "%s/%d" % [path, index], result)
		index += 1

func _portable(value: Variant) -> Variant:
	match typeof(value):
		TYPE_DICTIONARY:
			var result: Dictionary = {}
			for key: Variant in value:
				result[key] = _portable(value[key])
			return result
		TYPE_ARRAY:
			var result: Array = []
			for item: Variant in value: result.append(_portable(item))
			return result
		TYPE_OBJECT:
			if value is Resource: return [value.get_class(), value.resource_path]
			return value.get_class() if is_instance_valid(value) else null
		TYPE_RID, TYPE_CALLABLE, TYPE_SIGNAL:
			return type_string(typeof(value))
		_:
			return value
