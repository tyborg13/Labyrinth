extends RefCounted

const MIN_GLYPH_HEIGHT := 14.0
const CLIP_TOLERANCE := 0.75
const NO_INK := Vector2(INF, -INF)

var _server: TextServer = TextServerManager.get_primary_interface()
var _outline_cache: Dictionary = {}

func inspect(control: Control, name_path: String, transform: Transform2D, clip: Rect2, report: Dictionary) -> void:
	var full: String
	var shown: String
	var font: Font
	var size: int
	var clipped := false
	if control is Label:
		var label := control as Label
		full = label.tr(label.text)
		var source: String = full.to_upper() if label.uppercase else full
		font = label.label_settings.font if label.label_settings != null else null
		if font == null: font = label.get_theme_font("font")
		size = label.label_settings.font_size if label.label_settings != null else label.get_theme_font_size("font_size")
		var layout: Dictionary = _visible_label(label, source, font, size, transform, clip)
		shown = layout["text"]
		clipped = layout["clipped"]
	elif control is RichTextLabel:
		var rich := control as RichTextLabel
		if not rich.is_finished(): return
		full = rich.get_parsed_text()
		font = rich.get_theme_font("normal_font")
		size = rich.get_theme_font_size("normal_font_size")
		var layout: Dictionary = _visible_rich(rich, full, transform, clip)
		shown = layout["text"]
		clipped = layout["clipped"]
	elif control is Button:
		full = control.tr(control.text)
		shown = full.to_upper() if control.get("uppercase") == true else full
		font = control.get_theme_font("font")
		size = control.get_theme_font_size("font_size")
	elif control is LineEdit or control is TextEdit:
		full = control.text if not control.text.is_empty() else control.placeholder_text
		shown = full
		if control is LineEdit and control.secret and not control.text.is_empty():
			shown = control.secret_character.repeat(full.length())
		font = control.get_theme_font("font")
		size = control.get_theme_font_size("font_size")
	else:
		return
	if clipped and not shown.strip_edges().is_empty():
		report["clipped_text"].append({"name": name_path, "full_text": full, "shown_text": shown})
	if font == null or shown.strip_edges().is_empty(): return
	var height: float = _ink_height(shown, font, size) * transform.y.length()
	if height > 0.0 and height < MIN_GLYPH_HEIGHT:
		report["small_text"].append({"name": name_path, "text": shown, "font_size": size, "glyph_height_px": snappedf(height, 0.01)})

func _visible_label(label: Label, source: String, font: Font, size: int, transform: Transform2D, clip: Rect2) -> Dictionary:
	if source.is_empty(): return {"text": "", "clipped": false}
	var trim: Dictionary = _ellipsis(label, source, font, size)
	var own: Rect2 = transform * Rect2(Vector2.ZERO, label.size)
	if label.clip_text: clip = clip.intersection(own)
	var last: int = label.get_total_character_count()
	if label.visible_characters >= 0: last = mini(last, label.visible_characters)
	var shown := ""
	var clipped := last < source.length() or label.get_visible_line_count() < label.get_line_count()
	for index: int in range(mini(last, source.length())):
		if trim.has(index):
			var ellipsis: String = trim[index]
			shown += ellipsis
			clipped = true
			continue
		if source[index] == "\n":
			shown += "\n"
			continue
		var measured: Rect2 = label.get_character_bounds(index)
		if not measured.has_area(): continue
		var rect: Rect2 = transform * measured
		if not clip.grow(CLIP_TOLERANCE).encloses(rect): clipped = true
		if clip.intersects(rect):
			shown += source[index]
	return {"text": shown, "clipped": clipped}

func _ellipsis(label: Label, source: String, font: Font, size: int) -> Dictionary:
	var result: Dictionary = {}
	if label.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING or font == null: return result
	var paragraph := TextParagraph.new()
	var style: StyleBox = label.get_theme_stylebox("normal")
	paragraph.width = maxf(0.0, label.size.x - style.get_minimum_size().x)
	paragraph.text_overrun_behavior = label.text_overrun_behavior
	match label.text_direction:
		Control.TEXT_DIRECTION_LTR: paragraph.direction = TextServer.DIRECTION_LTR
		Control.TEXT_DIRECTION_RTL: paragraph.direction = TextServer.DIRECTION_RTL
		_: paragraph.direction = TextServer.DIRECTION_AUTO
	paragraph.break_flags = TextServer.BREAK_MANDATORY
	match label.autowrap_mode:
		TextServer.AUTOWRAP_ARBITRARY: paragraph.break_flags |= TextServer.BREAK_GRAPHEME_BOUND
		TextServer.AUTOWRAP_WORD: paragraph.break_flags |= TextServer.BREAK_WORD_BOUND
		TextServer.AUTOWRAP_WORD_SMART: paragraph.break_flags |= TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(source, font, size, label.language)
	for line_index: int in range(paragraph.get_line_count()):
		var line: RID = paragraph.get_line_rid(line_index)
		var start: int = _server.shaped_text_get_trim_pos(line)
		var glyphs: Array[Dictionary] = _server.shaped_text_get_glyphs(line)
		if start < 0 or start >= glyphs.size(): continue
		var char_start: int = int(glyphs[start]["start"])
		var end: int = paragraph.get_line_range(line_index).y
		for index: int in range(char_start, end): result[index] = ""
		if _server.shaped_text_get_ellipsis_glyph_count(line) > 0: result[char_start] = label.ellipsis_char
	return result

func _visible_rich(rich: RichTextLabel, source: String, transform: Transform2D, clip: Rect2) -> Dictionary:
	if source.is_empty(): return {"text": "", "clipped": false}
	var own: Rect2 = transform * Rect2(Vector2.ZERO, rich.size)
	clip = clip.intersection(own)
	var scroll: float = rich.get_v_scroll_bar().value
	var normal: StyleBox = rich.get_theme_stylebox("normal")
	var inset := Vector2(normal.get_margin(SIDE_LEFT), normal.get_margin(SIDE_TOP))
	var parts: PackedStringArray = []
	var clipped := rich.get_visible_line_count() < rich.get_line_count()
	var limit: int = rich.visible_characters if rich.visible_characters >= 0 else source.length()
	for index: int in range(rich.get_line_count()):
		var span: Vector2i = rich.get_line_range(index)
		if span.x >= limit:
			clipped = true
			break
		var offset: float = rich.get_line_offset(index)
		var local := Rect2(inset + Vector2(0.0, offset - scroll), Vector2(rich.get_line_width(index), rich.get_line_height(index)))
		var line: Rect2 = transform * local
		if not clip.grow(CLIP_TOLERANCE).encloses(line) or span.y > limit: clipped = true
		if clip.intersects(line):
			parts.append(source.substr(span.x, mini(span.y, limit) - span.x).strip_edges(false, true))
	return {"text": "\n".join(parts), "clipped": clipped}

func _ink_height(words: String, font: Font, size: int) -> float:
	var max_height := 0.0
	for words_on_line: String in words.split("\n", false):
		var line := TextLine.new()
		line.add_string(words_on_line, font, size)
		var low: float = INF
		var high: float = -INF
		for glyph: Dictionary in _server.shaped_text_get_glyphs(line.get_rid()):
			var rid: RID = glyph["font_rid"]
			if not rid.is_valid(): continue
			var bounds: Vector2 = _glyph_extents(rid, int(glyph["font_size"]), int(glyph["index"]))
			if bounds == NO_INK: continue
			var offset: Vector2 = glyph["offset"]
			low = minf(low, bounds.x + offset.y)
			high = maxf(high, bounds.y + offset.y)
		max_height = maxf(max_height, high - low)
	return max_height

func _glyph_extents(rid: RID, size: int, index: int) -> Vector2:
	var key := Vector3i(rid.get_id(), size, index)
	if _outline_cache.has(key): return _outline_cache[key]
	var outline: Dictionary = _server.font_get_glyph_contours(rid, size, index)
	var points: PackedVector3Array = outline.get("points", PackedVector3Array())
	var bounds := NO_INK
	for point: Vector3 in points:
		bounds.x = minf(bounds.x, point.y)
		bounds.y = maxf(bounds.y, point.y)
	if points.is_empty():
		var raster_size := Vector2i(size, 0)
		_server.font_render_glyph(rid, raster_size, index)
		var height: float = _server.font_get_glyph_size(rid, raster_size, index).y
		if height > 0.0:
			var top: float = _server.font_get_glyph_offset(rid, raster_size, index).y
			bounds = Vector2(top, top + height)
	_outline_cache[key] = bounds
	return bounds
