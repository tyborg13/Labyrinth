extends RefCounted
## The walk and erosion are in art texels. Only sampled cells of the skinned
## path are projected to the board grid. A discharge retains its birth pose.
const Surface = preload("res://scripts/dragon_body_fx/surface.gd")
const Source = preload("res://scripts/dragon_body_fx/source.gd")
const WALK_ATTEMPTS: int = 6
const BRANCH_MIN_POINTS: int = 5
const REJITTER_SEED_STEP: int = 7919
const BRANCH_SEED_OFFSET: int = 13

static func cells(particle: Dictionary, config: Dictionary, jit: int) -> Dictionary:
	var surface: Surface = particle["surface"]
	var part: Source.Part = surface.part
	var heading: float = particle["heading"]
	var seed: int = particle["seed"]
	var walk: PackedVector2Array = _walk(part, particle["start_cell"], heading, seed + jit * REJITTER_SEED_STEP, config)
	var traced: Dictionary = _trace(walk, part)
	if particle["branch"] and walk.size() >= BRANCH_MIN_POINTS:
		@warning_ignore("integer_division")
		var middle: Vector2 = walk[walk.size() / 2]
		var branch: PackedVector2Array = _walk(part, middle, heading + float(config["branch_turn"]), seed + BRANCH_SEED_OFFSET + jit, config)
		traced.merge(_trace(branch, part))
	var projected: Dictionary
	var placement: Transform2D = particle["placement"]
	for cell: Vector2i in traced:
		var point: Vector2 = surface.canvas_point(cell, particle["pose"])
		if point.is_finite(): projected[placement * point] = true
	return projected

static func _walk(part: Source.Part, start: Vector2, heading: float, seed: int, config: Dictionary) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var points := PackedVector2Array([start])
	var lengths: Array = config["step_len"]
	var turn: float = config["turn"]
	var limits: Array = config["steps"]
	for step: int in rng.randi_range(int(limits[0]), int(limits[1])):
		var advanced: bool = false
		for attempt: int in WALK_ATTEMPTS:
			var angle: float = heading + rng.randf_range(-turn, turn)
			var next: Vector2 = start + Vector2.from_angle(angle) * float(lengths[rng.randi_range(0, lengths.size() - 1)])
			var samples: PackedVector2Array = _segment(start, next)
			var inside: bool = true
			for point: Vector2 in samples:
				if not part.contains(Vector2i(point), part.inside):
					inside = false
					break
			if not inside: continue
			points.append(next)
			start = next
			heading = angle
			advanced = true
			break
		if not advanced: break
	return points

static func _segment(from: Vector2, to: Vector2) -> PackedVector2Array:
	var span: Vector2 = (to - from).abs()
	var steps: int = int(maxf(span.x, span.y)) + 1
	var points := PackedVector2Array()
	for sample: int in range(steps + 1):
		points.append(from.lerp(to, float(sample) / steps).round())
	return points

static func _trace(path: PackedVector2Array, part: Source.Part) -> Dictionary:
	var cells: Dictionary
	for i: int in range(1, path.size()):
		for point: Vector2 in _segment(path[i - 1], path[i]):
			var cell := Vector2i(point)
			if part.contains(cell, part.inside): cells[cell] = true
	return cells
