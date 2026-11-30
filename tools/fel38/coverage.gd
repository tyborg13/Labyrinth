extends SceneTree

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Gallery = preload("res://tools/fel36/board_case.gd")
const Outline = preload("res://scripts/board_occlusion_silhouettes.gdshader")
const Sources = preload("res://scripts/board_occlusion_sources.gd")

const RING_SIZE := Vector2i(9, 9)
const HOLE := Vector2i(3, 4)
const OPACITY := 0.60
const POSE_SAMPLES := 3000
const GLOW_SAMPLES := 60
const GLOW_PREP_FRAMES := 300
const GLOW_WORKER_POLL_MSEC := 10
const OCCLUSION_SCRIPTS := ["alpha", "sources", "silhouettes"]
const FORBIDDEN_TYPES := ["Camera3D", "Compositor", "CompositorEffect", "own_world_3d"]

class RigOwner extends Node:
	var viewport: SubViewport
	var rigs: Dictionary
	var facing: String = "front"
	var mirrored: bool = false
	var reduced_motion: bool = false

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	root.size = Gallery.SIZE
	root.content_scale_size = Gallery.SIZE
	root.content_scale_factor = 1.0
	var coverage: bool = _compatibility()
	var board: bool = await _fight()
	quit(0 if coverage and board else 1)

static func _report(witness: String, details: String, passed: bool) -> bool:
	print("FEL38 %s %s %s" % [witness, details, "PASS" if passed else "FAIL"])
	return passed

static func _ring() -> Image:
	var image := Image.create_empty(RING_SIZE.x, RING_SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(1, 2, 7, 6), Color.WHITE)
	image.fill_rect(Rect2i(2, 3, 5, 4), Color.TRANSPARENT)
	image.set_pixel(2, 2, Color(1.0, 1.0, 1.0, 0.75))
	return image

static func _texture(image: Image) -> ImageTexture:
	var texture := ImageTexture.create_from_image(image)
	texture.set_meta("gear_rest_image", image)
	return texture

static func _oracle(image: Image, opacity: float) -> float:
	var pixels := image.duplicate() as Image
	for y: int in pixels.get_height():
		for x: int in pixels.get_width():
			var color: Color = pixels.get_pixel(x, y)
			color.a *= opacity
			pixels.set_pixel(x, y, color)
	var bits: PackedByteArray = Alpha.solid_pixels(pixels, Rect2i(Vector2i.ZERO, RING_SIZE))
	return Alpha.hole_image(bits, RING_SIZE).get_pixelv(HOLE).r

func _compatibility() -> bool:
	var actor := RigOwner.new()
	root.add_child(actor)
	var view := SubViewport.new()
	view.size = RING_SIZE
	view.transparent_bg = true
	view.disable_3d = true
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	actor.add_child(view)
	actor.viewport = view
	var rig := Node2D.new()
	view.add_child(rig)
	actor.rigs = {"front": rig}
	var body := Sprite2D.new()
	body.centered = false
	var ring: Image = _ring()
	body.texture = _texture(ring)
	rig.add_child(body)
	var part_ink := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform float opacity = 1.0;
instance uniform float part_opacity = 1.0;
void fragment() { COLOR.a *= opacity * part_opacity; }
"""
	part_ink.shader = shader
	body.material = part_ink
	var masks := Sources.HoleMasks.new()
	root.add_child(masks)
	masks.software_proof = true
	var rim := Sprite2D.new()
	var ink := ShaderMaterial.new()
	ink.shader = Outline
	ink.set_shader_parameter("rim_color", Color.WHITE)
	rim.material = ink
	root.add_child(rim)
	masks.bind(rim, {"texture": view.get_texture(), "renderer": actor})

	masks.sample()
	var before: float = _mask(ink).get_image().get_pixelv(HOLE).r
	part_ink.set_shader_parameter("opacity", OPACITY)
	masks.sample()
	var after: float = _mask(ink).get_image().get_pixelv(HOLE).r
	var expected: float = _oracle(ring, OPACITY)
	var opacity: bool = _report("COMPAT_OPACITY", "before=%s opening=%s oracle=%s" % [before, after, expected],
		before == 1.0 and after == expected and expected == 0.0)
	part_ink.set_shader_parameter("opacity", 1.0)
	masks.sample()
	var builds: int = masks.builds
	body.set_instance_shader_parameter("part_opacity", OPACITY)
	masks.sample()
	var changed: int = masks.builds - builds
	var instance: bool = _report("STAMP_INSTANCE", "rebuilds=%d" % changed, changed == 1)

	shader.code = """shader_type canvas_item;
uniform sampler2D coverage;
void fragment() { COLOR.a *= texture(coverage, UV).r; }
"""
	var clear := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	shader.set_default_texture_parameter("coverage", _texture(clear))
	masks.sample()
	builds = masks.builds
	var solid: Image = clear.duplicate()
	solid.fill(Color.WHITE)
	part_ink.set_shader_parameter("coverage", _texture(solid))
	masks.sample()
	changed = masks.builds - builds
	var default_texture: bool = _report("STAMP_DEFAULT_TEXTURE", "rebuilds=%d" % changed, changed == 1)

	body.material = null
	masks.sample()
	builds = masks.builds
	var ids: Dictionary = {}
	for sample: int in POSE_SAMPLES:
		body.position.x = float(sample % 2)
		masks.sample()
		ids[_mask(ink).get_instance_id()] = true
	changed = masks.builds - builds
	var reuse: bool = _report("COMPAT_TEXTURES", "distinct=%d frames=%d rebuilds=%d" % [ids.size(), POSE_SAMPLES, changed],
		ids.size() == 1 and changed == POSE_SAMPLES - 1)

	body.hide()
	var mesh := Polygon2D.new()
	mesh.texture = body.texture
	mesh.polygon = PackedVector2Array([Vector2.ZERO, Vector2(9, 0), Vector2(9, 9), Vector2(0, 9)])
	mesh.uv = mesh.polygon
	mesh.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	rig.add_child(mesh)
	masks.sample()
	var unshifted: PackedByteArray = _mask(ink).get_image().get_data()
	mesh.texture_offset.x = float(RING_SIZE.x)
	masks.sample()
	var wrapped: Image = _mask(ink).get_image()
	var wrap: bool = _report("COMPAT_WRAP", "wrapped_hole=%s expected=1" % wrapped.get_pixelv(HOLE).r,
		wrapped.get_pixelv(HOLE).r == 1.0 and wrapped.get_data() == unshifted)
	masks.free()
	rim.free()
	actor.free()
	return opacity and instance and default_texture and reuse and wrap

static func _mask(ink: ShaderMaterial) -> Texture2D:
	return ink.get_shader_parameter("body_holes")

func _fight() -> bool:
	var board: Control = Board.new()
	root.add_child(board)
	board.size = Gallery.SIZE
	var actor: Dictionary = Gallery.submit(board, "iskaldra", "front")
	var renderer: Node = board.unit_cutout_renderer(actor)
	renderer.set_process(false)
	var layer: Node = renderer.body_fx
	var overlay: Node = board.get_node("OcclusionSilhouettes")
	for frame: int in GLOW_PREP_FRAMES:
		await process_frame
		await _after_process()
		var entry: RefCounted = layer._cache_entry
		if entry == null: break
		if entry.inputs != null: layer._prepare_bake()
		if entry.task >= 0 and not WorkerThreadPool.is_task_completed(entry.task):
			OS.delay_msec(GLOW_WORKER_POLL_MSEC)
		if layer.bind_when_ready(): break
	if layer._materials.is_empty():
		var entry: RefCounted = layer._cache_entry
		_report("GLOW_RGB", "production_materials=0 rig_parts=%d pending_inputs=%s worker=%d" %
			[layer._descriptions.size(), entry != null and entry.inputs != null, entry.task if entry != null else -1], false)
		board.free()
		return false
	layer.set_process(false)
	layer.set_state(false, true)
	var masks: Node = overlay.hole_masks
	var rim: Sprite2D = overlay.team.entries[actor["key"]]["sprite"]
	masks.sample()
	var source: RefCounted = masks._rims[rim.get_instance_id()]["source"]
	var revision: int = source.inputs.revision
	var builds: int = masks.builds
	for frame: int in GLOW_SAMPLES:
		layer.time = float(frame + 1) / GLOW_SAMPLES
		layer._update_glow(layer._glow_level(0.0))
		masks.sample()
	var changed: int = masks.builds - builds
	var glow: bool = _report("GLOW_RGB", "builds=%d samples=%d materials=%d stamp_revisions=%d" %
		[changed, GLOW_SAMPLES, layer._materials.size(), source.inputs.revision - revision], changed == 0 and source.inputs.revision == revision)

	var tree_hits: int = _hidden_3d(masks)
	var source_hits: int = 0
	for name: String in OCCLUSION_SCRIPTS:
		var code: String = FileAccess.get_file_as_string("res://scripts/board_occlusion_%s.gd" % name)
		for forbidden: String in FORBIDDEN_TYPES:
			source_hits += code.count(forbidden)
	var no_3d: bool = _report("NO_3D", "tree_hits=%d source_hits=%d" % [tree_hits, source_hits],
		tree_hits == 0 and source_hits == 0)
	board.free()
	return glow and no_3d

signal process_settled

func _after_process() -> void:
	process_settled.emit.call_deferred()
	await process_settled

static func _hidden_3d(node: Node) -> int:
	var hits: int = int(node is Camera3D)
	for child: Node in node.get_children(): hits += _hidden_3d(child)
	return hits
