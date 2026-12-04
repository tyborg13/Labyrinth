extends RefCounted
## Subtract a hidden source's projected footprint after widening each pass.
## Work in floor coordinates so each clip is an axis-aligned half plane.

static func outside(polygon: PackedVector2Array, footprint: Rect2, projection: Transform2D, inverse: Transform2D) -> Array[PackedVector2Array]:
	var local: PackedVector2Array = inverse * polygon
	var bounds := Rect2(local[0], Vector2.ZERO)
	for point: Vector2 in local: bounds = bounds.expand(point)
	var pieces: Array[PackedVector2Array]
	if not footprint.intersects(bounds):
		pieces.append(polygon)
		return pieces
	if footprint.encloses(bounds): return pieces

	# Splitting convex triangles avoids concave fragments with bridged holes,
	# including when an expanded head covers the whole footprint.
	var indices: PackedInt32Array = Geometry2D.triangulate_polygon(local)
	var planes: PackedVector3Array = _planes(footprint)
	for i: int in range(0, indices.size(), 3):
		var remaining := PackedVector2Array([local[indices[i]], local[indices[i + 1]], local[indices[i + 2]]])
		for plane: Vector3 in planes:
			var normal := Vector2(plane.x, plane.y)
			var piece: PackedVector2Array = _half_plane(remaining, -normal, -plane.z)
			if piece.size() >= 3: pieces.append(projection * piece)
			remaining = _half_plane(remaining, normal, plane.z)
			if remaining.size() < 3: break
	return pieces

static func _planes(footprint: Rect2) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(-1.0, 0.0, -footprint.position.x), Vector3(1.0, 0.0, footprint.end.x),
		Vector3(0.0, -1.0, -footprint.position.y), Vector3(0.0, 1.0, footprint.end.y)
	])

static func _half_plane(polygon: PackedVector2Array, normal: Vector2, edge: float) -> PackedVector2Array:
	var clipped := PackedVector2Array()
	var previous: Vector2 = polygon[-1]
	var previous_distance: float = normal.dot(previous) - edge
	for point: Vector2 in polygon:
		var distance: float = normal.dot(point) - edge
		if (previous_distance < 0.0 and distance > 0.0) or (previous_distance > 0.0 and distance < 0.0):
			clipped.append(previous.lerp(point, previous_distance / (previous_distance - distance)))
		if distance <= 0.0: clipped.append(point)
		previous = point
		previous_distance = distance
	return clipped
