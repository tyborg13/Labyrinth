extends Node2D
## One retained triangle array per source and blend pass. CanvasItem modulate
## changes hover and transit opacity without re-submitting any draw commands.

const GLOW := 1
const PASS_COUNT := 3

class Batch extends Node2D:
	var polygons: Array
	var points: PackedVector2Array
	var colors: PackedColorArray
	var triangles: PackedInt32Array
	var submissions: Dictionary
	var layer: Variant

	func set_polygons(next: Array) -> void:
		if polygons == next: return
		polygons = next
		points.clear()
		colors.clear()
		triangles.clear()
		for polygon: Array in polygons:
			var vertices: PackedVector2Array = polygon[1]
			var indices: PackedInt32Array = Geometry2D.triangulate_polygon(vertices)
			if indices.is_empty(): continue
			var offset: int = points.size()
			points.append_array(vertices)
			for vertex: Vector2 in vertices: colors.append(polygon[2])
			for index: int in indices: triangles.append(offset + index)
		queue_redraw()

	func _draw() -> void:
		if triangles.is_empty(): return
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), triangles, points, colors)
		submissions[layer] = int(submissions.get(layer, 0)) + 1

var _passes: Array[Node2D]
var _sources: Array[Dictionary]
var _isolation: Dictionary
var _additive: CanvasItemMaterial
var _submissions: Dictionary
var _layer: Variant

func configure(layer: Variant, isolation: Dictionary, additive: CanvasItemMaterial, submissions: Dictionary) -> void:
	_layer = layer
	_isolation = isolation
	_additive = additive
	_submissions = submissions
	for index: int in PASS_COUNT:
		var pass_root := Node2D.new()
		add_child(pass_root)
		_passes.append(pass_root)
		_sources.append({})

func submit(commands: Array) -> void:
	for index: int in PASS_COUNT:
		var grouped: Dictionary = {}
		for command: Array in commands[index]:
			(grouped.get_or_add(command[0], []) as Array).append(command)
		var batches: Dictionary = _sources[index]
		var root: Node2D = _passes[index]
		for key: String in batches.keys():
			if grouped.has(key): continue
			var stale: Batch = batches[key]
			root.remove_child(stale)
			stale.queue_free()
			batches.erase(key)
		var order: int = 0
		for key: String in grouped:
			var batch: Batch = batches.get(key)
			if batch == null:
				batch = Batch.new()
				batch.submissions = _submissions
				batch.layer = _layer
				if index == GLOW: batch.material = _additive
				root.add_child(batch)
				batches[key] = batch
			if batch.get_index() != order: root.move_child(batch, order)
			batch.set_polygons(grouped[key])
			batch.modulate.a = float(_isolation.get(key, 1.0))
			order += 1

func set_alpha(key: String, alpha: float) -> void:
	for batches: Dictionary in _sources:
		var batch: Batch = batches.get(key)
		if batch != null: batch.modulate.a = alpha

func submitted_geometry() -> Array[Vector3i]:
	# Each result is [commands, vertices, triangles] for a rendered frame.
	var result: Array[Vector3i]
	for batches: Dictionary in _sources:
		var counts := Vector3i.ZERO
		for batch: Batch in batches.values():
			if is_zero_approx(batch.modulate.a) or batch.triangles.is_empty(): continue
			counts += Vector3i(1, batch.points.size(), batch.triangles.size() / 3)
		result.append(counts)
	return result
