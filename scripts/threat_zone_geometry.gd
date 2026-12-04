extends RefCounted
## Project the existing exposed contour edges and bin them into the floor
## tiles they can reach. The receiving tile's diamond clips the shader.
const Style = preload("res://scripts/threat_zone_style.gd")
const CORNERS := [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]

static func groups(coverage: Dictionary, floor: Dictionary) -> Array[Dictionary]:
	var by_key: Dictionary
	for tile: Vector2i in coverage.get("owners", {}):
		if not floor.has(tile): continue
		for key: String in coverage["owners"][tile]:
			if not key.begins_with("enemy_") or coverage["layered_keys"].has(key): continue
			var group: Dictionary = by_key.get_or_add(key, {})
			var mask: Vector2i = coverage["contours"][tile].get(key, Vector2i.ZERO)
			group[tile] = Vector2(coverage["key_alphas"][tile][key], mask.x)
	var result: Array[Dictionary]
	var order: Array = coverage.get("key_order", [])
	for key: String in order:
		if by_key.has(key): result.append({"key": key, "tiles": by_key[key]})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.tiles.size() == b.tiles.size(): return order.find(a.key) < order.find(b.key)
		return a.tiles.size() > b.tiles.size())
	var earlier: Dictionary
	for group: Dictionary in result:
		var tiles: Dictionary = group["tiles"]
		group["keyline"] = tiles.keys().any(func(tile: Vector2i) -> bool: return earlier.has(tile))
		earlier.merge(tiles)
	return result

static func center(tile: Vector2i, width: float) -> Vector2:
	return Vector2((tile.x - tile.y) * width * 0.5, (tile.x + tile.y) * width * 0.25)

static func quad(width: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0.0, -width * 0.25), Vector2(width * 0.5, 0.0),
		Vector2(0.0, width * 0.25), Vector2(-width * 0.5, 0.0)])

static func fragments(group: Dictionary, floor: Dictionary, width: float) -> Dictionary:
	var members: Dictionary = group["tiles"]
	var diamond: PackedVector2Array = quad(width)
	var radius: float = maxf(Style.GLOW_WIDTHS_PX.z, maxf(Style.KEYLINE_WIDTH_PX, Style.INNER_BAND_DEPTH_PX))
	var altitude: float = width / sqrt(5.0)
	var reach: int = ceili(radius / altitude)
	var half_size := Vector2(width * 0.5, width * 0.25)
	var bounds := Rect2(-half_size, half_size * 2.0).grow(radius)
	var by_tile: Dictionary
	for tile: Vector2i in members:
		var alpha_and_edges: Vector2 = members[tile]
		var edges: int = int(alpha_and_edges.y)
		if edges == 0: continue
		for y: int in range(-reach, reach + 1):
			for x: int in range(-reach, reach + 1):
				var target: Vector2i = tile + Vector2i(x, y)
				if not floor.has(target): continue
				var delta: Vector2 = center(tile - target, width)
				var corners := Rect2i(target, Vector2i(2, 2))
				for i: int in 4:
					if not (edges & (1 << i)): continue
					var next: int = (i + 1) % 4
					# With sub-tile bands an edge must touch the destination
					# at a corner or seam to paint it.
					if reach == 1 and not corners.has_point(tile + CORNERS[i]) and not corners.has_point(tile + CORNERS[next]): continue
					var a: Vector2 = delta + diamond[i]
					var b: Vector2 = delta + diamond[next]
					if not bounds.intersects(Rect2(a.min(b), (b - a).abs()), true): continue
					var fragment: Dictionary = by_tile.get_or_add(target, {"edges": PackedVector4Array(), "alpha": 0.0})
					var lines: PackedVector4Array = fragment["edges"]
					lines.append(Vector4(a.x, a.y, b.x, b.y))
					fragment["edges"] = lines
					fragment["alpha"] = maxf(fragment["alpha"], alpha_and_edges.x)
	for tile: Vector2i in members:
		var fragment: Dictionary = by_tile.get_or_add(tile, {"edges": PackedVector4Array()})
		fragment["inside"] = true
		fragment["alpha"] = members[tile].x
	return by_tile

# Keep a guard pixel outside the shader's visible bands for edge AA.
const SPILL_MARGIN_PX := 1.0
const SPILL_MERGE_DISTANCE_PX := 0.01

static func clip_spill(diamond: PackedVector2Array, lines: PackedVector4Array, pixel_scale: float, keyline: bool) -> Dictionary:
	var radius: float = Style.GLOW_WIDTHS_PX.z
	if keyline: radius += Style.KEYLINE_WIDTH_PX
	radius = radius * pixel_scale + SPILL_MARGIN_PX
	var remaining: Array[PackedVector2Array]
	remaining.append(diamond)
	var vertices := PackedVector2Array()
	var faces: Array[PackedInt32Array]
	for line: Vector4 in lines:
		var endpoints := PackedVector2Array([Vector2(line.x, line.y) * pixel_scale, Vector2(line.z, line.w) * pixel_scale])
		var offsets: Array[PackedVector2Array] = Geometry2D.offset_polyline(endpoints, radius, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)
		for offset: PackedVector2Array in offsets:
			var outside: Array[PackedVector2Array]
			for part: PackedVector2Array in remaining:
				# Disjoint parts stay intact. For an intersection, successive
				# half-plane cuts partition the remaining convex floor region.
				if Geometry2D.intersect_polygons(part, offset).is_empty():
					outside.append(part)
					continue
				var clipped: PackedVector2Array = _clean_spill_face(_split_offset(part, offset, outside))
				if clipped.is_empty(): continue
				var indices := PackedInt32Array()
				for point: Vector2 in clipped:
					indices.append(vertices.size())
					vertices.append(point)
				faces.append(indices)
			remaining = outside
		if remaining.is_empty(): break
	return {"vertices": vertices, "faces": faces}

# Close points from coincident cuts can form slivers Polygon2D cannot
# triangulate. Keep exactly the faces its own triangulation accepts.
static func _clean_spill_face(clipped: PackedVector2Array) -> PackedVector2Array:
	var vertices := PackedVector2Array()
	var distance_sq: float = SPILL_MERGE_DISTANCE_PX * SPILL_MERGE_DISTANCE_PX
	for point: Vector2 in clipped:
		var duplicate: bool = false
		for previous: Vector2 in vertices:
			if point.distance_squared_to(previous) < distance_sq:
				duplicate = true
				break
		if not duplicate: vertices.append(point)
	if vertices.size() < 3 or Geometry2D.triangulate_polygon(vertices).is_empty(): return PackedVector2Array()
	return vertices

static func _split_offset(part: PackedVector2Array, offset: PackedVector2Array, outside: Array[PackedVector2Array]) -> PackedVector2Array:
	var sign: float = -1.0 if Geometry2D.is_polygon_clockwise(offset) else 1.0
	for index: int in offset.size():
		var a: Vector2 = offset[index]
		var edge: Vector2 = (offset[(index + 1) % offset.size()] - a) * sign
		var kept := PackedVector2Array()
		var removed := PackedVector2Array()
		var previous: Vector2 = part[-1]
		var previous_distance: float = edge.cross(previous - a)
		for point: Vector2 in part:
			var distance: float = edge.cross(point - a)
			if (previous_distance < 0.0 and distance > 0.0) or (previous_distance > 0.0 and distance < 0.0):
				var cut: Vector2 = previous.lerp(point, previous_distance / (previous_distance - distance))
				kept.append(cut)
				removed.append(cut)
			if distance >= 0.0: kept.append(point)
			if distance <= 0.0: removed.append(point)
			previous = point
			previous_distance = distance
		if removed.size() >= 3: outside.append(removed)
		if kept.size() < 3: return PackedVector2Array()
		part = kept
	return part
