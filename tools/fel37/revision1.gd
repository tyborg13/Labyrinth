extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Gallery = preload("res://tools/fel36/board_case.gd")
const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Undo = preload("res://scripts/movement_undo_button.gd")
const Outline = preload("res://scripts/board_occlusion_silhouettes.gdshader")

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(1)
		return
	var passed: bool = _batches() and _compat() and _budget(args[0]) and await _stamp_and_lifetime()
	quit(0 if passed else 1)

func _batches() -> bool:
	var effect := Alpha.RimHolePass.new()
	var batch: Alpha.RimHolePass.Batch = effect.acquire_batch()
	var retained: WeakRef = weakref(batch)
	var dispatch: Callable = batch.dispatch
	batch = null
	var alive: bool = is_instance_valid(retained.get_ref()) and dispatch.is_valid()
	if alive: dispatch.call()
	var reused: bool = alive and effect.acquire_batch() == retained.get_ref()
	print("FEL37 BATCH deferred_alive=%s reused=%s %s" % [alive, reused, "PASS" if reused else "FAIL"])
	return reused

func _compat() -> bool:
	var image := Image.create_empty(9, 9, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(1, 2, 7, 6), Color.WHITE)
	image.fill_rect(Rect2i(2, 3, 5, 4), Color.TRANSPARENT)
	image.set_pixel(2, 2, Color(1.0, 1.0, 1.0, 0.4))
	var view := SubViewport.new()
	view.size = image.get_size()
	root.add_child(view)
	var rig := Node2D.new()
	view.add_child(rig)
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture = ImageTexture.create_from_image(image)
	rig.add_child(sprite)
	var raster := Alpha.ActionRaster.new()
	raster.single_quad = true
	raster.source_pixels = func(_texture: Texture2D) -> Image: return image
	var bits: PackedByteArray = raster.capture(view, rig, 1.0)
	var holes: Image = Alpha.hole_image(bits, view.size)
	var passed: bool = bits[2 * 9 + 2] == 0 and holes.get_pixel(3, 4).r == 0.0
	print("FEL37 COMPAT_RASTER gap_open=%s %s" % [passed, "PASS" if passed else "FAIL"])
	view.free()
	return passed

func _budget(path: String) -> bool:
	var source := Image.load_from_file(path)
	if source == null or source.get_size() != Vector2i(80, 130): return false
	var bits: PackedByteArray = Alpha.solid_pixels(source, Rect2i(Vector2i.ZERO, source.get_size()))
	var mask: Image = Alpha.hole_image(bits, source.get_size())
	var kept: bool = mask.get_pixel(2, 3).r == 0.0 and mask.get_data().count(255) == 0
	print("FEL37 BUDGET_WITNESS sample=(2,3) kept=%s %s" % [kept, "PASS" if kept else "FAIL"])
	return kept

func _stamp_and_lifetime() -> bool:
	root.size = Gallery.SIZE
	root.content_scale_size = Gallery.SIZE
	var board: Control = Board.new()
	root.add_child(board)
	board.size = Gallery.SIZE
	var hero: Dictionary = Gallery.submit(board, "player", "front")
	await process_frame
	await process_frame
	var overlay: Node = board.get_node("OcclusionSilhouettes")
	var masks: Node = overlay.get("hole_masks")
	var renderer: Node = board.unit_cutout_renderer(hero)
	var rim: Sprite2D = overlay.team.entries[hero["key"]]["sprite"]
	var undo: Button = Undo.new()
	var rig: Node2D = renderer.rigs[renderer.facing]
	renderer.reduced_motion = false
	renderer.set_process(false)
	renderer._apply_pose()
	masks.software_proof = true
	masks.sample()
	var first: int = masks.builds
	var stale: int = 0
	var prior: PackedByteArray
	for opacity: float in [0.25, 1.0]:
		undo._set_hero_alpha(renderer, opacity)
		var prior_builds: int = masks.builds
		masks.sample()
		stale += int(masks.builds != prior_builds + 1)
		var ink: ShaderMaterial = rim.material
		var cached: Texture2D = ink.get_shader_parameter("body_holes")
		var fresh := Alpha.ActionRaster.new()
		fresh.single_quad = true
		fresh.source_pixels = Alpha.cpu_texture_source
		var bits: PackedByteArray = fresh.capture(renderer.viewport, rig, 1.0)
		var expected: PackedByteArray = Alpha.hole_image(bits, fresh.size).get_data()
		if cached == null or cached.get_image().get_data() != expected: stale += 1
		if not prior.is_empty() and prior == expected: stale += 1
		prior = expected
		masks.sample()
		stale += int(masks.builds != prior_builds + 1)
	undo.free()
	print("FEL37 STAMP undo_fade rebuilds=%d stale=%d %s" %
		[masks.builds - first, stale, "PASS" if stale == 0 else "FAIL"])
	masks.software_proof = false

	# A sheet remains referenced while the rim steps through its regions.
	# Exercise the 64-entry cap, then the room boundary, using the same sheet.
	var static_rim := Sprite2D.new()
	var material := ShaderMaterial.new()
	material.shader = Outline
	material.set_shader_parameter("rim_color", Color.RED)
	static_rim.material = material
	board.add_child(static_rim)
	var sheet := ImageTexture.create_from_image(Image.create_empty(65 * 2, 2, false, Image.FORMAT_RGBA8))
	var frame := AtlasTexture.new()
	frame.atlas = sheet
	for index: int in 64: _bind_frame(masks, static_rim, frame, index)
	_bind_frame(masks, static_rim, frame, 0)
	_bind_frame(masks, static_rim, frame, 64)
	var capped: bool = masks._static_count == 64 and masks._masks.has([sheet, Rect2i(0, 0, 2, 2)]) 		and not masks._masks.has([sheet, Rect2i(2, 0, 2, 2)])
	# Repeat the review's successive textures with a single consumer.
	var retired: bool = true
	for index: int in 64:
		var image := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
		image.set_pixel(1, 1, Color(1.0, 1.0, 1.0, float(index) / 64.0))
		masks.bind(static_rim, {"texture": ImageTexture.create_from_image(image)})
		masks.sample()
		retired = retired and masks._static_count == 1
	static_rim.free()
	var state: Dictionary = board.combat_state.duplicate(true)
	state["room_coord"] = Vector2i.ONE
	var none: Array[Vector2i]
	board.set_combat_state(state, none, none, Vector2i(-1, -1), "", "", {}, {}, {"board_framing_mode": "room"})
	overlay.sync_coverage()
	masks.sample()
	var passed: bool = capped and retired and masks._static_count == 0
	print("FEL37 LIFETIME static_after_room=%d %s" % [masks._static_count, "PASS" if passed else "FAIL"])
	board.free()
	return passed and stale == 0

func _bind_frame(masks: Node, rim: Sprite2D, frame: AtlasTexture, index: int) -> void:
	frame.region = Rect2(index * 2, 0, 2, 2)
	masks.bind(rim, {"texture": frame})
	masks.sample()
