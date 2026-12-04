extends RefCounted
## Tile vertices run top, right, bottom, left. Each direction crosses the
## edge from that vertex to the next. A corner bit refers to the vertex itself.
const NEIGHBORS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

static func masks(owners: Dictionary, tile: Vector2i, key: String) -> Vector2i:
	var edges: int = 0
	var corners: int = 0
	for i: int in 4:
		if not owners.get(tile + NEIGHBORS[i], []).has(key):
			edges |= 1 << i
	for i: int in 4:
		var previous: int = (i + 3) % 4
		if edges & ((1 << previous) | (1 << i)): continue
		if not owners.get(tile + NEIGHBORS[previous] + NEIGHBORS[i], []).has(key):
			corners |= 1 << i
	return Vector2i(edges, corners)

# Opt-in proof counter; the normal renderer leaves it disabled.
static var strip_calls: int = -1

static func strips(polygon: PackedVector2Array, mask: Vector2i, inset: float, width: float, total_depth: float = 0.0) -> Array[PackedVector2Array]:
	if strip_calls >= 0: strip_calls += 1
	var result: Array[PackedVector2Array]
	if mask == Vector2i.ZERO: return result
	# At a seam, move along the incident tile edge to meet the adjoining
	# strip. At a turn, bisect the corner so both arms share exactly one cut.
	var ray: Vector2 = polygon[1] - polygon[0]
	var other: Vector2 = polygon[3] - polygon[0]
	var altitude: float = absf(ray.cross(other)) / other.length()
	var scale: float = minf(1.0, altitude * 0.5 / maxf(total_depth, inset + width))
	var start: float = inset * scale
	var end: float = (inset + width) * scale
	for i: int in 4:
		var previous: int = (i + 3) % 4
		var next: int = (i + 1) % 4
		if mask.x & (1 << i):
			var strip := PackedVector2Array([
				_edge_point(polygon, i, previous, start, bool(mask.x & (1 << previous))),
				_edge_point(polygon, next, (next + 1) % 4, start, bool(mask.x & (1 << next))),
				_edge_point(polygon, next, (next + 1) % 4, end, bool(mask.x & (1 << next))),
				_edge_point(polygon, i, previous, end, bool(mask.x & (1 << previous))),
			])
			if strip[2].is_equal_approx(strip[3]): strip.remove_at(3)
			result.append(strip)
		if mask.y & (1 << i):
			var inner_start: Vector2 = _edge_point(polygon, i, previous, start, true)
			var inner_end: Vector2 = _edge_point(polygon, i, previous, end, true)
			# Both incident edges are internal seams. The two arms meet
			# here inside this tile, around the missing diagonal.
			for along: int in [previous, next]:
				var arm := PackedVector2Array([
					_edge_point(polygon, i, along, start, false),
					_edge_point(polygon, i, along, end, false),
					inner_end,
				])
				if start > 0.0: arm.append(inner_start)
				result.append(arm)
	return result

static func _edge_point(polygon: PackedVector2Array, vertex: int, along: int, distance: float, miter: bool) -> Vector2:
	var from: Vector2 = polygon[vertex]
	var ray: Vector2 = polygon[along] - from
	var other: Vector2 = polygon[(2 * vertex - along + 4) % 4] - from
	# The two incident edges of an isometric diamond have equal lengths.
	var altitude: float = absf(ray.cross(other)) / other.length()
	if is_zero_approx(altitude): return from
	var offset: Vector2 = ray + other if miter else ray
	return from + offset * minf(distance / altitude, 0.5)
