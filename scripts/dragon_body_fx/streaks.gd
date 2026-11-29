extends RefCounted
## Walk backwards from the leading cell along the bowed path. Corners count
## toward the requested stroke length, before checker dithering the tail.

static func length_at(config: Dictionary, u: float) -> int:
	var length: int = config["length"]
	var grow: float = config["grow_until"]
	var shrink: float = config["shrink_from"]
	if u < grow: return maxi(1, roundi(length * u / grow))
	if u > shrink: return maxi(1, roundi(length * (1.0 - u) / (1.0 - shrink)))
	return length

static func path(origin: Vector2, direction: int, travel: float, bow: float, u: float, length: int) -> Array[Vector2i]:
	var head := Vector2i(Vector2(origin.x + direction * travel * u, origin.y - bow * sin(PI * u)).round())
	var cells: Array[Vector2i] = [head]
	var cursor: Vector2i = head
	var back: int = 0
	while cells.size() < length:
		back += 1
		cursor.x -= direction
		cells.append(cursor)
		var behind: float = u - back / travel
		var y: int = roundi(origin.y - bow * sin(PI * behind))
		while cursor.y != y and cells.size() < length:
			cursor.y += signi(y - cursor.y)
			cells.append(cursor)
	return cells

static func plot(cells: Dictionary, config: Dictionary, colors: Dictionary, particle: Dictionary, origin: Vector2, u: float, tick: int) -> void:
	var stroke: Array[Vector2i] = path(origin, particle["direction"], particle["travel"], config["bow"], u, length_at(config, u))
	var body_cells: int = config["body_cells"]
	cells[stroke[0]] = colors["head"]
	for index: int in range(1, stroke.size()):
		var cell: Vector2i = stroke[index]
		if index <= body_cells:
			cells[cell] = colors["body"]
		elif ((cell.x + cell.y + tick) & 1) == 0:
			cells[cell] = colors["tail"]
