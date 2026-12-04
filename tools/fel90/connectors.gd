extends RefCounted
## Derive centerlines from the board's baked core geometry, with the board's
## own clipping and canvas placements determining which portions can draw.

const Geometry = preload("res://tools/fel90/geometry.gd")
const Batch = preload("res://scripts/board_threat_connectors.gd")
const CORE := Batch.CORE

static func measure(board: Control, key: String, footprint: Rect2, hidden: bool,
		other_tiles: Dictionary, occluders: RefCounted) -> Dictionary:
	var links: RefCounted = board._threat_connectors
	var zero: Vector2 = board._tile_center(Vector2i.ZERO)
	var project := Transform2D(board._tile_center(Vector2i.RIGHT) - zero,
		board._tile_center(Vector2i.DOWN) - zero, links.air.position)
	var canvas: Transform2D = board.get_global_transform_with_canvas()
	var to_screen: Transform2D = canvas * project
	var inverse: Transform2D = to_screen.affine_inverse()
	var to_canvas: Transform2D = canvas * Transform2D(0.0, links.air.position)
	var air_drawn: bool = _has_core(links.air, key)
	var result := {"parts": [], "length_px": 0.0, "buried_px": 0.0, "crossed_tiles": {}, "drawn": air_drawn}
	if not air_drawn: return result
	var air_blockers: Array[Rect2] = occluders.in_front_of_layer(links.air.get_index(), false)
	for part: Dictionary in links.parts_by_key.get(key, []):
		var kind: String = part["kind"]
		var record := {"kind": kind, "landing_tiles": part["tiles"], "segments": [],
			"crossed_tiles": {}, "length_px": 0.0, "buried_px": 0.0}
		var previous := Vector2.INF
		for shape: Dictionary in part["shapes"]:
			var polygon: PackedVector2Array = shape["polygon"]
			if Geometry2D.triangulate_polygon(polygon).is_empty(): continue
			var line: PackedVector2Array = to_canvas * _centerline(polygon, shape.has("arc_to"))
			if previous.is_finite():
				_cross(previous, line[0], inverse, other_tiles, record["crossed_tiles"])
			for i: int in range(1, line.size()):
				var a: Vector2 = line[i - 1]
				var b: Vector2 = line[i]
				var cut: Vector2 = Geometry.interval(inverse * a, inverse * b, footprint) if hidden else Vector2.ZERO
				if cut == Vector2.ZERO:
					_add_segment(a, b, air_blockers, record)
					_cross(a, b, inverse, other_tiles, record["crossed_tiles"])
				else:
					if cut.x > 0.0:
						var end: Vector2 = a.lerp(b, cut.x)
						_add_segment(a, end, air_blockers, record)
						_cross(a, end, inverse, other_tiles, record["crossed_tiles"])
					if cut.y < 1.0:
						var begin: Vector2 = a.lerp(b, cut.y)
						_add_segment(begin, b, air_blockers, record)
						_cross(begin, b, inverse, other_tiles, record["crossed_tiles"])
			previous = line[-1]
		if record["segments"].is_empty(): continue
		var counts: Dictionary
		var crossed: Dictionary
		for tile: Vector2i in record["crossed_tiles"]:
			var owners: Array = record["crossed_tiles"][tile]
			for owner: String in owners: counts[owner] = int(counts.get(owner, 0)) + 1
			crossed["%d,%d" % [tile.x, tile.y]] = owners
		record["crossed_tiles"] = crossed
		record["crossed_tiles_by_owner"] = counts
		record["buried_fraction"] = float(record["buried_px"]) / float(record["length_px"])
		result["parts"].append(record)
		result["length_px"] += record["length_px"]
		result["buried_px"] += record["buried_px"]
		result["crossed_tiles"].merge(crossed)
	return result

static func _has_core(slot: Node2D, key: String) -> bool:
	return is_instance_valid(slot) and slot._sources[CORE].has(key)

static func _centerline(polygon: PackedVector2Array, dash: bool) -> PackedVector2Array:
	var result := PackedVector2Array()
	if dash:
		for i: int in polygon.size() / 2:
			result.append((polygon[i] + polygon[polygon.size() - 1 - i]) * 0.5)
	else:
		result.append((polygon[1] + polygon[3]) * 0.5)
		result.append(polygon[0])
	return result

static func _add_segment(a: Vector2, b: Vector2, blockers: Array[Rect2], part: Dictionary) -> void:
	var length: float = a.distance_to(b)
	if length < Geometry.EPSILON: return
	part["length_px"] += length
	part["buried_px"] += Geometry.covered_length(a, b, blockers)
	(part["segments"] as Array).append([[a.x, a.y], [b.x, b.y]])

static func _cross(a: Vector2, b: Vector2, inverse: Transform2D, tiles: Dictionary, crossed: Dictionary) -> void:
	var start: Vector2 = inverse * a
	var end: Vector2 = inverse * b
	for tile: Vector2i in tiles:
		if crossed.has(tile): continue
		if Geometry.interval(start, end, Rect2(Vector2(tile), Vector2.ONE)) != Vector2.ZERO:
			crossed[tile] = tiles[tile]
