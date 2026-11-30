extends "res://tools/fel44/fixture_probe.gd"
## Replay warm layout calls on the census fixture with the same reservation
## order. Parent and child functions overlap in the timing breakdown.

const Badges = preload("res://scripts/intent_badges.gd")
const PROFILE_REPEATS: int = 12

func sample(board: Control, name: String, tile: Vector2i, delivery: String = "none") -> Dictionary:
	var result: Dictionary = super.sample(board, name, tile, delivery)
	if name != "rest" or result.has("error"): return result
	var units: Array[Dictionary] = board._hud_layout_units()
	var by_key: Dictionary = board._units_by_key(units)
	var font: Font = board.get_theme_default_font()
	var totals := {}
	var memo: Variant = board.get("_intent_contour_solutions")
	for repeat: int in range(PROFILE_REPEATS):
		var started: int = Time.get_ticks_usec()
		var built: Dictionary = board._build_hud_layout_data(units)
		_count(totals, "_build_hud_layout_data", started)
		started = Time.get_ticks_usec()
		var order_rects: Dictionary = Badges.fixed_order_by_key(board, units)
		_count(totals, "fixed_order_by_key", started)
		started = Time.get_ticks_usec()
		board._status_plate_layout.prepare_groups(board, units)
		_count(totals, "prepare_groups", started)
		started = Time.get_ticks_usec()
		board._status_plate_layout.protect_hero(units, order_rects, board._tile_width() * 0.5, Badges.MEDALLION_DIAMETER)
		_count(totals, "protect_hero", started)
		var context := {"solutions": memo} if memo is Dictionary else {}
		started = Time.get_ticks_usec()
		var occupied: Array[Rect2]
		if memo is Dictionary: occupied = board._enemy_hud_reserved_rects(units, font, context)
		else: occupied = board._enemy_hud_reserved_rects(units, font)
		_count(totals, "_enemy_hud_reserved_rects", started)
		for entry: Dictionary in built.entries:
			if entry.kind not in ["enemy", "boss"]: continue
			var unit: Dictionary = by_key[entry.actor_key]
			var layout: Dictionary = entry.layout
			started = Time.get_ticks_usec()
			var contour: Dictionary = board._enemy_intent_contour_layout(unit, entry.center, layout.rows, layout.intent_name, occupied, font, context)
			_count(totals, "_enemy_intent_contour_layout", started)
			if contour.line_rects != layout.line_rects:
				return {"error": "Profile reservation replay differs for " + str(entry.actor_key)}
			if memo is Dictionary: board._reserve_intent_lines(contour, context)
			for rect: Rect2 in layout.occupied_rects:
				if not occupied.has(rect): occupied.append(rect)
	for function: String in totals:
		totals[function] = float(totals[function]) / PROFILE_REPEATS
	result["profile_us_per_rebuild"] = totals
	print("FEL45 PROFILE ", JSON.stringify(totals))
	return result

static func _count(totals: Dictionary, name: String, started: int) -> void:
	totals[name] = int(totals.get(name, 0)) + Time.get_ticks_usec() - started
