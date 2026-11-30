extends RefCounted
## Candidate enumeration from CombatBoardView and BoardIntentClearance.
## Production owns geometry, scoring and the final answer. The census fails on
## any divergence between the answer and this observer's winning candidates.

const Clearance = preload("res://scripts/board_intent_clearance.gd")
const BOSS_X_STEPS := [-120.0, 120.0, -240.0, 240.0, -360.0, 360.0]

static func trace(board: Control, unit: Dictionary, lines: Array[Rect2], reservations: Array[Dictionary], actual: Dictionary) -> Dictionary:
	var viewport: Rect2 = board._enemy_hud_viewport_bounds()
	var bounds: Rect2 = board._rects_bounds(lines)
	var rects: Array[Rect2] = rects_of(reservations)
	var xs: Dictionary = {}
	var ys: Dictionary = {}
	var x_max: float = maxf(viewport.position.x, viewport.end.x - bounds.size.x)
	var x: float = clampf(bounds.position.x, viewport.position.x, x_max) - bounds.position.x
	var y_min: float = viewport.position.y - bounds.position.y
	var y_max: float = viewport.end.y - bounds.end.y
	var y: float = clampf(0.0, y_min, y_max)
	xs[x] = "viewport_clamp" if x != 0.0 else "home"
	for step: float in board.ENEMY_HUD_OFFSET_Y_STEPS:
		add_stage(ys, clampf(y + step, y_min, y_max), "y_step" if step != 0.0 else ("viewport_clamp" if y != 0.0 else "home"))
	var stride: float = bounds.size.y + Clearance.CLEARANCE
	for step: float in [-stride, stride]:
		add_stage(ys, clampf(y + step, y_min, y_max), "contour_height_step")
	for rect: Rect2 in rects:
		if rect.end.x < bounds.position.x + x or rect.position.x > bounds.end.x + x: continue
		add_stage(ys, clampf(rect.end.y + Clearance.CLEARANCE - bounds.position.y, y_min, y_max), "obstacle_edge")
		add_stage(ys, clampf(rect.position.y - Clearance.CLEARANCE - bounds.end.y, y_min, y_max), "obstacle_edge")
	if not (board.presentation.get("hud_obstacle_global_rects", []) as Array).is_empty():
		for shift: float in BOSS_X_STEPS:
			add_stage(xs, clampf(bounds.position.x + shift, viewport.position.x, x_max) - bounds.position.x, "boss_x_shift")
	var preferred: Dictionary = {}
	var offered: Array[Dictionary]
	for dx: float in xs:
		for dy: float in ys:
			var offset := Vector2(dx, dy)
			var score: float = board._enemy_hud_layout_score_for_offset(lines, rects, viewport, offset)
			var stage: String = xs[dx] if xs[dx] == "boss_x_shift" or ys[dy] == "home" else ys[dy]
			offered.append({"offset": offset, "stage": stage, "x_source": xs[dx], "y_source": ys[dy], "score": score})
			if preferred.is_empty() or score < preferred.score:
				var shifted: Array[Rect2] = board._offset_rects(lines, offset)
				preferred = {"stage": stage, "side": "right", "line_rects": shifted, "bounds": board._rects_bounds(shifted), "offset": offset, "score": score}
	var health: Rect2 = board._status_plate_layout.resolve(board, unit, board._unit_health_bar_rect(unit, board._unit_center(unit)))["frame"]
	var crest_rects: Array[Rect2] = crest_obstacles(board, unit, rects)
	var final: Dictionary = Clearance.finish(board, unit, lines, rects, viewport, preferred)
	if final.line_rects != actual.line_rects or final.offset != actual.offset:
		return {"error": "Contour replay differs for %s (replay %s, production %s)" % [unit.key, final.offset, actual.offset]}
	var distance: float = (final.offset as Vector2).length_squared()
	var rejected: Array[Dictionary]
	for candidate: Dictionary in offered:
		var offset: Vector2 = candidate.offset
		if offset == preferred.offset or offset.length_squared() >= distance: continue
		describe(candidate, board, unit, health, lines, reservations, crest_rects, viewport, false)
		var clear_score: float = board._enemy_hud_layout_score_for_offset(lines, [], viewport, offset)
		var displacement_score: float = board._enemy_hud_layout_score_from_areas({"overlap_area": 0.0, "overflow_area": 0.0}, offset)
		candidate["reason"] = "collision_score" if candidate.score > displacement_score else "score_order"
		candidate["viewport_overflow_scored"] = clear_score > displacement_score
		rejected.append(candidate)
	var finish_changed: bool = final != preferred
	var home := {"offset": Vector2.ZERO, "stage": "home"}
	describe(home, board, unit, health, lines, reservations, crest_rects, viewport, true)
	var primary: Array = home.blockers
	if not Clearance._clear(board, unit, preferred.line_rects, rects, crest_rects, viewport, health):
		var failed_preference := {"offset": preferred.offset, "stage": "clearance_finish"}
		describe(failed_preference, board, unit, health, lines, reservations, crest_rects, viewport, true)
		failed_preference["reason"] = "preferred_failed_clearance"
		if (preferred.offset as Vector2).length_squared() < distance: rejected.append(failed_preference)
		if finish_changed and not (failed_preference.blockers as Array).is_empty(): primary = failed_preference.blockers
		var finish_axes: Array = finish_offsets(board, unit, bounds, rects, viewport)
		var winner_found: bool = false
		for dx: float in finish_axes[0]:
			for dy: float in finish_axes[1]:
				var offset := Vector2(dx, dy)
				if offset == final.offset and finish_changed:
					winner_found = true
					break
				if offset.length_squared() >= distance: continue
				var candidate := {"offset": offset, "stage": "clearance_finish"}
				describe(candidate, board, unit, health, lines, reservations, crest_rects, viewport, true)
				candidate["reason"] = "clearance_collision"
				rejected.append(candidate)
			if winner_found: break
		if finish_changed and not winner_found: return {"error": "Finish candidate enumeration differs for %s" % unit.key}
	return {
		"stage": "clearance_finish" if finish_changed else preferred.stage,
		"preferred_stage": preferred.stage, "preferred_offset": point(preferred.offset),
		"home_blockers": home.blockers, "blocker": primary.front().id if not primary.is_empty() else "-",
		"rejected_nearer": rejected, "final_blockers": blockers(board, unit, health, final.line_rects, reservations, crest_rects, viewport, true),
	}

static func add_stage(axis: Dictionary, value: float, stage: String) -> void:
	if not axis.has(value): axis[value] = stage

static func finish_offsets(board: Control, unit: Dictionary, bounds: Rect2, rects: Array[Rect2], viewport: Rect2) -> Array:
	var xs: Array[float]
	var ys: Array[float]
	Clearance._add(xs, clampf(0.0, viewport.position.x - bounds.position.x, viewport.end.x - bounds.end.x))
	Clearance._add(ys, clampf(0.0, viewport.position.y - bounds.position.y, viewport.end.y - bounds.end.y))
	for rect: Rect2 in rects:
		Clearance._add(xs, rect.end.x + Clearance.CLEARANCE - bounds.position.x)
		Clearance._add(xs, rect.position.x - Clearance.CLEARANCE - bounds.end.x)
		Clearance._add(ys, rect.end.y + Clearance.CLEARANCE - bounds.position.y)
		Clearance._add(ys, rect.position.y - Clearance.CLEARANCE - bounds.end.y)
		if bool(unit.get("is_leader", false)):
			Clearance._add(ys, rect.end.y + Clearance.CLEARANCE + board.LEADER_CREST_SIZE - board.LEADER_CREST_SEAT - bounds.position.y)
	Clearance._add(xs, viewport.position.x - bounds.position.x)
	Clearance._add(xs, viewport.end.x - bounds.end.x)
	Clearance._add(ys, viewport.position.y - bounds.position.y)
	Clearance._add(ys, viewport.end.y - bounds.end.y)
	xs.sort_custom(Clearance._nearer)
	ys.sort_custom(Clearance._nearer)
	return [xs, ys]

static func nearest(board: Control, unit: Dictionary, right: Array[Rect2], left: Array[Rect2], occupied: Array[Rect2], fallback: Dictionary) -> Dictionary:
	var viewport: Rect2 = board._enemy_hud_viewport_bounds()
	var health: Rect2 = board._status_plate_layout.resolve(board, unit, board._unit_health_bar_rect(unit, board._unit_center(unit)))["frame"]
	var crest_rects: Array[Rect2] = crest_obstacles(board, unit, occupied)
	var best: Dictionary = {}
	var limit: float = INF
	for side: String in ["right", "left"]:
		var lines: Array[Rect2] = right if side == "right" else left
		if lines.is_empty(): continue
		var bounds: Rect2 = board._rects_bounds(lines)
		var axes: Array = finish_offsets(board, unit, bounds, occupied, viewport)
		var xs: Array[float] = axes[0]
		var ys: Array[float] = axes[1]
		# Add per-line edges so the staggered contour can fit where its
		# bounding box cannot. Search the Cartesian product, including diagonals.
		for line: Rect2 in lines:
			for rect: Rect2 in occupied:
				Clearance._add(xs, rect.end.x + Clearance.CLEARANCE - line.position.x)
				Clearance._add(xs, rect.position.x - Clearance.CLEARANCE - line.end.x)
				Clearance._add(ys, rect.end.y + Clearance.CLEARANCE - line.position.y)
				Clearance._add(ys, rect.position.y - Clearance.CLEARANCE - line.end.y)
		xs.sort_custom(Clearance._nearer)
		ys.sort_custom(Clearance._nearer)
		for x: float in xs:
			if x * x >= limit: break
			for y: float in ys:
				var offset := Vector2(x, y)
				var cost: float = offset.length_squared()
				if cost >= limit: break
				var rect: Rect2 = Rect2(bounds.position + offset, bounds.size)
				if not viewport.encloses(rect): continue
				var shifted: Array[Rect2] = board._offset_rects(lines, offset)
				if not Clearance._clear(board, unit, shifted, occupied, crest_rects, viewport, health): continue
				best = {"side": side, "line_rects": shifted, "bounds": rect, "offset": offset}
				limit = cost
				break
	return fallback if best.is_empty() else best

static func crest_obstacles(board: Control, unit: Dictionary, rects: Array[Rect2]) -> Array[Rect2]:
	var group: Array = board._status_plate_layout.resolve(board, unit, board._unit_health_bar_rect(unit, board._unit_center(unit)))["group_rects"]
	var result: Array[Rect2]
	for rect: Rect2 in rects:
		if not group.has(rect): result.append(rect)
	return result

static func describe(candidate: Dictionary, board: Control, unit: Dictionary, health: Rect2, lines: Array[Rect2], reservations: Array[Dictionary], crest_rects: Array[Rect2], viewport: Rect2, finish: bool) -> void:
	var offset: Vector2 = candidate.offset
	candidate["offset"] = point(offset)
	candidate["blockers"] = blockers(board, unit, health, board._offset_rects(lines, offset), reservations, crest_rects, viewport, finish)

static func blockers(board: Control, unit: Dictionary, health: Rect2, lines: Array[Rect2], reservations: Array[Dictionary], crest_rects: Array[Rect2], viewport: Rect2, finish: bool) -> Array[Dictionary]:
	var hits: Array[Dictionary]
	var crest: Rect2 = board._leader_marker_rect(unit, health, board._rects_bounds(lines)) if finish else Rect2()
	for obstacle: Dictionary in reservations:
		var rect: Rect2 = obstacle.rect
		var area: float = 0.0
		for line: Rect2 in lines: area += board._rect_overlap_area(line, rect)
		var crest_area: float = board._rect_overlap_area(crest, rect) if crest.has_area() and crest_rects.has(rect) else 0.0
		if area > 0.0 or crest_area > 0.0:
			hits.append({"id": obstacle.id, "part": obstacle.part, "rect": box(rect), "line_overlap": area, "crest_overlap": crest_area})
	var outside: float = 0.0
	for line: Rect2 in lines: outside += board._rect_outside_area(line, viewport)
	if outside > 0.0:
		hits.append({"id": "viewport_edge:bounds", "rect": box(viewport), "line_overlap": outside, "crest_overlap": 0.0})
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.line_overlap + a.crest_overlap > b.line_overlap + b.crest_overlap)
	return hits

static func rects_of(reservations: Array[Dictionary]) -> Array[Rect2]:
	var result: Array[Rect2]
	for item: Dictionary in reservations: result.append(item.rect)
	return result

static func point(v: Vector2) -> Array:
	return [v.x, v.y]

static func box(rect: Rect2) -> Array:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
