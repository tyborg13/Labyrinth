extends RefCounted
## Callout geometry in the overlay's coordinates, sampled at first paint.

const Badges = preload("res://scripts/intent_badges.gd")
const HUD_GAP: float = 6.0
const STATUS_ICON_GAP: float = 6.0
const STAGE_SIDE_GAP: float = 8.0
const CAPTION_GAP: float = 6.0

static func actor_geometry(board: Control, key: String, transform: Transform2D) -> Dictionary:
	for unit: Dictionary in board._hud_layout_units():
		if unit.get("role") != "enemy" or str(unit.get("key", "")) != key: continue
		var body: Rect2 = board._action_caption_body_rect(unit)
		if not body.has_area(): return {}
		var anchor: Rect2 = transform * body
		var body_rect: Rect2 = anchor
		var boss_frame: Rect2 = board.presentation.get("boss_health_frame_global_rect", Rect2())
		var health_visible: bool = boss_frame.has_area() if bool(unit.get("boss_bar", false)) else board._health_bar_owner_alpha(unit) * board._plate_opacity(unit) > 0.0
		if health_visible:
			var health: Rect2 = Badges.health_rect(board, unit)
			if health.has_area(): anchor = anchor.merge(transform * health)
		for hud: Dictionary in board._hud_layout_entries_cache:
			if hud.get("actor_key", "") != key: continue
			for line: Rect2 in hud.get("layout", {}).get("line_rects", []):
				if line.has_area(): anchor = anchor.merge(transform * line)
			break
		for badge: Dictionary in Badges.layouts(board, board.presentation.get("threats_at_rest", {}).get("badges", [])):
			if badge.get("key", "") == key and float(badge.get("alpha", 1.0)) > 0.0:
				anchor = anchor.merge(transform * (badge["rect"] as Rect2))
		return {"body": body_rect, "anchor": anchor}
	return {}

static func place(entry: Dictionary, actor: Dictionary, limits: Dictionary, font: Font, font_size: int, outline: float, has_icon: bool) -> Dictionary:
	var body: Rect2 = actor["body"]
	var anchor: Rect2 = actor["anchor"]
	var ink: Rect2 = _ink_rect(str(entry.get("text", "")), font, font_size)
	var text_rect: Rect2 = ink.grow(outline)
	var icon_rect := Rect2()
	if has_icon:
		var cap: Rect2 = _ink_rect("H", font, font_size)
		icon_rect = Rect2(Vector2(text_rect.position.x - STATUS_ICON_GAP - cap.size.y, cap.position.y), Vector2.ONE * cap.size.y)
	var bounds: Rect2 = text_rect.merge(icon_rect) if icon_rect.has_area() else text_rect
	var baseline := Vector2(body.get_center().x - bounds.get_center().x, anchor.position.y - HUD_GAP - bounds.end.y)
	var clamps: Array[String]
	var stage: Rect2 = limits.get("stage", Rect2())
	if stage.has_area():
		var left: float = stage.position.x + STAGE_SIDE_GAP - bounds.position.x
		var right: float = stage.end.x - STAGE_SIDE_GAP - bounds.end.x
		if baseline.x < left:
			baseline.x = left
			clamps.append("left")
		elif baseline.x > right:
			baseline.x = right
			clamps.append("right")
	var minimum_y: float = float(limits.get("band_bottom", -INF)) + CAPTION_GAP - bounds.position.y
	if baseline.y < minimum_y:
		baseline.y = minimum_y
		clamps.append("top")
	return {"entry": entry, "anchor": anchor, "body": body, "clamps": clamps, "baseline": baseline,
		"text_rect": Rect2(text_rect.position + baseline, text_rect.size),
		"icon_rect": Rect2(icon_rect.position + baseline, icon_rect.size),
		"rect": Rect2(bounds.position + baseline, bounds.size)}

static func _ink_rect(text: String, font: Font, font_size: int) -> Rect2:
	var line := TextLine.new()
	line.add_string(text, font, font_size)
	var server: TextServer = TextServerManager.get_primary_interface()
	var bounds := Rect2()
	var cursor: float = 0.0
	# Use the same shaped glyphs, offsets and advances as draw_string, including
	# bearings and ligatures. Logical advance/line boxes are not visible edges.
	for glyph: Dictionary in server.shaped_text_get_glyphs(line.get_rid()):
		var rid: RID = glyph["font_rid"]
		for _repeat: int in range(int(glyph["repeat"])):
			if rid.is_valid():
				var cache_size := Vector2i(int(glyph["font_size"]), 0)
				var offset: Vector2 = server.font_get_glyph_offset(rid, cache_size, int(glyph["index"]))
				var size: Vector2 = server.font_get_glyph_size(rid, cache_size, int(glyph["index"]))
				var rect := Rect2(Vector2(cursor, 0.0) + (glyph["offset"] as Vector2) + offset, size)
				if rect.has_area(): bounds = bounds.merge(rect) if bounds.has_area() else rect
			cursor += float(glyph["advance"])
	return bounds
