extends RefCounted

const CLEARANCE_TOLERANCE_PX: float = 0.01

static func choose(centers: PackedVector2Array, scores: PackedFloat64Array, count: int, diameter: float, score_tie: float) -> PackedVector2Array:
	var size: int = centers.size()
	# The candidates are collinear, so checking consecutive centres checks all
	# pairwise separations. Nine samples give at most 512 subsets to inspect.
	var valid_sets: Array[Dictionary]
	var minimum: float = INF
	if count <= size:
		for mask: int in range(1, 1 << size):
			if _sample_count(mask) != count: continue
			var indices := PackedInt32Array()
			var score: float = 0.0
			var index_sum: int = 0
			for index: int in range(size):
				if (mask & (1 << index)) == 0: continue
				if not indices.is_empty() and centers[indices[-1]].distance_to(centers[index]) < diameter: break
				indices.append(index)
				score += scores[index]
				index_sum += index
			if indices.size() != count: continue
			minimum = minf(minimum, score)
			valid_sets.append({"indices": indices, "score": score, "offset": absi(2 * index_sum - count * (size - 1))})
	var best: Dictionary = {}
	for candidate: Dictionary in valid_sets:
		if candidate["score"] <= minimum + score_tie and (best.is_empty() or candidate["offset"] < best["offset"]):
			best = candidate
	var chosen := PackedVector2Array()
	if best.is_empty():
		for index: int in range(count):
			chosen.append(centers[0].lerp(centers[-1], float(index) / (count - 1)))
	else:
		for index: int in best["indices"]: chosen.append(centers[index])
	return chosen

static func _sample_count(mask: int) -> int:
	var count: int = 0
	while mask > 0:
		mask &= mask - 1
		count += 1
	return count

static func clear_number(rect: Rect2, center: Vector2, centers: PackedVector2Array, radius: float, evidence: Variant = null) -> Rect2:
	# At this fixed x, each other disc forbids one interval of numeral top
	# positions. Visit intervals from top to bottom: once passed, an interval
	# cannot be entered again. Advance to the full-radius boundary, accepting
	# subpixel contact when the rounded edge already clears to tolerance.
	var intervals: Array[Vector3]
	var cutoff: float = maxf(0.0, radius - CLEARANCE_TOLERANCE_PX)
	var skipped_owner: bool = false
	for other: Vector2 in centers:
		if not skipped_owner and other == center:
			skipped_owner = true
			continue
		var dx: float = absf(other.x - clampf(other.x, rect.position.x, rect.end.x))
		if dx >= cutoff: continue
		var tolerance_span: float = sqrt(cutoff * cutoff - dx * dx)
		var full_span: float = sqrt(radius * radius - dx * dx)
		intervals.append(Vector3(other.y - tolerance_span - rect.size.y, other.y + tolerance_span, other.y + full_span))
	intervals.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
	var passes: int = 0
	for interval: Vector3 in intervals:
		passes += 1
		if rect.position.y <= interval.x: break
		if rect.position.y < interval.y: rect.position.y = interval.z
	if evidence != null: evidence["passes"] = passes
	return rect
