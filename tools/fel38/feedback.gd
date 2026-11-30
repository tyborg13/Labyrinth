extends SceneTree

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Outline = preload("res://scripts/board_occlusion_silhouettes.gdshader")
const Board = preload("res://scripts/combat_board_view.gd")
const Gallery = preload("res://tools/fel36/board_case.gd")
const SIZE := Vector2i(9, 9)
const HOLE := Vector2i(3, 4)
const OPACITY := 0.60
const MODE_SETTING := "rendering/driver/threads/thread_model"

class Actor extends Node:
	var viewport: SubViewport
	var rigs: Dictionary
	var facing: String = "front"
	var mirrored: bool = false
	var reduced_motion: bool = false
	var body: Sprite2D
	var rim: Sprite2D

class DeviceMasks extends Sources.HoleMasks:
	func _has_rendering_device() -> bool:
		return true

class ModeMasks extends Sources.HoleMasks:
	var tiny: SubViewport

	func _live_target_size(view: SubViewport) -> Vector2i:
		# Only the dummy backend lacks render-target dimensions.
		return Vector2i(1, 9) if view == tiny else view.size

class RetryMasks extends Sources.HoleMasks:
	func _request_live_draw(_view: SubViewport) -> void:
		pass

class RetryPass extends Alpha.RimHolePass:
	var fails_to_prepare: bool = false
	var prepares: int = 0
	var lookups: int = 0
	var writes: int = 0

	func _prepare() -> bool:
		prepares += 1
		return not fails_to_prepare

	func _source_rd_texture(source: RID) -> RID:
		lookups += 1
		return RID() if lookups == 1 else source

	func _build_from_texture(_job: Dictionary, _input: RID) -> bool:
		writes += 1
		return true

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	RenderingServer.render_loop_enabled = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(1)
		return
	var passed: bool
	match args[0]:
		"thread": passed = await _thread(2)
		"thread-override": passed = await _thread(1)
		"time": passed = _time()
		"stamp": passed = _stamp()
		"compat": passed = _compat()
		"modes": passed = _modes()
		"retry": passed = _retry()
	quit(0 if passed else 1)

static func _report(name: String, details: String, passed: bool) -> bool:
	print("FEL38 %s %s %s" % [name, details, "PASS" if passed else "FAIL"])
	return passed

func _actor(masks: Node) -> Actor:
	var actor := Actor.new()
	root.add_child(actor)
	actor.viewport = _view(actor, SIZE, SubViewport.UPDATE_DISABLED)
	actor.viewport.name = "RingSource"
	actor.viewport.transparent_bg = true
	actor.viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	var rig := Node2D.new()
	actor.viewport.add_child(rig)
	actor.rigs = {"front": rig}
	actor.body = Sprite2D.new()
	actor.body.centered = false
	var ring := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	ring.fill_rect(Rect2i(1, 2, 7, 6), Color.WHITE)
	ring.fill_rect(Rect2i(2, 3, 5, 4), Color.TRANSPARENT)
	ring.set_pixel(2, 2, Color(1.0, 1.0, 1.0, 0.75))
	actor.body.texture = ImageTexture.create_from_image(ring)
	actor.body.texture.set_meta(&"gear_rest_image", ring)
	rig.add_child(actor.body)
	if masks != null:
		actor.rim = Sprite2D.new()
		var ink := ShaderMaterial.new()
		ink.shader = Outline
		ink.set_shader_parameter("rim_color", Color.WHITE)
		actor.rim.material = ink
		actor.add_child(actor.rim)
		masks.bind(actor.rim, {"texture": actor.viewport.get_texture(), "renderer": actor})
	return actor

static func _view(parent: Node, size: Vector2i, mode: SubViewport.UpdateMode) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.disable_3d = true
	view.world_2d = World2D.new()
	parent.add_child(view)
	view.render_target_update_mode = mode
	return view

static func _out(actor: Actor) -> Texture2D:
	return (actor.rim.material as ShaderMaterial).get_shader_parameter("body_holes")

static func _ink(actor: Actor, fragment: String) -> ShaderMaterial:
	var shade := Shader.new()
	shade.code = "shader_type canvas_item;\n" + fragment
	var ink := ShaderMaterial.new()
	ink.shader = shade
	actor.body.material = ink
	return ink

func _thread(model: int) -> bool:
	ProjectSettings.set_setting(MODE_SETTING, model)
	var masks := DeviceMasks.new()
	masks.software_proof = true
	root.add_child(masks)
	var actor: Actor = _actor(masks)
	masks.sample()
	var calls: Array[int]
	calls.append(0)
	var sentinel := Resource.new()
	sentinel.changed.connect(func() -> void: calls[0] += 1)
	RenderingServer.request_frame_drawn_callback(sentinel.emit_changed)
	masks._request_live_draw(actor.viewport)
	masks._draw_live_inputs()
	RenderingServer.force_sync()
	await process_frame
	await process_frame
	var uploads: bool = _out(actor) is ImageTexture
	var allowed: bool = not masks._gpu and uploads and calls[0] == 0
	print("FEL38 THREAD model=separate setting=%d gpu=%s software=%s nested_draw_callbacks=%d %s" %
		[model, masks._gpu, uploads, calls[0], "PASS" if allowed else "FAIL"])
	actor.free()
	masks.free()
	return allowed

func _time() -> bool:
	var masks := Sources.HoleMasks.new()
	masks.software_proof = true
	root.add_child(masks)
	var actor: Actor = _actor(masks)
	_ink(actor, "void fragment() { COLOR.rgb *= sin(TIME); }")
	masks.sample()
	var rgb_kept: bool = _out(actor) is ImageTexture
	var since: int = masks.builds
	var ink: ShaderMaterial = _ink(actor, "void fragment() { COLOR.a *= step(0.5, fract(TIME)); }")
	ink.shader.resource_name = "TimedRingAlpha"
	masks.sample()
	masks.sample()
	var blocked: bool = _out(actor) == null
	var builds: int = masks.builds - since
	var overlay_ok: bool = _time_board(ink)
	masks.free()
	actor.free()
	return _report("TIME", "rgb_kept=%s holes_suppressed=%s builds=%d board_legacy=%s" %
		[rgb_kept, blocked, builds, overlay_ok], rgb_kept and blocked and builds == 0 and overlay_ok)

func _time_board(ink: ShaderMaterial) -> bool:
	root.size = Gallery.SIZE
	root.content_scale_size = Gallery.SIZE
	var board: Control = Board.new()
	root.add_child(board)
	board.size = Gallery.SIZE
	var unit: Dictionary = Gallery.submit(board, "player", "front")
	var renderer: Node = board.unit_cutout_renderer(unit)
	var rig: Node = renderer.rigs[renderer.facing]
	for part: Node in rig.find_children("*", "Sprite2D", true, false):
		if not part.is_visible_in_tree(): continue
		part.material = ink
		break
	var overlay: Node = board.get_node("OcclusionSilhouettes")
	overlay.sync_coverage()
	var suppressed: bool = false
	for source: Dictionary in overlay.current_sources():
		if source.get("key") == unit["key"]:
			suppressed = source.get("time_coverage", false) and not source["eligible"]
	var team: Dictionary = overlay.team.entries.get(unit["key"], {})
	var legacy: bool = suppressed and not team.is_empty() and not overlay.entries.has(unit["key"])
	board.free()
	return legacy

func _stamp() -> bool:
	var actor: Actor = _actor(null)
	var stamp := Sources.RasterInputs.new()
	var cases := [
		["uniform /* precision */ highp float opacity = 1.0; void fragment() { COLOR.a *= opacity; }",
			"opacity", 1.0, OPACITY],
		["uniform vec4 weights; uniform int slot = 1; void fragment() { COLOR.a *= weights[slot]; }",
			"weights", Vector4.ONE, Vector4(1.0, OPACITY, 1.0, 1.0)],
		["uniform mediump vec4[2] weights; uniform int slot = 1; void fragment() { COLOR.a *= weights[slot].y; }",
			"weights", PackedVector4Array([Vector4.ONE, Vector4.ONE]),
			PackedVector4Array([Vector4.ONE, Vector4(1.0, OPACITY, 1.0, 1.0)])],
		["uniform vec4 weights[2]; uniform int slot = 1; void fragment() { COLOR.a *= weights[slot].y; }",
			"weights", PackedVector4Array([Vector4.ONE, Vector4.ONE]),
			PackedVector4Array([Vector4.ONE, Vector4(1.0, OPACITY, 1.0, 1.0)])],
	]
	var revisions := PackedInt32Array()
	for row: Array in cases:
		var ink: ShaderMaterial = _ink(actor, row[0])
		ink.set_shader_parameter(row[1], row[2])
		stamp.refresh(actor.viewport, actor)
		var before: int = stamp.revision
		ink.set_shader_parameter(row[1], row[3])
		stamp.refresh(actor.viewport, actor)
		revisions.append(stamp.revision - before)
	_ink(actor, "global uniform float probe_global; void fragment() { COLOR.a *= probe_global; }")
	stamp.refresh(actor.viewport, actor)
	var before_global: int = stamp.revision
	stamp.refresh(actor.viewport, actor)
	stamp.refresh(actor.viewport, actor)
	var globals: int = stamp.revision - before_global
	actor.free()
	return _report("STAMP_FORMS", "precision=%d indexed=%d prefix_array=%d suffix_array=%d global=%d" %
		[revisions[0], revisions[1], revisions[2], revisions[3], globals], revisions.count(1) == 4 and globals == 2)

func _compat() -> bool:
	var actor: Actor = _actor(null)
	var stamp := Sources.RasterInputs.new()
	var raster := Alpha.ActionRaster.new()
	raster.single_quad = true
	raster.source_pixels = Alpha.cpu_texture_source
	raster.shader_inputs = stamp.shader_inputs
	var openings := PackedInt32Array()
	for shader: String in ["COLOR.a *= opacity;", "COLOR.a = COLOR.a * opacity;", "COLOR.a = opacity * COLOR.a;",
			"float ALPHA = COLOR.a; ALPHA *= opacity; COLOR.a = ALPHA;",
			"float ALPHA = COLOR.a; ALPHA = ALPHA * opacity; COLOR.a = ALPHA;",
			"float ALPHA = COLOR.a; ALPHA = opacity * ALPHA; COLOR.a = ALPHA;"]:
		var ink: ShaderMaterial = _ink(actor, "uniform float opacity = 1.0; void fragment() { %s }" % shader)
		ink.set_shader_parameter("opacity", OPACITY)
		var holes: Image = Alpha.hole_image(raster.capture(actor.viewport, actor.rigs["front"], 1.0), SIZE)
		openings.append(int(holes.get_pixelv(HOLE).r == 0.0))
	var mesh := Polygon2D.new()
	actor.body.hide()
	mesh.texture = actor.body.texture
	mesh.polygon = PackedVector2Array([Vector2.ZERO, Vector2(9, 0), Vector2(9, 9), Vector2(0, 9)])
	mesh.uv = mesh.polygon
	mesh.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mesh.texture_scale = Vector2(2, 1)
	mesh.texture_offset = Vector2(4.5, 0)
	actor.rigs["front"].add_child(mesh)
	var actual: PackedByteArray = raster.capture(actor.viewport, actor.rigs["front"], 1.0)
	# Bake the engine's transform into the authored UVs for an independent sampling pass.
	var transform: Transform2D = Transform2D(mesh.texture_rotation, mesh.texture_offset).scaled(mesh.texture_scale)
	mesh.uv = transform * mesh.uv
	mesh.texture_scale = Vector2.ONE
	mesh.texture_offset = Vector2.ZERO
	var expected: PackedByteArray = raster.capture(actor.viewport, actor.rigs["front"], 1.0)
	var mismatches: int = 0
	for index: int in actual.size(): mismatches += int(actual[index] != expected[index])
	actor.free()
	return _report("COMPAT_FORMS", "open=%s uv_mismatches=%d" % [str(Array(openings)), mismatches],
		openings.count(1) == 6 and mismatches == 0)

func _modes() -> bool:
	var masks := ModeMasks.new()
	root.add_child(masks)
	# Register real engine RIDs even under the dummy renderer.
	masks._track_viewport(root)
	node_added.connect(masks._track_viewport)
	node_removed.connect(masks._untrack_viewport)
	var pending: SubViewport = _view(root, SIZE, SubViewport.UPDATE_ONCE)
	var freed: SubViewport = _view(root, SIZE, SubViewport.UPDATE_WHEN_VISIBLE)
	var freed_rid: RID = freed.get_viewport_rid()
	var tiny: SubViewport = _view(root, Vector2i(1, 9), SubViewport.UPDATE_DISABLED)
	masks.tiny = tiny
	RenderingServer.viewport_set_size(tiny.get_viewport_rid(), 1, 9)
	var live: SubViewport = _view(root, SIZE, SubViewport.UPDATE_DISABLED)
	var inside: Array[Array]
	RenderingServer.request_frame_drawn_callback(func() -> void:
		inside.append([_mode(tiny), _mode(live), _mode(pending)])
		freed.free()
	)
	masks._request_live_draw(tiny)
	masks._request_live_draw(live)
	masks._draw_live_inputs()
	var restored: Array[int]
	restored.assign([_mode(tiny), _mode(live), _mode(pending)])
	var removed: bool = not masks._viewports.has(freed_rid)
	node_added.disconnect(masks._track_viewport)
	node_removed.disconnect(masks._untrack_viewport)
	masks.free()
	var passed: bool = inside == [[0, 1, 0]] and restored == [0, 0, 1] and removed
	return _report("MODES", "during=%s restored=%s freed_removed=%s" % [inside, restored, removed], passed)

static func _mode(view: SubViewport) -> int:
	return RenderingServer.viewport_get_update_mode(view.get_viewport_rid())

func _retry() -> bool:
	var outcome: Array[String]
	var result: bool = true
	for pipeline_fails: bool in [false, true]:
		var masks := RetryMasks.new()
		root.add_child(masks)
		# The dummy backend cannot advertise RD. Exercise the actual queue
		# with the simulated pass on both the reference and the candidate.
		masks._gpu = true
		masks.software_proof = true
		var pass_model := RetryPass.new()
		pass_model.fails_to_prepare = pipeline_fails
		pass_model._scratch_texels = SIZE.x * SIZE.y
		masks._pass = pass_model
		var actor: Actor = _actor(masks)
		masks.sample()
		masks.sample()
		masks.sample()
		var software: bool = _out(actor) is ImageTexture
		if pipeline_fails: result = result and software and masks.builds == 1 and pass_model.prepares == 1
		else: result = result and masks.builds == 2 and pass_model.lookups == 2 and pass_model.writes == 1
		outcome.append("attempts=%d lookup=%d writes=%d prepares=%d software=%s" %
			[masks.builds, pass_model.lookups, pass_model.writes, pass_model.prepares, software])
		actor.free()
		masks._gpu = false
		masks.free()
	return _report("COMPUTE_RETRY", "transient=[%s] pipeline=[%s]" % outcome, result)
