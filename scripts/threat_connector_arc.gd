extends RefCounted

const Style = preload("res://scripts/threat_connector_style.gd")

static func build(center: Vector2, target: Vector2, footprint_size: float, tile_height: float, zoom: float,
		hidden: bool, diagnostics: Variant = null, start_is_lifted: bool = false) -> Array[Dictionary]:
	var start: Vector2 = center
	var first_dash: float = 0.0 if start_is_lifted else Style.DASH_START_PX * zoom
	if not start_is_lifted:
		start -= Vector2(0.0, tile_height * (Style.ARC_START_TILE_HEIGHT + Style.ARC_FOOTPRINT_LIFT * (footprint_size - 1.0)))
	var angle: float = _angle_from_vertical(target - start)
	var control: Vector2 = _control_point(start, target, zoom, angle)
	var original: Dictionary = _fit(start, target, control, zoom, first_dash)
	var fit: Dictionary = original
	var rebuilt: bool = _misses_target(original, zoom, first_dash)
	var alternate: Dictionary
	if rebuilt:
		var doubled: Vector2 = control
		doubled.x += control.x - (start.x + target.x) * 0.5
		alternate = _fit(start, target, doubled, zoom, first_dash)
		var old_has_source: bool = original["first"] >= 0.0
		var new_has_source: bool = alternate["first"] >= 0.0
		if (new_has_source and not old_has_source) or (old_has_source == new_has_source and alternate["largest_gap"] < original["largest_gap"]):
			fit = alternate

	# Judge gaps on the geometry before applying the authored hidden-source fade.
	var shapes: Array[Dictionary] = fit["shapes"]
	var head: Dictionary = shapes[-1]
	head["bowed"] = angle < Style.ARC_STEEP_ANGLE_DEGREES
	if hidden:
		var visible: Array[Dictionary]
		for i: int in range(shapes.size() - 1):
			var shape: Dictionary = shapes[i]
			var fade: float = hidden_alpha(shape["arc_from"], fit["total"])
			if fade > 0.0:
				shape["alpha"] = fade
				visible.append(shape)
		if visible.size() == 1 and not is_equal_approx(visible[0]["arc_from"], Style.DASH_START_PX * zoom):
			visible.clear()
		visible.append(head)
		shapes = visible
	elif start_is_lifted:
		# The last stroke and the head stay at their fitted opacity.
		for i: int in range(shapes.size() - 2):
			var shape: Dictionary = shapes[i]
			var distance: float = float(shape["arc_from"]) / (Style.ARC_ORIGIN_FADE_PX * zoom)
			var fade: float = clampf(lerpf(Style.ARC_ORIGIN_FADE_FLOOR, 1.0, distance), Style.ARC_ORIGIN_FADE_FLOOR, 1.0)
			shape["alpha"] *= fade
	if diagnostics != null:
		diagnostics.merge(fit, true)
		diagnostics["rebuilt"] = rebuilt
		diagnostics["doubled"] = not is_same(fit, original)
		diagnostics["misses_target"] = _misses_target(fit, zoom, first_dash)
		if rebuilt:
			diagnostics["original_fit"] = original
			diagnostics["alternate_fit"] = alternate
	return shapes

static func _misses_target(fit: Dictionary, zoom: float, first_dash: float) -> bool:
	return not is_equal_approx(fit["first"], first_dash) or fit["largest_gap"] > Style.DASH_MAX_BREAK_PX * zoom

static func _fit(start: Vector2, target: Vector2, control: Vector2, zoom: float, first_dash: float) -> Dictionary:
	var points := PackedVector2Array()
	var lengths := PackedFloat64Array()
	var polygon_length: float = start.distance_to(control) + control.distance_to(target)
	var samples: int = clampi(ceili(polygon_length / Style.ARC_SAMPLE_SPACING_PX), Style.ARC_MIN_SAMPLES, Style.ARC_MAX_SAMPLES)
	points.resize(samples + 1)
	lengths.resize(samples + 1)
	points[0] = start
	var previous: Vector2 = start
	var total: float = 0.0
	for i: int in range(1, samples + 1):
		var t: float = float(i) / samples
		var point: Vector2 = start.lerp(control, t).lerp(control.lerp(target, t), t)
		total += previous.distance_to(point)
		points[i] = point
		lengths[i] = total
		previous = point
	var head_length: float = Style.ARC_HEAD_LENGTH_PX * zoom
	var head_anchor: float = maxf(0.0, total - head_length)
	var head_index: int = maxi(1, lengths.bsearch(head_anchor))
	var tangent: Vector2 = (target - _point_at(points, lengths, head_anchor, head_index)).normalized()
	var head_base: Vector2 = target - tangent * head_length
	var flank: Vector2 = tangent.orthogonal() * Style.ARC_HEAD_HALF_WIDTH_PX * zoom
	var head := PackedVector2Array([
		target, head_base + flank, target - tangent * head_length * Style.ARC_HEAD_NOTCH, head_base - flank
	])
	var limit: float = head_anchor - Style.DASH_HEAD_GAP_PX * zoom
	var spans: PackedFloat64Array = _dash_spans(limit, zoom, first_dash)
	var first_end: float = first_dash + Style.DASH_MIN_TRIMMED_PX * zoom
	if not spans.is_empty() and first_end <= limit:
		spans[1] = maxf(spans[1], first_end)
	var obstacles: Array[PackedVector2Array]
	var obstacle_bounds: Array[Rect2]
	obstacles.append(head)
	obstacle_bounds.append(_clearance_bounds(head))
	var shapes: Array[Dictionary]
	var stroke_bounds: Array[Rect2]
	stroke_bounds.append(Rect2())
	var trimmed: int = 0
	var dropped: int = 0
	var first: float = -1.0
	var last_end: float = 0.0
	var largest_gap: float = 0.0
	# At most 17 stroke candidates per nominal dash (1 full, 8 per end).
	# Each candidate tests up to 3 polygons (head, source, previous piece):
	# at most 51D comparisons across both fits for D total nominal dashes.
	for i: int in range(0, spans.size(), 2):
		var begin: float = spans[i]
		var finish: float = spans[i + 1]
		if i == 0 and limit < first_end:
			dropped = spans.size() / 2
			break
		var dash: PackedVector2Array = _stroke(points, lengths, begin, finish, zoom, stroke_bounds)
		var bounds: Rect2 = stroke_bounds[0]
		if not _clears(dash, bounds, obstacles, obstacle_bounds):
			var prefix: Dictionary = _trim_end(points, lengths, begin, finish, zoom, obstacles, obstacle_bounds)
			var piece: Dictionary = prefix
			if i > 0:
				var suffix: Dictionary = _trim_end(points, lengths, finish, begin, zoom, obstacles, obstacle_bounds)
				if suffix["length"] > prefix["length"]: piece = suffix
			if piece["polygon"].is_empty():
				if i == 0:
					dropped = spans.size() / 2
					break
				dropped += 1
				continue
			var free_end: float = piece["end"]
			if is_same(piece, prefix): finish = free_end
			else: begin = free_end
			dash = piece["polygon"]
			bounds = _bounds(dash)
			trimmed += 1
		if shapes.is_empty(): first = begin
		bounds = bounds.grow(Style.DASH_POLYGON_CLEARANCE_PX)
		if obstacles.size() < 3:
			obstacles.append(dash)
			obstacle_bounds.append(bounds)
		else:
			obstacles[2] = dash
			obstacle_bounds[2] = bounds
		largest_gap = maxf(largest_gap, begin - last_end)
		last_end = finish
		shapes.append({"polygon": dash, "alpha": 1.0, "arc_from": begin, "arc_to": finish})
	largest_gap = maxf(largest_gap, head_anchor - last_end)
	shapes.append({"polygon": head, "alpha": 1.0, "arc_from": head_anchor})
	return {"shapes": shapes, "spans": spans, "trimmed": trimmed, "dropped": dropped,
		"first": first, "largest_gap": largest_gap, "total": total}

static func _trim_end(points: PackedVector2Array, lengths: PackedFloat64Array, anchor: float, far_end: float,
		zoom: float, obstacles: Array[PackedVector2Array], obstacle_bounds: Array[Rect2]) -> Dictionary:
	var min_length: float = Style.DASH_MIN_TRIMMED_PX * zoom
	var upper: float = absf(far_end - anchor)
	var lower: float = 0.0
	var end: float = anchor
	var polygon := PackedVector2Array()
	var stroke_bounds: Array[Rect2]
	stroke_bounds.append(Rect2())
	if upper >= min_length:
		var direction: float = signf(far_end - anchor)
		for step: int in Style.DASH_TRIM_STEPS:
			var length: float = min_length if step == 0 else (lower + upper) * 0.5
			var candidate_end: float = anchor + length * direction
			var candidate: PackedVector2Array = _stroke(points, lengths, minf(anchor, candidate_end), maxf(anchor, candidate_end), zoom, stroke_bounds)
			if _clears(candidate, stroke_bounds[0], obstacles, obstacle_bounds):
				lower = length
				end = candidate_end
				polygon = candidate
			elif step == 0:
				break
			else:
				upper = length
	return {"end": end, "length": lower, "polygon": polygon}

static func _angle_from_vertical(chord: Vector2) -> float:
	return rad_to_deg(atan2(absf(chord.x), absf(chord.y)))

static func _control_point(start: Vector2, target: Vector2, zoom: float, angle: float) -> Vector2:
	var chord: Vector2 = target - start
	var lift: float = Style.ARC_DISTANCE_LIFT * chord.length() + Style.ARC_CONTROL_LIFT_PX * zoom
	var control := Vector2((start.x + target.x) * 0.5, minf(start.y, target.y) - lift)
	if angle < Style.ARC_STEEP_ANGLE_DEGREES:
		var side: float = -1.0 if chord.x < 0.0 else 1.0
		control.x += side * lift * (1.0 - angle / Style.ARC_STEEP_ANGLE_DEGREES)
	return control

static func _dash_spans(limit: float, zoom: float, first: float) -> PackedFloat64Array:
	var spans := PackedFloat64Array()
	var length: float = Style.DASH_LENGTH_PX * zoom
	var gap: float = Style.DASH_GAP_PX * zoom
	var stride: float = length + gap
	var count: int = ceili((limit - first) / stride)
	if count <= 0: return spans

	var overflow: float = maxf(0.0, limit - (first + (count - 1) * stride + length))
	var adjusted_gaps: int = ceili(overflow / (Style.DASH_GAP_TOLERANCE_PX * zoom))
	var gap_slack: float = 0.0
	if adjusted_gaps >= count:
		# A short run has too few gaps to absorb the remainder. Fit one more
		# trimmed stroke and use the authored spacing for the whole run.
		count += 1
		length = (limit - first - (count - 1) * gap) / count
		stride = length + gap
	elif adjusted_gaps > 0:
		# Spread the remaining distance over the minimum number of trailing
		# gaps. The earlier pattern and the last dash endpoints stay put.
		gap_slack = overflow / adjusted_gaps

	for i: int in count:
		var shift: float = maxi(0, i - (count - 1 - adjusted_gaps)) * gap_slack
		var begin: float = first + i * stride + shift
		var end: float = limit if i == count - 1 else begin + length
		spans.append(begin)
		spans.append(end)
	return spans

static func _bounds(polygon: PackedVector2Array) -> Rect2:
	var bounds := Rect2(polygon[0], Vector2.ZERO)
	for point: Vector2 in polygon: bounds = bounds.expand(point)
	return bounds

static func _clearance_bounds(polygon: PackedVector2Array) -> Rect2:
	return _bounds(polygon).grow(Style.DASH_POLYGON_CLEARANCE_PX)

static func _clears(dash: PackedVector2Array, bounds: Rect2, obstacles: Array[PackedVector2Array], obstacle_bounds: Array[Rect2]) -> bool:
	for i: int in obstacles.size():
		if bounds.intersects(obstacle_bounds[i]) and not _clears_polygon(dash, obstacles[i]): return false
	return true

static func _clears_polygon(dash: PackedVector2Array, other: PackedVector2Array) -> bool:
	if dash.size() == other.size() and _axially_separated(dash, other): return true
	if Geometry2D.is_point_in_polygon(dash[0], other) or Geometry2D.is_point_in_polygon(other[0], dash): return false
	var gap_squared: float = Style.DASH_POLYGON_CLEARANCE_PX * Style.DASH_POLYGON_CLEARANCE_PX
	for i: int in dash.size():
		var a: Vector2 = dash[i - 1]
		var b: Vector2 = dash[i]
		for j: int in other.size():
			var c: Vector2 = other[j - 1]
			var d: Vector2 = other[j]
			if b.distance_squared_to(Geometry2D.get_closest_point_to_segment(b, c, d)) < gap_squared: return false
			if d.distance_squared_to(Geometry2D.get_closest_point_to_segment(d, a, b)) < gap_squared: return false
			if Geometry2D.segment_intersects_segment(a, b, c, d) != null: return false
	return true

static func _axially_separated(dash: PackedVector2Array, other: PackedVector2Array) -> bool:
	# A separating projection certifies the Euclidean gap even where the
	# screen-aligned boxes overlap for strokes at a diagonal.
	var axis: Vector2 = (dash[0] - other[0]).normalized()
	var lower: float = INF
	var upper: float = -INF
	for point: Vector2 in dash: lower = minf(lower, point.dot(axis))
	for point: Vector2 in other: upper = maxf(upper, point.dot(axis))
	return lower - upper > Style.DASH_POLYGON_CLEARANCE_PX

static func polygon_clearance(first: PackedVector2Array, second: PackedVector2Array) -> float:
	if Geometry2D.is_point_in_polygon(first[0], second) or Geometry2D.is_point_in_polygon(second[0], first): return 0.0
	var distance: float = INF
	for i: int in first.size():
		var a: Vector2 = first[i - 1]
		var b: Vector2 = first[i]
		for j: int in second.size():
			var c: Vector2 = second[j - 1]
			var d: Vector2 = second[j]
			if Geometry2D.segment_intersects_segment(a, b, c, d) != null: return 0.0
			distance = minf(distance, b.distance_to(Geometry2D.get_closest_point_to_segment(b, c, d)))
			distance = minf(distance, d.distance_to(Geometry2D.get_closest_point_to_segment(d, a, b)))
	return distance

static func hidden_alpha(distance: float, length: float) -> float:
	return clampf((distance / length - Style.HIDDEN_RAMP_START) / Style.HIDDEN_RAMP_SPAN, 0.0, 1.0)

static func _point_at(points: PackedVector2Array, lengths: PackedFloat64Array, distance: float, i: int) -> Vector2:
	var span: float = lengths[i] - lengths[i - 1]
	return points[i - 1].lerp(points[i], (distance - lengths[i - 1]) / span) if span > 0.0 else points[i]

static func _stroke(points: PackedVector2Array, lengths: PackedFloat64Array, start: float, finish: float,
		zoom: float, bounds: Array[Rect2]) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	var count: int = Style.DASH_STROKE_SEGMENTS + 1
	polygon.resize(count * 2)
	var lower := Vector2.INF
	var upper := -Vector2.INF
	var width_scale: float = zoom * 0.5
	var total: float = lengths[-1]
	for step: int in count:
		var distance: float = lerpf(start, finish, float(step) / Style.DASH_STROKE_SEGMENTS)
		var i: int = maxi(1, lengths.bsearch(distance))
		var tangent: Vector2 = points[mini(i + 1, points.size() - 1)] - points[i - 1]
		var width: float = lerpf(Style.DASH_START_WIDTH_PX, Style.DASH_END_WIDTH_PX, distance / total)
		var normal: Vector2 = tangent.normalized().orthogonal() * width * width_scale
		var point: Vector2 = _point_at(points, lengths, distance, i)
		polygon[step] = point + normal
		polygon[count * 2 - 1 - step] = point - normal
		var half_extents: Vector2 = normal.abs()
		lower = lower.min(point - half_extents)
		upper = upper.max(point + half_extents)
	bounds[0] = Rect2(lower, upper - lower)
	return polygon
