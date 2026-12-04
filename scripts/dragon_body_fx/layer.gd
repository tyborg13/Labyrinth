extends Node2D
## Plot in rig viewport coordinates and submit to the display-only composite.
const Data = preload("res://data/dragon_body_fx.json")
const Source = preload("res://scripts/dragon_body_fx/source.gd")
const BakeInputs = preload("res://scripts/dragon_body_fx/bake_inputs.gd")
const Surface = preload("res://scripts/dragon_body_fx/surface.gd")
const Pools = preload("res://scripts/dragon_body_fx/pools.gd")
const ParticleSystem = preload("res://scripts/dragon_body_fx/system.gd")
const Display = preload("res://scripts/dragon_body_fx/display.gd")
const GlowShader = preload("res://shaders/dragon_body_glow.gdshader")
const ART_PIXEL_AT_1080: float = 2.0
const REFERENCE_HEIGHT: float = 1080.0
const MAX_LIVE: int = 30
const REDUCED_LEVELS: Dictionary = {"mid": 0.5}

class CacheEntry extends RefCounted:
	var source: Source
	var inputs: BakeInputs
	var glow: Dictionary
	var needs_interior: bool
	var needs_lower_edge: bool
	var task: int = -1
	var textures: Dictionary
	var users: int

static var _cache: Dictionary

var renderer: Node
var definition_data: Dictionary
var frames: Dictionary
var systems: Array[ParticleSystem]
var rng := RandomNumberGenerator.new()
var time: float
var level: float = -1.0
var _cache_key: String
var _cache_entry: CacheEntry
var _needs_interior: bool
var _needs_lower_edge: bool
var _descriptions: Dictionary
var _viewport: SubViewport
var _display: Display
var _reduced: bool
var _enabled: bool
var _shows_glow: bool
var _board_cell := Vector2.ONE
var _canvas_from_world := Transform2D.IDENTITY
var _cells: Dictionary
var _submitted_cells: Dictionary
var _submitted_board_cell: Vector2
var _submitted_canvas_from_world: Transform2D
var _had_cells: bool
var _materials: Array[ShaderMaterial]

static func definition(dragon: String) -> Dictionary:
	return Data.data["dragons"].get(dragon, {})

func setup(owner_renderer: Node, dragon: String, entry: Dictionary) -> void:
	renderer = owner_renderer
	_viewport = get_parent()
	definition_data = entry
	var glow: Dictionary = entry.get("glow", {})
	_shows_glow = Source.shows_glow(glow)
	if not _shows_glow: level = 0.0
	_display = Display.new()
	_display.name = "DragonBodyFxDisplay"
	_display.world_2d = World2D.new()
	_display.rendering_attached.connect(_request_draw)
	renderer.add_child(_display)
	_display.setup(_viewport)
	rng.randomize()
	for config: Dictionary in entry["systems"]:
		systems.append(ParticleSystem.new(config))
		var source: Dictionary = config.get("source", {})
		_needs_interior = _needs_interior or config["type"] == "arc" or source.has("inside")
		_needs_lower_edge = _needs_lower_edge or source.has("lower_edge")
	_describe_parts()
	_cache_key = dragon
	_acquire_cache()

func _enter_tree() -> void:
	# On the initial mount setup() supplies the renderer after add_child().
	if renderer == null: return
	_acquire_cache()
	_display.attach_rendering()

func _acquire_cache() -> void:
	_cache_entry = _cache.get(_cache_key)
	if _cache_entry == null:
		_cache_entry = CacheEntry.new()
		_cache_entry.source = Source.new()
		_cache_entry.inputs = BakeInputs.new(_descriptions)
		_cache_entry.glow = definition_data.get("glow", {})
		_cache_entry.needs_interior = _needs_interior
		_cache_entry.needs_lower_edge = _needs_lower_edge
		_cache[_cache_key] = _cache_entry
	_cache_entry.users += 1

func _exit_tree() -> void:
	var entry: CacheEntry = _cache_entry
	_cache_entry = null
	if entry == null: return
	_display.detach_rendering()
	_had_cells = false
	_submitted_cells.clear()
	entry.users -= 1
	if entry.users != 0: return
	if entry.inputs != null:
		_cache.erase(_cache_key)
		entry.inputs = null
	elif entry.task >= 0:
		# Once dispatched, the worker needs only CPU data and can be reaped.
		WorkerThreadPool.wait_for_task_completion(entry.task)
		entry.task = -1

func _prepare_bake() -> void:
	var inputs: BakeInputs = _cache_entry.inputs
	if not inputs.acquire(): return
	_cache_entry.task = WorkerThreadPool.add_task(
		_cache_entry.source.bake.bind(inputs.parts_by_view, inputs.images, _cache_entry.glow,
			_cache_entry.needs_interior, _cache_entry.needs_lower_edge), false, "Dragon body FX source")
	_cache_entry.inputs = null

func _describe_parts() -> void:
	var rigs: Dictionary = renderer.get("rigs")
	for facing: String in rigs:
		var rig: Node2D = rigs[facing]
		var layout: Dictionary = rig.get("layout")
		var source_data: RefCounted = rig.get("_source_data")
		var meshes: Array = layout.get("joint_meshes", [])
		var mesh_names: Dictionary
		var entries: Array[Dictionary]
		for index: int in meshes.size():
			var mesh: Dictionary = meshes[index]
			mesh_names[str(mesh.get("replaces_part", ""))] = true
			var node := rig.get_node_or_null(NodePath(mesh["name"])) as Polygon2D
			if node != null and node.texture != null:
				entries.append(_describe(node, mesh, str(mesh.get("replaces_part", mesh["name"])), source_data.meshes["joint:%d" % index]))
		for part: Dictionary in layout.get("parts", []):
			if mesh_names.has(part["name"]): continue
			var bone: Node2D = rig.get("bones").get(part["bone"])
			if bone == null: continue
			var sprite := bone.get_node_or_null(NodePath(part["name"])) as Sprite2D
			if sprite != null and sprite.texture != null:
				entries.append(_describe(sprite, part, part["name"], {}))
		entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a["node"].z_index) < int(b["node"].z_index) or (
				a["node"].z_index == b["node"].z_index and b["node"].is_greater_than(a["node"])))
		_descriptions[facing] = entries

static func _describe(node: Node2D, data: Dictionary, part_name: String, mesh: Dictionary) -> Dictionary:
	var offset: Array = data["offset"]
	return {"node": node, "name": part_name, "offset": Vector2i(offset[0], offset[1]),
		"path": node.texture.get_meta("asset_source_path"), "mesh": mesh}

func bind_when_ready() -> bool:
	if _cache_entry == null: return false
	if not frames.is_empty(): return true
	if _cache_entry.inputs != null: return false
	if _cache_entry.task >= 0:
		if not WorkerThreadPool.is_task_completed(_cache_entry.task): return false
		WorkerThreadPool.wait_for_task_completion(_cache_entry.task)
		_cache_entry.task = -1
	if _descriptions.is_empty(): return false
	for facing: String in _descriptions:
		var view: Source.View = _cache_entry.source.views.get(facing)
		if view == null or view.parts.size() != _descriptions[facing].size(): return false
	var glow: Dictionary = definition_data.get("glow", {})
	for facing: String in _descriptions:
		var view: Source.View = _cache_entry.source.views[facing]
		var rig: Node2D = renderer.get("rigs")[facing]
		var surfaces: Array[Surface]
		var entries: Array[Dictionary]
		entries.assign(_descriptions[facing])
		for index: int in view.parts.size():
			var surface := Surface.new()
			surface.paint = entries[index]["node"]
			surface.part = view.parts[index]
			for name: String in surface.part.mesh.get("weights", {}):
				var bind: Array = rig.get("layout")["joints"][name]["position"]
				surface.mesh_bones[name] = {"bone": rig.get("bones")[name], "bind": Vector2(bind[0], bind[1])}
			if surface.part.mask != null:
				surface.material = _make_material(surface.part, glow)
				surface.paint.material = surface.material
				_materials.append(surface.material)
			surfaces.append(surface)
		var pools: Array[Pools]
		for system: ParticleSystem in systems:
			pools.append(Pools.new(view, surfaces, system.config))
		frames[facing] = {"surfaces": surfaces, "pools": pools}
	_descriptions.clear()
	if not _materials.is_empty():
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	return true

func _make_material(part: Source.Part, glow: Dictionary) -> ShaderMaterial:
	if not _cache_entry.textures.has(part.path):
		_cache_entry.textures[part.path] = ImageTexture.create_from_image(part.mask)
	var material := ShaderMaterial.new()
	material.shader = GlowShader
	material.set_shader_parameter("glow_mask", _cache_entry.textures[part.path])
	material.set_shader_parameter("key_color", Color(glow["color"]))
	material.set_shader_parameter("halo_color", Color(glow["halo_color"]))
	material.set_shader_parameter("halo_strength", float(glow["halo"]))
	material.set_shader_parameter("level", maxf(level, 0.0))
	return material

func set_state(reduced: bool, enabled: bool) -> void:
	if reduced == _reduced and enabled == _enabled: return
	_reduced = reduced
	_enabled = enabled
	reset_particles()
	_update_glow(0.0 if not enabled else _glow_level(0.0))
	_request_draw()

func reset_particles() -> void:
	time = 0.0
	for system: ParticleSystem in systems: system.reset()
	_cells.clear()

func _process(delta: float) -> void:
	if renderer == null or is_queued_for_deletion() or renderer.is_queued_for_deletion(): return
	if _cache_entry != null and _cache_entry.inputs != null:
		_prepare_bake()
	# Tree order runs this after the renderer has advanced the pose.
	if renderer.is_processing() and renderer.get("active"):
		on_board_frame(delta)

func on_board_frame(delta: float) -> void:
	if not _enabled: return
	if _reduced and not _shows_glow and not Data.data["reduced_motion"]["particles"]: return
	var board: Variant = renderer.get_parent()
	if not board.has_method("_unit_texture_draw_rect") or not board.is_visible_in_tree(): return
	var id: int = str(renderer.name).get_slice("_", 1).to_int()
	var actor_key: String = "enemy_%d" % id
	var unit: Dictionary
	for actor: Dictionary in board._visible_units():
		if actor.get("key") == actor_key:
			unit = actor
			break
	if unit.is_empty() or unit.get("burrowed", false) or unit.get("death_animation", false) or not bind_when_ready():
		if level > 0.0 or time > 0.0 or not _cells.is_empty():
			reset_particles()
			_update_glow(0.0)
			_request_draw()
		return
	var body: Rect2 = board._unit_texture_draw_rect(unit, board._unit_center(unit))
	if not body.has_area(): return
	var tile_width: float = board._tile_width()
	if tile_width <= 0.0: return
	# Navigation translates and scales the board layout itself. Keep births
	# relative to the tile grid so panning does not strand them in screen space.
	var origin: Vector2 = board.world_position_for_tile(Vector2i.ZERO)
	var placement := Transform2D(0, body.size / Vector2(_viewport.size) / tile_width, 0, (body.position - origin) / tile_width)
	var board_scale: Vector2 = board.get_global_transform_with_canvas().get_scale().abs()
	var height: float = board.get_viewport_rect().size.y
	var step: Vector2 = Vector2.ONE * (ART_PIXEL_AT_1080 * height / REFERENCE_HEIGHT) / (board_scale * tile_width)
	advance(delta, renderer.get("facing"), placement, step)

func advance(delta: float, facing: String, placement: Transform2D, step: Vector2) -> void:
	if _reduced and not bool(Data.data["reduced_motion"]["particles"]):
		_update_glow(_glow_level(0.0))
		return
	time += delta
	var live: int = 0
	for system: ParticleSystem in systems: live += system.expire(time)
	var pools: Array[Pools] = frames[facing]["pools"]
	for i: int in systems.size():
		var direction: float = 0.0
		if systems[i].kind == "streak":
			direction = _streak_direction(renderer.get("rigs")[facing], placement)
		live += systems[i].schedule(time, pools[i], placement, rng, MAX_LIVE - live, direction)
	var flash: float = 0.0
	_cells.clear()
	_board_cell = step
	_canvas_from_world = placement.affine_inverse()
	var tick: int = floori(time * float(Data.data["dither_clock_hz"]))
	for system: ParticleSystem in systems:
		system.plot(_cells, time, tick, step)
		flash = maxf(flash, system.flash(time))
	_update_glow(_glow_level(flash))
	if not _cells.is_empty() or _had_cells: _request_draw()

static func _streak_direction(rig: Node2D, placement: Transform2D) -> float:
	var bones: Dictionary = rig.get("bones")
	var head: Bone2D = bones["head"]
	var root_bone: Bone2D = bones["root"]
	var offset: Vector2 = head.global_position - root_bone.global_position
	var side: float = placement.basis_xform(offset).x
	if is_zero_approx(side):
		# When the pose lines up the pivots, use the same facing's rest offset.
		var joints: Dictionary = rig.get("layout")["joints"]
		var rest_x: float = float(joints["head"]["position"][0]) - float(joints["root"]["position"][0])
		side = placement.basis_xform(rig.global_transform.x * rest_x).x
	return -signf(side)

func _glow_level(flash: float) -> float:
	if not _shows_glow: return 0.0
	var glow: Dictionary = definition_data["glow"]
	var floor_level: float = glow["floor"]
	var phase: float = REDUCED_LEVELS[Data.data["reduced_motion"]["glow_level"]] if _reduced else flash
	if not _reduced and glow["mode"] == "sine":
		phase = 0.5 + 0.5 * sin(TAU * time / float(glow["period"]))
	return float(glow["amp"]) * lerpf(floor_level, 1.0, phase)

func _update_glow(value: float) -> void:
	if not _shows_glow or level == value: return
	level = value
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter("level", level)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _request_draw() -> void:
	if not _display.particles.is_valid(): return
	if _cells.is_empty():
		if not _had_cells: return
	elif _board_cell == _submitted_board_cell and _canvas_from_world == _submitted_canvas_from_world and _cells == _submitted_cells:
		return
	RenderingServer.canvas_item_clear(_display.particles)
	var size: Vector2 = _canvas_from_world.basis_xform(_board_cell)
	for cell: Vector2i in _cells:
		var point: Vector2 = _canvas_from_world * (Vector2(cell) * _board_cell)
		RenderingServer.canvas_item_add_rect(_display.particles, Rect2(point, size), _cells[cell])
	_display.render_target_update_mode = SubViewport.UPDATE_ONCE
	_had_cells = not _cells.is_empty()
	_submitted_cells.assign(_cells)
	_submitted_board_cell = _board_cell
	_submitted_canvas_from_world = _canvas_from_world
