extends RefCounted
## fel-86 historical geometry for check_contours.gd.

static func anchor(tiles: Dictionary, occupied: Dictionary) -> Vector2i:
	var pending: Dictionary = tiles.duplicate()
	var largest: Array[Vector2i]
	var starts: Array = tiles.keys()
	starts.sort()
	for start: Vector2i in starts:
		if not pending.erase(start): continue
		var region: Array[Vector2i]
		region.append(start)
		var index: int = 0
		while index < region.size():
			var tile: Vector2i = region[index]
			for x: int in range(-1, 2):
				for y: int in range(-1, 2):
					var neighbor := tile + Vector2i(x, y)
					if pending.erase(neighbor): region.append(neighbor)
			index += 1
		# Starts are in (x, y) order. Keep the earlier region on a tie.
		if region.size() > largest.size(): largest = region
	var total := Vector2i.ZERO
	for tile: Vector2i in largest: total += tile
	var best := Vector2i(-1, -1)
	var best_distance: int = -1
	for tile: Vector2i in largest:
		if occupied.has(tile): continue
		var delta: Vector2i = tile * largest.size() - total
		# Squared distance between isometric centres, in units of a
		# quarter tile-width. The integer numerator makes ties exact.
		var x: int = 2 * (delta.x - delta.y)
		var y: int = delta.x + delta.y
		var distance: int = x * x + y * y
		if best_distance < 0 or distance < best_distance or (distance == best_distance and tile < best):
			best = tile
			best_distance = distance
	return best
