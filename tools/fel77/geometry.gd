extends RefCounted
## Board-space layout witnesses avoid counting whole-board camera shake as HUD drift.
const Badges = preload("res://scripts/intent_badges.gd")

static func actor(state: Dictionary, key: String) -> Dictionary:
	if key == "player":
		var hero: Dictionary = (state.get("player", {}) as Dictionary).duplicate(false)
		if not hero.is_empty(): hero.merge({"key": key, "type": "player", "role": "player"}, true)
		return hero
	for enemy: Dictionary in state.get("enemies", []):
		if key == "enemy_%d" % enemy["id"]:
			var result: Dictionary = enemy.duplicate(false)
			result.merge({"key": key, "role": "enemy"}, true)
			return result
	return {}

static func sample(board: Control, shown: Dictionary, key: String) -> Dictionary:
	var units: Array = board.call("_visible_units")
	var mover: Dictionary
	for unit: Dictionary in units:
		if unit["key"] == key:
			mover = unit
			break
	if mover.is_empty(): return {}
	var center: Vector2 = board.call("_unit_center", mover)
	var body: Rect2 = board.call("_unit_draw_rect", mover)
	var hud_layer: Control = board.get("_hud_render_layer")
	var hud_visible: bool = is_instance_valid(hud_layer) and hud_layer.is_visible_in_tree()
	var health: Array = []
	var fixed_health: Array = []
	var status: Array = []
	var block: Array = []
	var intents: Array = []
	var callouts: Array = []
	for entry: Dictionary in board.get("_hud_layout_entries_cache"):
		if not hud_visible or entry.get("actor_key") != key: continue
		var bar: Rect2 = entry.get("health_rect", Rect2())
		if bar.has_area(): health.append(rect_json(bar))
		if entry.get("kind") == "boss":
			var frame: Rect2 = shown.get("boss_health_frame_global_rect", Rect2())
			if frame.has_area(): fixed_health.append(rect_json(frame))
		var plate: Dictionary = board.get("_status_plate_layout").call("cached_group", key)
		for rect: Rect2 in plate.get("status_rects", []): status.append(rect_json(rect))
		for rect: Rect2 in plate.get("defense_rects", []): block.append(rect_json(rect))
		var chip: Rect2 = entry.get("layout", {}).get("intent_rect", Rect2())
		if chip.has_area(): callouts.append(rect_json(chip))
	for badge: Dictionary in Badges.layouts(board, shown.get("threats_at_rest", {}).get("badges", [])):
		if badge["key"] == key: intents.append(rect_json(badge["rect"]))
	var overlaps: Array = []
	var layers: Dictionary = board.get("_scene_render_layers_by_tile")
	var tile: Vector2i = board.call("_effective_unit_tile", mover)
	var mover_layer: Control = layers.get(tile)
	for unit: Dictionary in units:
		if unit["key"] == key: continue
		var other: Rect2 = board.call("_unit_draw_rect", unit)
		var layer: Control = layers.get(board.call("_effective_unit_tile", unit))
		if not body.intersects(other) or not is_instance_valid(layer) or not is_instance_valid(mover_layer): continue
		if layer.z_index > mover_layer.z_index or (layer.z_index == mover_layer.z_index and layer.get_index() >= mover_layer.get_index()):
			overlaps.append(unit["key"])
	return {"body": rect_json(body), "center": [center.x, center.y], "health": health,
		"status": status, "block": block, "intent": intents, "callout": callouts, "fixed_health": fixed_health, "body_overlap_candidates": overlaps}

static func rect_json(rect: Rect2) -> Array:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
