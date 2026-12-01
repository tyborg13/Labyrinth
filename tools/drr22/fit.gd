extends RefCounted
## Sweep the connected legal 2x2 origins of each prepared boss-gate encounter.

const Combat = preload("res://scripts/combat_engine.gd")
const Badges = preload("res://scripts/intent_badges.gd")
const Facing = preload("res://scripts/enemy_cutout_facing.gd")
const Presentation = preload("res://scripts/actor_presentation.gd")
const PathUtils = preload("res://scripts/path_utils.gd")
const Directions := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

static func measure(host: SceneTree, board: Control, initial: Dictionary, bounds: Dictionary) -> Dictionary:
	var scene: Control = host.get("_scene")
	var boss: Dictionary = host.call("_boss", initial)
	var origins: Array[Vector2i] = _reachable(initial, boss)
	var result := {"origins": origins.size(), "body_samples": 0, "expected_hud": 0, "hud_samples": 0, "chip_samples": 0, "worst_top": INF, "limit": 0.0, "overlap": 0.0,
		"tile": "", "view": "", "obstacle": "", "worst_tile": "", "header_bottom": 0.0}
	var screen := Rect2(Vector2.ZERO, Vector2(host.SIZE))
	var key := "enemy_%d" % boss["id"]
	# Use the existing action banner and solver; the capture remains in the
	# verified fight and retains its helper, props and fixed room budget.
	var razor: Dictionary = {}
	for intent: Dictionary in preload("res://scripts/game_data.gd").enemy_def("vaeloryx")["intents"]:
		if intent["id"] == "razor_dive":
			razor = intent
			break
	scene.call("_set_action_banner", "%s: %s" % [preload("res://scripts/game_data.gd").enemy_def("vaeloryx")["name"], razor.get("name", "Razor Dive")])
	scene.set("_show_all_enemy_intents", true)
	var banner: Control = scene.get("action_banner")
	var bar: Control = scene.get("_boss_health_overlay")
	for origin: Vector2i in origins:
		var state: Dictionary = initial.duplicate(true)
		state["umbra"]["stage"] = "clear"
		var moved: Dictionary = host.call("_boss", state)
		moved["pos"] = origin
		var transform: Transform2D = board.get_global_transform_with_canvas()
		var center: Vector2 = board.call("world_position_for_unit_origin", moved, origin)
		var front_scale: float = board.call("vaeloryx_source_pixel_scale")
		for facing: String in ["front", "rear"]:
			var sampled: Array = bounds[facing]
			var source := Rect2(sampled[0], sampled[1], sampled[2], sampled[3])
			var scale: float = front_scale * Presentation.facing_scale_ratio("vaeloryx", facing)
			var body := transform * Rect2(center + source.position * scale, source.size * scale)
			_record(result, body, screen, bar, banner, origin, facing + " body")
			result["body_samples"] += 2 # The envelope is the union of both reflections.
		# HUD layout depends on the hero's approach. For each available
		# facing choose a legal hero tile, preferring the nearest edge.
		for view: String in host.VIEW_OFFSETS:
			var hero: Vector2i = _hero_tile(state, origin, view)
			if hero == Vector2i(-1, -1):
				continue
			var sample := state.duplicate(true)
			sample["player"]["pos"] = hero
			scene.set("_combat_state", sample)
			scene.call("_refresh_stage_view_with_state", sample)
			result["expected_hud"] += 1
			var actor: Dictionary = board.call("_units_by_key", board.call("_visible_units")).get(key, {})
			if actor.is_empty() or not host.call("_facing_matches", board, actor, view):
				continue
			await host.call("_frame")
			var hud: Rect2 = board.call("enemy_intent_visual_global_rect", actor["key"])
			if hud.has_area():
				_record(result, hud, screen, bar, banner, origin, view + " intent")
				result["hud_samples"] += 1
			for badge: Dictionary in Badges.layouts(board, board.presentation.get("threats_at_rest", {}).get("badges", [])):
				if badge.get("key") == actor["key"]:
					_record(result, transform * Rect2(badge["rect"]), screen, bar, banner, origin, view + " chip")
					result["chip_samples"] += 1
	return result

static func _reachable(state: Dictionary, boss: Dictionary) -> Array[Vector2i]:
	var combat := Combat.new()
	var queue: Array[Vector2i]
	queue.append(boss["pos"])
	var seen: Dictionary = {boss["pos"]: true}
	var index: int = 0
	while index < queue.size():
		var current: Vector2i = queue[index]
		for direction: Vector2i in Directions:
			var next: Vector2i = current + direction
			# Allies and hero can move during the rehearsal.
			if not seen.has(next) and combat._enemy_can_occupy_anchor(state, boss, next, {}):
				seen[next] = true
				queue.append(next)
		index += 1
	return queue

static func _hero_tile(state: Dictionary, origin: Vector2i, view: String) -> Vector2i:
	var grid: Array = state["grid"]
	var best := Vector2i(-1, -1)
	var distance: float = INF
	var center := Vector2(origin) + Vector2(0.5, 0.5)
	for y: int in grid.size():
		for x: int in (grid[y] as Array).size():
			var tile := Vector2i(x, y)
			if Rect2i(origin, Vector2i(2, 2)).has_point(tile) or not PathUtils.is_passable(grid, tile):
				continue
			var blocked: bool = false
			for enemy: Dictionary in state["enemies"]:
				if enemy["type"] != "vaeloryx" and enemy["pos"] == tile:
					blocked = true
			if blocked:
				continue
			var direction: Dictionary = Facing.direction_for_delta(tile * 2 - origin * 2 - Vector2i.ONE)
			if direction["facing"] != view.get_slice("_", 0) or direction["mirrored"] != view.ends_with("_r"):
				continue
			var gap: float = center.distance_squared_to(Vector2(tile))
			if gap < distance:
				best = tile
				distance = gap
	return best

static func _record(result: Dictionary, rect: Rect2, screen: Rect2, bar: Control, banner: Control, origin: Vector2i, view: String) -> void:
	var limit: float = 0.0
	var overlap: float = maxf(0.0, maxf(maxf(-rect.position.x, rect.end.x - screen.end.x), maxf(-rect.position.y, rect.end.y - screen.end.y)))
	var obstacle: String = "screen"
	for header: Control in [bar, banner]:
		if header == null or not header.is_visible_in_tree():
			continue
		var header_rect := header.get_global_rect()
		result["header_bottom"] = maxf(result["header_bottom"], header_rect.end.y)
		if rect.position.x < header_rect.end.x and rect.end.x > header_rect.position.x:
			limit = maxf(limit, header_rect.end.y)
		var hit: Rect2 = rect.intersection(header_rect)
		if hit.size.y > overlap:
			overlap = hit.size.y
			obstacle = str(header.name)
	if rect.position.y < result["worst_top"]:
		result["worst_top"] = rect.position.y
		result["limit"] = limit
		result["worst_tile"] = str(origin)
	if overlap > result["overlap"]:
		result["overlap"] = overlap
		result["tile"] = str(origin)
		result["view"] = view
		result["obstacle"] = obstacle
