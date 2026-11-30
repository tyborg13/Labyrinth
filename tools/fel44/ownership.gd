extends RefCounted
## Reads a live board and measures its existing contour plus isolated what-ifs.

const Contours = preload("contours.gd")
const Badges = preload("res://scripts/intent_badges.gd")
const Silhouettes = preload("res://scripts/intent_chip_placement.gd")
const NEAR_BODY_PX: float = 40.0
const Clearance = preload("res://scripts/board_intent_clearance.gd")
const TIMED_REBUILDS: int = 5
const HAND_PAD_PX: float = 12.0 # The production boss hand reservation.
const VARIANTS := ["a", "b", "c", "d"]

static func inspect(scene: Control, board: Control, state: String, use_cache: bool) -> Dictionary:
	if not board.presentation.get("show_all_enemy_intents", false):
		return {"error": "show_all_enemy_intents is not set"}
	var units: Array[Dictionary] = board._hud_layout_units()
	var built: Dictionary = board._build_hud_layout_data(units)
	var placement_only: bool = OS.has_environment("FEL45_PLACEMENT_ONLY")
	var rebuild_us: Array[int]
	var placement_us: Array[int]
	if placement_only and not OS.has_environment("FEL44_CAPTURE"):
		# Warm resources and the status-group cache with the preceding build.
		# Bypass the layout LRU so each sample measures a real rebuild.
		for repeat: int in range(TIMED_REBUILDS):
			board.set_submission_performance_instrumentation_enabled(true)
			var started: int = Time.get_ticks_usec()
			built = board._build_hud_layout_data(units)
			rebuild_us.append(Time.get_ticks_usec() - started)
			var phases: Dictionary = board.submission_performance_instrumentation_snapshot()
			placement_us.append(phases.hud_build_reserved.total_usec + phases.hud_build_units.total_usec)
			board.set_submission_performance_instrumentation_enabled(false)
	var font: Font = board.get_theme_default_font()
	var ids: Dictionary = obstacle_ids(scene, board, units)
	var initial: Array[Dictionary]
	for rect: Rect2 in board._enemy_hud_reserved_rects(units, font):
		if not ids.has(rect): return {"error": "Unclassified production reservation %s" % rect}
		initial.append(ids[rect])
	var occupied: Array[Dictionary] = initial.duplicate()
	var variants: Dictionary = {}
	if not placement_only:
		for name: String in VARIANTS: variants[name] = initial.duplicate()
	var bodies: Dictionary = {}
	var by_key: Dictionary = board._units_by_key(units)
	var to_pixels: Transform2D = board.get_viewport().get_stretch_transform() * board.get_global_transform_with_canvas()
	for unit: Dictionary in units:
		if bool(unit.get("death_animation", false)) or not (board._umbra_actor_clip_for_unit(unit) as Dictionary).is_empty(): continue
		var shape: Dictionary = Silhouettes.unit_rest_silhouette(board, unit)
		if shape.is_empty(): return {"error": "Missing rest silhouette for %s (%s)" % [unit.key, unit.type]}
		bodies[unit.key] = to_pixels * (shape.rect as Rect2)
	var context: Array[Dictionary]
	if not placement_only: context = context_rects(scene, board, built)
	var hand: Rect2 = hand_rect(scene)
	if hand.has_area():
		hand.position.y -= HAND_PAD_PX
		hand.size.y += HAND_PAD_PX
		hand = board.get_global_transform_with_canvas().affine_inverse() * hand
	var cached: Dictionary = {}
	if use_cache:
		for entry: Dictionary in board._hud_layout_entries_cache:
			cached[entry.actor_key] = entry.get("layout", {})
	var result: Array[Dictionary]
	var ordered_entries: Array = built.entries.duplicate()
	if not ordered_entries.is_empty() and ordered_entries[0].has("reservation_index"):
		ordered_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.reservation_index < b.reservation_index)
	for entry: Dictionary in ordered_entries:
		var key: String = entry.actor_key
		var unit: Dictionary = by_key[key]
		var actual: Dictionary = entry.get("layout", {})
		if use_cache and actual.get("line_rects", []) != cached.get(key, {}).get("line_rects", []):
			return {"error": "Production paint cache differs for %s" % key}
		if (actual.get("line_rects", []) as Array).is_empty():
			if entry.kind == "enemy" or entry.kind == "boss":
				reserve(board, unit, actual, Rect2(), [], occupied)
				for name: String in variants: reserve(board, unit, actual, Rect2(), [], variants[name])
			continue
		var final: Rect2 = actual.intent_rect
		var lines: Array[Rect2] = actual.line_rects
		if not bodies.has(key):
			# Production still reserves layout space for Umbra-clipped actors,
			# but skips drawing their intent. Preserve those reservations.
			reserve(board, unit, actual, final, lines, occupied)
			for name: String in variants: reserve(board, unit, actual, final, lines, variants[name])
			continue
		var anchor: Rect2 = board._enemy_hud_actor_clear_rect(unit, entry.center)
		var rows: Array = actual.rows
		var title: String = actual.intent_name
		var home: Array[Rect2] = board._enemy_intent_contour_line_rects(anchor, rows, title, font, "right")
		var reserves: Array[Dictionary] = external(board, rows, anchor, occupied)
		var trace: Dictionary = {}
		if not placement_only:
			trace = Contours.trace(board, unit, home, reserves, actual)
			if trace.has("error"): return trace
		var variant_metrics: Dictionary = {}
		for name: String in variants:
			var heading: String = "" if name in ["c", "d"] else title
			var reservations: Array[Dictionary] = variants[name]
			var variant_obstacles: Array[Dictionary] = external(board, rows, anchor, reservations, name == "b", key)
			var laid: Dictionary = board._enemy_intent_contour_layout(unit, entry.center, rows, heading, Contours.rects_of(reservations), font)
			if name != "c":
				var right: Array[Rect2] = board._enemy_intent_contour_line_rects(anchor, rows, heading, font, "right")
				var left: Array[Rect2] = board._enemy_intent_contour_line_rects(anchor, rows, heading, font, "left")
				laid = Contours.nearest(board, unit, right, left, Contours.rects_of(variant_obstacles), laid)
			var variant_rect: Rect2 = laid.bounds
			variant_metrics[name] = metrics(to_pixels * variant_rect, key, bodies) if variant_rect.has_area() else {"absent": true}
			variant_metrics[name]["final_rect"] = Contours.box(to_pixels * variant_rect) if variant_rect.has_area() else []
			variant_metrics[name]["side"] = laid.side
			variant_metrics[name]["offset"] = Contours.point(to_pixels.basis_xform(laid.offset))
			reserve(board, unit, actual, variant_rect, laid.line_rects, reservations)
		var screen_rect: Rect2 = to_pixels * final
		var record: Dictionary = metrics(screen_rect, key, bodies)
		record.merge({
			"state": state, "owner": key, "type": unit.type, "intent": title,
			"body_rect": Contours.box(bodies[key]), "body_center": Contours.point((bodies[key] as Rect2).get_center()),
			"actor_center": Contours.point(to_pixels * (entry.center as Vector2)),
			"home_rect": Contours.box(to_pixels * board._rects_bounds(home)), "final_rect": Contours.box(screen_rect),
			"final_lines": screen_boxes(lines, to_pixels), "home_lines": screen_boxes(home, to_pixels),
			"offset": Contours.point(to_pixels.basis_xform(actual.offset)), "variants": variant_metrics,
			"non_reserving_hits": context_hits(lines, context, reserves), "trace": trace
		})
		if placement_only:
			var viewport: Rect2 = board._enemy_hud_viewport_bounds()
			var health: Rect2 = board._status_plate_layout.resolve(board, unit, board._unit_health_bar_rect(unit, entry.center))["frame"]
			var rects: Array[Rect2] = Contours.rects_of(reserves)
			var crest: Array[Rect2] = Contours.crest_obstacles(board, unit, rects)
			record["right_home_clear"] = Clearance._clear(board, unit, home, rects, crest, viewport, health)
			record["hand_crossing"] = hand.has_area() and intersects_any(lines, hand)
			record["home_crosses_hand"] = hand.has_area() and intersects_any(home, hand)
			record["side"] = actual.side
			record["selected_tier"] = actual.get("tier", 0)
			record["reservation_index"] = entry.get("reservation_index", null)
			record["hero_dist"] = gap(screen_rect, bodies["player"]) if bodies.has("player") else null
			record["nearer_hero"] = bodies.has("player") and float(record.hero_dist) < float(record.dist)
			record["clear"] = Clearance._clear(board, unit, lines, rects, crest, viewport, health)
			if OS.has_environment("FEL45_GEOMETRY"):
				var anchored_crest: Rect2 = board._leader_marker_rect(unit, health)
				record["geometry"] = {
					"viewport": Contours.box(to_pixels * viewport),
					"left_lines": screen_boxes(board._enemy_intent_contour_line_rects(anchor, rows, title, font, "left"), to_pixels),
					"crest": Contours.box(to_pixels * anchored_crest) if anchored_crest.has_area() else [],
					"crest_health_top": (to_pixels * health).position.y,
					"crest_obstacles": screen_boxes(crest, to_pixels),
					"obstacles": reserves.map(func(obstacle: Dictionary) -> Dictionary:
						return {"id": obstacle.id, "rect": Contours.box(to_pixels * (obstacle.rect as Rect2))}),
				}
		result.append(record)
		reserve(board, unit, actual, final, lines, occupied)
	return {"state": state, "blocks": result, "bodies": screen_bodies(bodies), "rebuild_us": rebuild_us, "placement_us": placement_us,
		"board_to_px": [Contours.point(to_pixels.x), Contours.point(to_pixels.y), Contours.point(to_pixels.origin)]}

static func obstacle_ids(scene: Control, board: Control, units: Array[Dictionary]) -> Dictionary:
	var result: Dictionary = {}
	var inverse: Transform2D = board.get_global_transform_with_canvas().affine_inverse()
	var order: Dictionary = Badges.fixed_order_by_key(board, units)
	for key: String in order:
		label(result, order[key], "intent_chip", key, "order_disc")
	var boss: Rect2 = board.presentation.get("boss_health_frame_global_rect", Rect2())
	if boss.has_area(): label(result, inverse * boss, "boss_bar", "health_frame")
	var hand: Rect2 = hand_rect(scene)
	var index: int = 0
	for global_rect: Rect2 in board.presentation.get("hud_obstacle_global_rects", []):
		# The boss overlay is emitted first. The hand reservation spans from
		# the fan's raised edge to the bottom of the viewport.
		var is_hand: bool = hand.has_area() and is_equal_approx(global_rect.end.y, scene.get_viewport_rect().end.y)
		var kind: String = "boss_bar" if index == 0 else ("hand" if is_hand else "hud_rail")
		label(result, inverse * global_rect, kind, "overlay" if index == 0 else ("cards" if is_hand else "boss_action_banner"))
		index += 1
	for marker: Dictionary in board._noctyrax_brazier_markers():
		label(result, marker.rect, "terrain_bar", "brazier_%d_%d" % [marker.tile.x, marker.tile.y])
	for unit: Dictionary in units:
		var key: String = unit.key
		var center: Vector2 = board._unit_center(unit)
		var role: String = unit.role
		var bar: Rect2 = board._unit_health_bar_rect(unit, center)
		if role == "npc":
			label(result, board._npc_nameplate_rect(unit, center), "unit_bar_or_plate", key, "nameplate")
		elif role != "enemy":
			for rect: Rect2 in board._health_bar_collision_rects(unit, bar):
				label(result, rect, "hero_group" if role == "player" else "unit_bar_or_plate", key)
		if unit.get("death_animation", false): continue
		label(result, board._enemy_hud_actor_clear_rect(unit, center), "hero_group" if role == "player" else "unit_body", key, "body")
		if role == "enemy" and not unit.get("boss_bar", false):
			for rect: Rect2 in board._status_plate_layout.resolve(board, unit, bar)["group_rects"]:
				label(result, rect, "unit_bar_or_plate", key)
	return result

static func label(target: Dictionary, rect: Rect2, kind: String, key: String, part: String = "") -> void:
	if not target.has(rect):
		target[rect] = {"rect": rect, "id": kind + ":" + key, "part": part, "key": key}

static func external(board: Control, rows: Array, anchor: Rect2, occupied: Array[Dictionary], ignore_art: bool = false, owner: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary]
	for obstacle: Dictionary in occupied:
		var rect: Rect2 = obstacle.rect
		if rect.position.is_equal_approx(anchor.position) and rect.size.is_equal_approx(anchor.size): continue
		if ignore_art and (obstacle.part == "prop" or (obstacle.part == "body" and obstacle.key == owner)): continue
		result.append(obstacle)
	var hand: Rect2 = board.presentation.get("intent_hand_obstacle_global_rect", Rect2())
	if hand.has_area():
		result.append({"rect": board.get_global_transform_with_canvas().affine_inverse() * hand, "id": "hand:cards", "part": "", "key": "cards"})
	if board._has_burst_trait_rows(rows):
		var rail: Rect2 = board.presentation.get("burst_intent_obstacle_global_rect", Rect2())
		if rail.has_area():
			result.append({"rect": board.get_global_transform_with_canvas().affine_inverse() * rail, "id": "hud_rail:turn_order", "part": "", "key": "turn_order"})
	return result

static func reserve(board: Control, unit: Dictionary, layout: Dictionary, intent: Rect2, lines: Array, occupied: Array[Dictionary]) -> void:
	var next: Dictionary = {}
	if not unit.get("boss_bar", false):
		var health: Rect2 = layout.health_rect
		for rect: Rect2 in board._health_bar_collision_rects(unit, health):
			label(next, rect, "unit_bar_or_plate", unit.key)
		var crest: Rect2 = board._leader_marker_rect(unit, health, intent)
		if crest.has_area(): label(next, crest, "unit_bar_or_plate", unit.key, "leader_crest")
	# Production appends the crest after the lines. Preserve that order for
	# both score accumulation and tie-breaking in candidate enumeration.
	var pieces: Dictionary = {}
	for rect: Rect2 in next:
		if next[rect].part != "leader_crest": pieces[rect] = next[rect]
	for line: Rect2 in lines: label(pieces, line, "intent_block", unit.key)
	for rect: Rect2 in next:
		if next[rect].part == "leader_crest" and not pieces.has(rect): pieces[rect] = next[rect]
	var known: Array[Rect2] = Contours.rects_of(occupied)
	for rect: Rect2 in pieces:
		if not known.has(rect): occupied.append(pieces[rect])

static func hand_rect(scene: Control) -> Rect2:
	var hand: Control = scene.get("hand_scroll")
	var top: float = scene._hand_visual_top()
	if hand == null or not hand.is_visible_in_tree() or not is_finite(top): return Rect2()
	var rect: Rect2 = hand.get_global_rect()
	return Rect2(rect.position.x, top, rect.size.x, maxf(0.0, scene.get_viewport_rect().end.y - top))

static func context_rects(scene: Control, board: Control, built: Dictionary) -> Array[Dictionary]:
	var inverse: Transform2D = board.get_global_transform_with_canvas().affine_inverse()
	var result: Array[Dictionary]
	var hand: Rect2 = hand_rect(scene)
	if hand.has_area(): result.append({"rect": inverse * hand, "id": "hand:cards"})
	var rail: Rect2 = board.presentation.get("burst_intent_obstacle_global_rect", Rect2())
	if rail.has_area(): result.append({"rect": inverse * rail, "id": "hud_rail:turn_order"})
	for rect: Rect2 in Badges.terrain_health_rects(board):
		result.append({"rect": rect, "id": "terrain_bar:health"})
	# Contextual chip placement reads the real retained title entries. Install
	# the measured production entries just for this read, including smoke states
	# where Details was enabled only for the synchronous shadow measurement.
	var cache: Array = board._hud_layout_entries_cache
	board._hud_layout_entries_cache = built.entries
	for badge: Dictionary in Badges.layouts(board, board.presentation.get("threats_at_rest", {}).get("badges", [])):
		result.append({"rect": badge.rect, "id": "intent_chip:%s" % badge.key})
	board._hud_layout_entries_cache = cache
	for shape: Dictionary in Silhouettes.rest_silhouettes(board, board._visible_units()):
		if not shape.has("key"):
			var rect: Rect2 = shape.rect
			result.append({"rect": rect, "id": "prop:%.0f,%.0f" % [rect.get_center().x, rect.get_center().y]})
	return result

static func context_hits(lines: Array[Rect2], context: Array[Dictionary], reserves: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary]
	var reserved_ids: Array = reserves.map(func(item: Dictionary) -> String: return item.id)
	for item: Dictionary in context:
		if item.id in reserved_ids and (item.id == "hand:cards" or item.id == "hud_rail:turn_order"): continue
		for line: Rect2 in lines:
			if line.intersects(item.rect):
				result.append({"id": item.id, "rect": Contours.box(item.rect)})
				break
	return result

static func metrics(block: Rect2, owner: String, bodies: Dictionary) -> Dictionary:
	var distance: float = gap(block, bodies[owner])
	var nearest: float = INF
	var other: String = "-"
	var nearby: Array[String]
	for key: String in bodies:
		var candidate: float = gap(block, bodies[key])
		if candidate <= NEAR_BODY_PX: nearby.append(key)
		if key != owner and candidate < nearest:
			nearest = candidate
			other = key
	return {"dist": distance, "nearest_other": other, "other_dist": nearest if other != "-" else null,
		"ambiguous": nearest < distance, "nearby_bodies": nearby, "bodies_within_40": nearby.size()}

static func gap(a: Rect2, b: Rect2) -> float:
	return Vector2(maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x)),
		maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))).length()

static func screen_boxes(rects: Array[Rect2], transform: Transform2D) -> Array:
	var values: Array
	for rect: Rect2 in rects: values.append(Contours.box(transform * rect))
	return values

static func screen_bodies(bodies: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key: String in bodies: result[key] = Contours.box(bodies[key])
	return result

static func intersects_any(lines: Array[Rect2], obstacle: Rect2) -> bool:
	for line: Rect2 in lines:
		if line.intersects(obstacle): return true
	return false
