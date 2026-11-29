extends RefCounted

const Surface = preload("res://scripts/dragon_body_fx/surface.gd")
const Source = preload("res://scripts/dragon_body_fx/source.gd")

class Pool extends RefCounted:
	var surface: Surface
	var cells := PackedInt32Array()

var key: Array[Pool]
var edge: Array[Pool]
var lower_edge: Array[Pool]
var inside: Array[Pool]
var _choices: Array[Dictionary]

func _init(view: Source.View, surfaces: Array[Surface], config: Dictionary) -> void:
	var source: Dictionary = config.get("source", {"inside": 1.0} if config["type"] == "arc" else {})
	var cut: int = floori(lerpf(view.top, view.bottom, float(source.get("upper_edge_cut", 0.0))))
	for surface: Surface in surfaces:
		var part: Source.Part = surface.part
		if source.has("key"): _add(key, surface, part.spawn_keys)
		if source.has("upper_edge"): _add(edge, surface, part.edges, cut)
		if source.has("lower_edge"):
			var band: Array = source["lower_edge_band"]
			_add_lower_edge(view, surface, band)
		if source.has("inside") and part.interior_width >= int(config.get("min_part_interior", 0)):
			_add(inside, surface, part.interior)
	if str(source.get("key")) == "by_count" or str(source.get("upper_edge")) == "by_count":
		key.append_array(edge)
		edge.clear()
		_choices.append({"pools": key, "share": 1.0})
		return
	var by_name: Dictionary = {"upper_edge": edge, "lower_edge": lower_edge, "inside": inside, "key": key}
	for name: String in by_name:
		var share: float = float(source.get(name, 0.0))
		if share > 0.0: _choices.append({"pools": by_name[name], "share": share})

func _add_lower_edge(view: Source.View, surface: Surface, band: Array) -> void:
	var top: float = lerpf(view.top, view.bottom, float(band[0]))
	var bottom: float = lerpf(view.top, view.bottom, float(band[1]))
	var part: Source.Part = surface.part
	var cells := PackedInt32Array()
	for index: int in part.lower_edges:
		var y: int = part.bind_offset.y + part.cell(index).y
		if y >= top and y <= bottom: cells.append(index)
	_add(lower_edge, surface, cells)

func _add(pools: Array[Pool], surface: Surface, indices: PackedInt32Array, below_y: Variant = null) -> void:
	var pool := Pool.new()
	pool.surface = surface
	if below_y == null:
		pool.cells = indices
	else:
		for index: int in indices:
			if surface.part.bind_offset.y + surface.part.cell(index).y < below_y:
				pool.cells.append(index)
	if not pool.cells.is_empty(): pools.append(pool)

func sample(rng: RandomNumberGenerator) -> Array:
	if _choices.is_empty(): return []
	if _choices.size() == 1 and float(_choices[0]["share"]) >= 1.0:
		return _sample(_choices[0]["pools"], rng)
	var roll: float = rng.randf()
	for choice: Dictionary in _choices:
		var share: float = choice["share"]
		if roll < share: return _sample(choice["pools"], rng)
		roll -= share
	return []

static func _sample(pools: Array[Pool], rng: RandomNumberGenerator) -> Array:
	var count: int = size_of(pools, true)
	if count == 0: return []
	var index: int = rng.randi_range(0, count - 1)
	for pool: Pool in pools:
		if not pool.surface.paint.is_visible_in_tree(): continue
		if index < pool.cells.size(): return [pool.surface, pool.cells[index]]
		index -= pool.cells.size()
	return []

static func size_of(pools: Array[Pool], visible_only: bool = false) -> int:
	var count: int = 0
	for pool: Pool in pools:
		if not visible_only or pool.surface.paint.is_visible_in_tree(): count += pool.cells.size()
	return count
