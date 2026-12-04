extends RefCounted
## Screen-space area and line-union measurements for the census.

const EPSILON := 0.00001

static func rect_polygon(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
		rect.end, Vector2(rect.position.x, rect.end.y)])

static func polygon_area(polygon: PackedVector2Array) -> float:
	var twice: float = 0.0
	for i: int in polygon.size():
		twice += polygon[i].cross(polygon[(i + 1) % polygon.size()])
	return absf(twice) * 0.5

static func bounds(polygon: PackedVector2Array) -> Rect2:
	var result := Rect2(polygon[0], Vector2.ZERO)
	for point: Vector2 in polygon: result = result.expand(point)
	return result

static func covered_area(polygon: PackedVector2Array, blockers: Array[Rect2]) -> float:
	if not polygon.size(): return 0.0
	var limits: Rect2 = bounds(polygon)
	var strips: Array[Rect2]
	var edges := PackedFloat64Array()
	for blocker: Rect2 in blockers:
		var overlap: Rect2 = limits.intersection(blocker)
		if not overlap.has_area(): continue
		strips.append(overlap)
		edges.append(overlap.position.x)
		edges.append(overlap.end.x)
	if edges.is_empty(): return 0.0
	edges.sort()
	var area: float = 0.0
	for i: int in range(1, edges.size()):
		var left: float = edges[i - 1]
		var right: float = edges[i]
		if right - left <= EPSILON: continue
		var ys: Array[Vector2]
		for strip: Rect2 in strips:
			if strip.position.x >= right or strip.end.x <= left: continue
			ys.append(Vector2(strip.position.y, strip.end.y))
		for span: Vector2 in union(ys):
			var slab := Rect2(left, span.x, right - left, span.y - span.x)
			for piece: PackedVector2Array in Geometry2D.intersect_polygons(polygon, rect_polygon(slab)):
				area += polygon_area(piece)
	return area

# Segment parameter interval within an axis-aligned rectangle. Zero-length
# intersections along a tile edge do not incur a crossing.
static func interval(a: Vector2, b: Vector2, rect: Rect2, include_edges: bool = false) -> Vector2:
	var direction: Vector2 = b - a
	var lo: float = 0.0
	var hi: float = 1.0
	for axis: int in 2:
		if absf(direction[axis]) < EPSILON:
			if a[axis] < rect.position[axis] - EPSILON or a[axis] > rect.end[axis] + EPSILON: return Vector2.ZERO
			if not include_edges and (a[axis] <= rect.position[axis] + EPSILON or a[axis] >= rect.end[axis] - EPSILON): return Vector2.ZERO
			continue
		var enter: float = (rect.position[axis] - a[axis]) / direction[axis]
		var exit: float = (rect.end[axis] - a[axis]) / direction[axis]
		lo = maxf(lo, minf(enter, exit))
		hi = minf(hi, maxf(enter, exit))
	return Vector2(lo, hi) if hi - lo > EPSILON else Vector2.ZERO

static func union(spans: Array[Vector2]) -> Array[Vector2]:
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var merged: Array[Vector2]
	for span: Vector2 in spans:
		if merged.is_empty() or span.x > merged[-1].y:
			merged.append(span)
		else:
			merged[-1] = Vector2(merged[-1].x, maxf(span.y, merged[-1].y))
	return merged

static func covered_length(a: Vector2, b: Vector2, blockers: Array[Rect2]) -> float:
	var spans: Array[Vector2]
	for blocker: Rect2 in blockers:
		var span: Vector2 = interval(a, b, blocker)
		if span != Vector2.ZERO: spans.append(span)
	var fraction: float = 0.0
	for span: Vector2 in union(spans): fraction += span.y - span.x
	return a.distance_to(b) * fraction
