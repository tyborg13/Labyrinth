extends RefCounted

## Keep the established shoulder layout when clear. Crowded scenes search exact
## obstacle edges using the intent solver's existing 8 px clearance, considering
## the actual crest as well as every independent text line.
const CLEARANCE: float = 8.0
const LEFT_SHOULDER_COST: float = 24.0
const OWNERSHIP_RANGE: float = 80.0
const HERO_MARGIN: float = 1.15
const WIDE_STEP: float = 6.0
const OWNED: int = 1
const NEIGHBOR: int = 2
const HERO_NEAR: int = 3
const FALLBACK: int = 4
const X_STEPS := [0.0, -18.0, 18.0, -36.0, 36.0, -54.0, 54.0, -72.0, 72.0]
const BOSS_X_STEPS := [-120.0, 120.0, -240.0, 240.0, -360.0, 360.0]
const Silhouettes = preload("res://scripts/intent_chip_placement.gd")

static func context(view: Control, unit: Dictionary, obstacles: Array[Rect2]) -> Dictionary:
	if not bool(unit.get("is_leader", false)): return {}
	var anchor: Rect2 = view._unit_health_bar_rect(unit, view._unit_center(unit))
	var own: Dictionary = view._status_plate_layout.resolve(view, unit, anchor)
	var crest_obstacles: Array[Rect2]
	for rect: Rect2 in obstacles:
		if not (own["group_rects"] as Array).has(rect): crest_obstacles.append(rect)
	return {"health": own["frame"], "crest_obstacles": crest_obstacles}

static func solve(view: Control, unit: Dictionary, actor_rect: Rect2, right: Array[Rect2], left: Array[Rect2], obstacles: Array[Rect2], viewport: Rect2, clearance: Dictionary, has_boss_overlay: bool, contour_context: Dictionary) -> Dictionary:
	if not contour_context.has("bodies"):
		contour_context["to_pixels"] = view.get_viewport().get_stretch_transform() * view.get_global_transform_with_canvas() if view.is_inside_tree() else Transform2D.IDENTITY
		contour_context["bodies"] = _rest_bodies(view, contour_context["to_pixels"])
	var to_pixels: Transform2D = contour_context["to_pixels"]
	var bodies: Dictionary = contour_context["bodies"]
	var prior_lines: Dictionary = contour_context.get("lines", {})
	var spaced: Array[Rect2] = obstacles.duplicate()
	for index: int in range(spaced.size()):
		if prior_lines.has(spaced[index]): spaced[index] = spaced[index].grow(CLEARANCE)
	var key: String = view._enemy_hud_actor_key(unit)
	var memo: Dictionary = contour_context.get("solutions", {})
	# The formation can stay still while the HUD rebuilds for hover or status
	# changes. Reuse a contour only when all of its geometry inputs match.
	var signature := [actor_rect, right, left, obstacles, spaced, viewport, clearance, has_boss_overlay, to_pixels, bodies]
	var previous: Dictionary = memo.get(key, {})
	if previous.get("inputs", []) == signature: return previous["layout"]
	var placed: Dictionary = _nearest(view, unit, actor_rect, right, left, obstacles, spaced, viewport, clearance, has_boss_overlay, to_pixels, bodies)
	if placed.is_empty():
		placed = fallback(view, unit, right, obstacles, viewport, has_boss_overlay)
		placed["tier"] = FALLBACK
	memo[key] = {"inputs": signature, "layout": placed}
	return placed

static func _nearest(view: Control, unit: Dictionary, actor_rect: Rect2, right: Array[Rect2], left: Array[Rect2], edges: Array[Rect2], obstacles: Array[Rect2], viewport: Rect2, clearance: Dictionary, has_boss_overlay: bool, to_pixels: Transform2D, bodies: Dictionary) -> Dictionary:
	var owner_key: String = str(unit.get("key", ""))
	var owner: Rect2 = bodies.get(owner_key, to_pixels * actor_rect)
	var neighbors := PackedVector3Array()
	for key: String in bodies:
		if key != owner_key and key != "player": neighbors.append(_body_metric(bodies[key]))
	var owner_metric: Vector3 = _body_metric(owner)
	var hero_metric: Vector3 = _body_metric(bodies.get("player", Rect2()))
	var search := {"view": view, "unit": unit, "edges": edges, "obstacles": obstacles, "viewport": viewport, "clearance": clearance,
		"has_boss_overlay": has_boss_overlay, "to_pixels": to_pixels, "owner": owner, "neighbors": neighbors,
		"hero": hero_metric, "owner_metric": owner_metric}
	var right_bounds: Rect2 = view._rects_bounds(right)
	var left_bounds: Rect2 = view._rects_bounds(left)
	var best := {}
	# A clear owned left home bounds the right search. The right side still
	# wins a tie, regardless of which side supplied the first upper bound.
	var left_pixels: Rect2 = to_pixels * left_bounds
	if gap_squared(left_pixels, owner) <= OWNERSHIP_RANGE * OWNERSHIP_RANGE and _rank(left_pixels.get_center(), owner_metric, neighbors, hero_metric).x == OWNED and clear_at(view, unit, left, left_bounds, obstacles, viewport, clearance, Vector2.ZERO):
		best = {"side": "left", "bounds": left_bounds, "offset": Vector2.ZERO, "cost": LEFT_SHOULDER_COST, "tier": OWNED, "rank": -1}
	best = _nearest_side(search, right, right_bounds, "right", best, false)
	best = _nearest_side(search, left, left_bounds, "left", best, false)
	if best.get("tier", FALLBACK) != OWNED:
		best = _nearest_side(search, right, right_bounds, "right", best, true)
		best = _nearest_side(search, left, left_bounds, "left", best, true)
	if not best.is_empty():
		var lines: Array[Rect2] = right if best.side == "right" else left
		var shifted: Array[Rect2] = view._offset_rects(lines, best.offset)
		best["line_rects"] = shifted
		best["bounds"] = view._rects_bounds(shifted)
	return best

static func _nearest_side(search: Dictionary, lines: Array[Rect2], bounds: Rect2, side: String, best: Dictionary, wide: bool) -> Dictionary:
	var side_cost: float = LEFT_SHOULDER_COST if side == "left" else 0.0
	var viewport: Rect2 = search.viewport
	var ceiling: float = best.cost if best.get("tier", FALLBACK) == OWNED else INF
	if side_cost > ceiling or bounds.size.x > viewport.size.x or bounds.size.y > viewport.size.y: return best
	var view: Control = search.view
	var to_pixels: Transform2D = search.to_pixels
	var scale := Vector2(to_pixels.x.length(), to_pixels.y.length())
	var budget: float = ceiling - side_cost
	var axis_limit := Vector2(budget / scale.x, budget / scale.y)
	var near_owner: Rect2 = to_pixels.affine_inverse() * (search.owner as Rect2).grow(OWNERSHIP_RANGE)
	var range_rect: Rect2 = _owned_offset_range(bounds, viewport, near_owner)
	var axes: Array[Dictionary]
	if wide:
		axes = _wide_axes(range_rect, near_owner.position - bounds.position, scale)
	else:
		axes = _axes(view.ENEMY_HUD_OFFSET_Y_STEPS, lines, bounds, search.edges, viewport, search.has_boss_overlay, axis_limit)
	var clearance: Dictionary = search.clearance
	var y_rank_count: int = axes[1].size()
	var ys: Array = axes[1].keys()
	for dy: float in ys:
		if dy < range_rect.position.y or dy > range_rect.end.y:
			axes[1].erase(dy)
		elif not clearance.is_empty():
			# A crest's horizontal position stays on its health frame.
			var shifted := Rect2(bounds.position + Vector2(0.0, dy), bounds.size)
			if not _crest_clear(view, search.unit, shifted, clearance.health, clearance.crest_obstacles):
				axes[1].erase(dy)
	var xs: Array = axes[0].keys()
	for dx: float in xs:
		if dx < range_rect.position.x or dx > range_rect.end.x:
			axes[0].erase(dx)
	xs = axes[0].keys()
	ys = axes[1].keys()
	if xs.is_empty() or ys.is_empty(): return best
	xs.sort()
	ys.sort()
	var obstacles: Array[Rect2] = search.obstacles
	var blocked: BitMap = _blocked_offsets(xs, ys, lines, obstacles)
	var y_order: Array = _ordered_offsets(axes[1])
	var y_indices: Array[int]
	var y_distances: Array[float]
	for dy: float in y_order:
		y_indices.append(ys.bsearch(dy))
		y_distances.append(absf(dy) * scale.y)
	var pixel_bounds: Rect2 = to_pixels * bounds
	var owner: Rect2 = search.owner
	var neighbors: PackedVector3Array = search.neighbors
	var owner_metric: Vector3 = search.owner_metric
	var hero_metric: Vector3 = search.hero
	for dx: float in _ordered_offsets(axes[0]):
		var x_pixels: float = dx * scale.x
		var best_tier: int = best.get("tier", FALLBACK)
		budget = best.cost - side_cost if best_tier == OWNED else INF
		if absf(x_pixels) > budget: break
		var column: int = xs.bsearch(dx)
		var x_squared: float = x_pixels * x_pixels
		var y_limit: float = sqrt(maxf(0.0, budget * budget - x_squared))
		var stop: int = y_distances.bsearch(y_limit, false)
		while stop < y_distances.size() and is_equal_approx(y_distances[stop], y_limit):
			stop += 1
		for i: int in range(stop):
			if blocked.get_bit(column, y_indices[i]): continue
			var y_pixels: float = y_distances[i]
			var cost: float = sqrt(x_squared + y_pixels * y_pixels) + side_cost
			if best_tier == OWNED and cost > best.cost: break
			var dy: float = y_order[i]
			var offset := Vector2(dx, dy)
			var block := Rect2(pixel_bounds.position + to_pixels.basis_xform(offset), pixel_bounds.size)
			if gap_squared(block, owner) > OWNERSHIP_RANGE * OWNERSHIP_RANGE: continue
			var rank_at_point: Vector2 = _rank(block.get_center(), owner_metric, neighbors, hero_metric)
			var tier: int = int(rank_at_point.x)
			if tier > best_tier: continue
			var rank: int = int(axes[0][dx]) * y_rank_count + int(axes[1][dy])
			if tier == best_tier:
				var previous_ratio: float = best.get("hero_ratio", 0.0)
				if tier == HERO_NEAR and rank_at_point.y < previous_ratio: continue
				if tier != HERO_NEAR or rank_at_point.y == previous_ratio:
					if cost > best.cost: continue
				if cost == best.cost and (tier != HERO_NEAR or rank_at_point.y == previous_ratio):
					var previous_wide: bool = best.get("wide", false)
					if side != best.side:
						if side == "left": continue
					elif wide != previous_wide:
						if wide: continue
					elif rank >= best.rank:
						continue
			if not clear_at(view, search.unit, lines, bounds, obstacles, viewport, clearance, offset): continue
			best = {"side": side, "offset": offset, "cost": cost, "rank": rank, "tier": tier, "wide": wide, "hero_ratio": rank_at_point.y}
			best_tier = tier
	return best

# Use the bounding square of the 80 px ownership radius to rule out entire
# rows and columns. The tier check then applies the Euclidean distance.
static func _owned_offset_range(bounds: Rect2, viewport: Rect2, near_owner: Rect2) -> Rect2:
	var low: Vector2 = (viewport.position - bounds.position).max(near_owner.position - bounds.end)
	var high: Vector2 = (viewport.end - bounds.end).min(near_owner.end - bounds.position)
	return Rect2(low, high - low)

static func _wide_axes(region: Rect2, origin: Vector2, scale: Vector2) -> Array[Dictionary]:
	var offsets: Array[Dictionary]
	for axis: int in range(2):
		var positions := {}
		var step: float = WIDE_STEP / scale[axis]
		var low: float = region.position[axis]
		var high: float = region.end[axis]
		if low <= high:
			var first: int = floori((low - origin[axis]) / step)
			var last: int = ceili((high - origin[axis]) / step)
			for index: int in range(first, last + 1):
				var offset: float = clampf(origin[axis] + index * step, low, high)
				if not positions.has(offset): positions[offset] = positions.size()
		offsets.append(positions)
	return offsets

static func _body_metric(rect: Rect2) -> Vector3:
	var center: Vector2 = rect.get_center()
	var diagonal_squared: float = rect.size.length_squared()
	return Vector3(center.x, center.y, 4.0 / diagonal_squared if diagonal_squared > 0.0 else 0.0)

static func _normalised_squared(point: Vector2, body: Vector3) -> float:
	return point.distance_squared_to(Vector2(body.x, body.y)) * body.z if body.z > 0.0 else INF

# Squaring the normalised distances preserves both the ordering and the
# hero-to-owner ratio ordering, without square roots in the search loop.
static func _rank(point: Vector2, owner: Vector3, neighbors: PackedVector3Array, hero: Vector3) -> Vector2:
	var owner_n: float = _normalised_squared(point, owner)
	var hero_n: float = _normalised_squared(point, hero)
	if hero.z > 0.0 and (hero_n == 0.0 or hero_n < owner_n * HERO_MARGIN * HERO_MARGIN):
		return Vector2(HERO_NEAR, hero_n / owner_n if owner_n > 0.0 else 1.0)
	for neighbor: Vector3 in neighbors:
		if _normalised_squared(point, neighbor) < owner_n:
			return Vector2(NEIGHBOR, 0.0)
	return Vector2(OWNED, 0.0)

static func geometry_tier(block: Rect2, key: String, bodies: Dictionary) -> int:
	if not bodies.has(key): return OWNED
	var owner: Rect2 = bodies[key]
	if gap_squared(block, owner) > OWNERSHIP_RANGE * OWNERSHIP_RANGE: return FALLBACK
	var neighbors := PackedVector3Array()
	for other: String in bodies:
		if other != key and other != "player": neighbors.append(_body_metric(bodies[other]))
	return int(_rank(block.get_center(), _body_metric(owner), neighbors, _body_metric(bodies.get("player", Rect2()))).x)

# In offset space each line/obstacle pair rules out one open rectangle.
# Rasterize these rectangles on the discrete candidate grid, using exact
# axis indices so clear candidates need no pairwise collision search.
static func _blocked_offsets(xs: Array, ys: Array, lines: Array[Rect2], obstacles: Array[Rect2]) -> BitMap:
	var blocked := BitMap.new()
	blocked.create(Vector2i(xs.size(), ys.size()))
	for line: Rect2 in lines:
		for obstacle: Rect2 in obstacles:
			if not obstacle.has_area(): continue
			var left: int = xs.bsearch(obstacle.position.x - line.end.x, false)
			var right: int = xs.bsearch(obstacle.end.x - line.position.x)
			if left >= right: continue
			var top: int = ys.bsearch(obstacle.position.y - line.end.y, false)
			var bottom: int = ys.bsearch(obstacle.end.y - line.position.y)
			if top < bottom: blocked.set_bit_rect(Rect2i(left, top, right - left, bottom - top), true)
	return blocked

static func _axes(steps: Array, lines: Array[Rect2], bounds: Rect2, obstacles: Array[Rect2], viewport: Rect2, has_boss_overlay: bool, limit: Vector2) -> Array[Dictionary]:
	var low: Vector2 = viewport.position - bounds.position
	var high: Vector2 = viewport.end - bounds.end
	var home: Vector2 = Vector2.ZERO.clamp(low, high)
	var xs: Dictionary = {}
	var ys: Dictionary = {}
	for step: float in X_STEPS:
		_rank_offset(xs, clampf(step, low.x, high.x), limit.x)
	for step: float in steps:
		_rank_offset(ys, clampf(home.y + step, low.y, high.y), limit.y)
	var stride: float = bounds.size.y + CLEARANCE
	_rank_offset(ys, clampf(home.y - stride, low.y, high.y), limit.y)
	_rank_offset(ys, clampf(home.y + stride, low.y, high.y), limit.y)
	for obstacle: Rect2 in obstacles:
		# Lines can pass an obstacle edge even when the staggered block's
		# full envelope cannot. The vertical steps still use the block.
		for line: Rect2 in lines:
			_rank_offset(xs, clampf(obstacle.end.x + CLEARANCE - line.position.x, low.x, high.x), limit.x)
			_rank_offset(xs, clampf(obstacle.position.x - CLEARANCE - line.end.x, low.x, high.x), limit.x)
		_rank_offset(ys, clampf(obstacle.end.y + CLEARANCE - bounds.position.y, low.y, high.y), limit.y)
		_rank_offset(ys, clampf(obstacle.position.y - CLEARANCE - bounds.end.y, low.y, high.y), limit.y)
	if has_boss_overlay:
		for shift: float in BOSS_X_STEPS: _rank_offset(xs, clampf(shift, low.x, high.x), limit.x)
	var axes: Array[Dictionary]
	axes.append(xs)
	axes.append(ys)
	return axes

static func _rank_offset(axis: Dictionary, value: float, limit: float) -> void:
	if (absf(value) <= limit or is_equal_approx(absf(value), limit)) and not axis.has(value):
		axis[value] = axis.size()

static func _ordered_offsets(axis: Dictionary) -> Array:
	var values: Array = axis.keys()
	values.sort_custom(func(a: float, b: float) -> bool:
		return int(axis[a]) < int(axis[b]) if absf(a) == absf(b) else absf(a) < absf(b))
	return values

static func _rest_bodies(view: Control, to_pixels: Transform2D) -> Dictionary:
	var bodies: Dictionary = {}
	for actor: Dictionary in view._visible_units():
		if actor.get("death_animation", false) or actor.role == "npc" or view._unit_is_preview_echo(actor): continue
		if not (view._umbra_actor_clip_for_unit(actor) as Dictionary).is_empty(): continue
		var rect: Rect2 = Silhouettes.unit_rest_silhouette(view, actor).get("rect", Rect2())
		if rect.has_area(): bodies[actor.key] = to_pixels * rect
	return bodies

static func gap_squared(a: Rect2, b: Rect2) -> float:
	var x: float = maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var y: float = maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return x * x + y * y

static func clear_at(view: Control, unit: Dictionary, lines: Array[Rect2], bounds: Rect2, obstacles: Array[Rect2], viewport: Rect2, clearance: Dictionary, offset: Vector2) -> bool:
	var shifted_bounds := Rect2(bounds.position + offset, bounds.size)
	if lines.is_empty() or not viewport.encloses(shifted_bounds): return false
	for obstacle: Rect2 in obstacles:
		if not shifted_bounds.intersects(obstacle): continue
		for line: Rect2 in lines:
			if Rect2(line.position + offset, line.size).intersects(obstacle): return false
	if not clearance.is_empty():
		return _crest_clear(view, unit, shifted_bounds, clearance.health, clearance.crest_obstacles)
	return true

static func _crest_clear(view: Control, unit: Dictionary, bounds: Rect2, health: Rect2, obstacles: Array[Rect2]) -> bool:
	var crest: Rect2 = view._leader_marker_rect(unit, health, bounds)
	if crest.has_area():
		for obstacle: Rect2 in obstacles:
			if crest.intersects(obstacle): return false
	return true

static func fallback(view: Control, unit: Dictionary, lines: Array[Rect2], obstacles: Array[Rect2], viewport: Rect2, has_boss_overlay: bool) -> Dictionary:
	var bounds: Rect2 = view._rects_bounds(lines)
	var max_x: float = maxf(viewport.position.x, viewport.end.x - bounds.size.x)
	var dx: float = clampf(bounds.position.x, viewport.position.x, max_x) - bounds.position.x
	var min_y: float = viewport.position.y - bounds.position.y
	var max_y: float = viewport.end.y - bounds.end.y
	var dy: float = clampf(0.0, min_y, max_y)
	var xs: Array[float]
	var ys: Array[float]
	_add(xs, dx)
	for step: float in view.ENEMY_HUD_OFFSET_Y_STEPS:
		_add(ys, clampf(dy + step, min_y, max_y))
	var stride: float = bounds.size.y + CLEARANCE
	_add(ys, clampf(dy - stride, min_y, max_y))
	_add(ys, clampf(dy + stride, min_y, max_y))
	for obstacle: Rect2 in obstacles:
		if obstacle.end.x < bounds.position.x + dx or obstacle.position.x > bounds.end.x + dx: continue
		_add(ys, clampf(obstacle.end.y + CLEARANCE - bounds.position.y, min_y, max_y))
		_add(ys, clampf(obstacle.position.y - CLEARANCE - bounds.end.y, min_y, max_y))
	if has_boss_overlay:
		for shift: float in BOSS_X_STEPS:
			_add(xs, clampf(bounds.position.x + shift, viewport.position.x, max_x) - bounds.position.x)
	var best: Dictionary = {}
	var best_score: float = INF
	for x: float in xs:
		for y: float in ys:
			var offset := Vector2(x, y)
			var score: float = view._enemy_hud_layout_score_for_offset(lines, obstacles, viewport, offset, best_score)
			if score >= best_score: continue
			var shifted: Array[Rect2] = view._offset_rects(lines, offset)
			best = {"score": score, "side": "right", "line_rects": shifted, "bounds": view._rects_bounds(shifted), "offset": offset}
			best_score = score
	return finish(view, unit, lines, obstacles, viewport, best)


static func finish(view: Control, unit: Dictionary, lines: Array[Rect2], obstacles: Array[Rect2], viewport: Rect2, preferred: Dictionary) -> Dictionary:
	var anchor: Rect2 = view._unit_health_bar_rect(unit, view._unit_center(unit))
	var own: Dictionary = view._status_plate_layout.resolve(view, unit, anchor)
	var health: Rect2 = own["frame"]
	var crest_obstacles: Array[Rect2]
	for rect: Rect2 in obstacles:
		if not (own["group_rects"] as Array).has(rect): crest_obstacles.append(rect)
	if _clear(view, unit, preferred.get("line_rects", []), obstacles, crest_obstacles, viewport, health): return preferred
	var bounds: Rect2 = view._rects_bounds(lines)
	var xs: Array[float]
	var ys: Array[float]
	_add(xs, clampf(0.0, viewport.position.x - bounds.position.x, viewport.end.x - bounds.end.x))
	_add(ys, clampf(0.0, viewport.position.y - bounds.position.y, viewport.end.y - bounds.end.y))
	for rect: Rect2 in obstacles:
		_add(xs, rect.end.x + CLEARANCE - bounds.position.x)
		_add(xs, rect.position.x - CLEARANCE - bounds.end.x)
		_add(ys, rect.end.y + CLEARANCE - bounds.position.y)
		_add(ys, rect.position.y - CLEARANCE - bounds.end.y)
		# If a leader's intent rises above its bar, the crest follows its top.
		if bool(unit.get("is_leader", false)):
			_add(ys, rect.end.y + CLEARANCE + view.LEADER_CREST_SIZE - view.LEADER_CREST_SEAT - bounds.position.y)
	_add(xs, viewport.position.x - bounds.position.x)
	_add(xs, viewport.end.x - bounds.end.x)
	_add(ys, viewport.position.y - bounds.position.y)
	_add(ys, viewport.end.y - bounds.end.y)
	xs.sort_custom(_nearer)
	ys.sort_custom(_nearer)
	if bool(unit.get("is_leader", false)) and health.has_area():
		var clear_ys: Array[float]
		for y: float in ys:
			var shifted := Rect2(bounds.position + Vector2(0.0, y), bounds.size)
			if _crest_clear(view, unit, shifted, health, crest_obstacles): clear_ys.append(y)
		ys = clear_ys
	for x: float in xs:
		for y: float in ys:
			var offset := Vector2(x, y)
			var shifted: Array[Rect2] = view._offset_rects(lines, offset)
			if _clear(view, unit, shifted, obstacles, crest_obstacles, viewport, health):
				return {"side": "right", "line_rects": shifted, "bounds": view._rects_bounds(shifted), "offset": offset}
	return preferred

static func _clear(view: Control, unit: Dictionary, lines: Array, obstacles: Array[Rect2], crest_obstacles: Array[Rect2], viewport: Rect2, health: Rect2) -> bool:
	if lines.is_empty(): return false
	for line: Rect2 in lines:
		if not viewport.encloses(line): return false
		for obstacle: Rect2 in obstacles:
			if line.intersects(obstacle, false): return false
	return _crest_clear(view, unit, view._rects_bounds(lines), health, crest_obstacles)

static func _add(values: Array[float], value: float) -> void:
	if not values.has(value): values.append(value)

static func _nearer(a: float, b: float) -> bool:
	return a < b if is_equal_approx(absf(a), absf(b)) else absf(a) < absf(b)
