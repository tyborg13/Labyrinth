extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Gallery = preload("res://tools/fel36/board_case.gd")
const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Maquette = preload("res://scripts/maquette_cutout_runtime/presentation.gd")
const Pixels = preload("res://scripts/maquette_cutout_runtime/pixel_presentation.gd")
const Outline = preload("res://scripts/board_occlusion_silhouettes.gdshader")
const Encounter = preload("res://tools/fel37/encounter.gd")

var _max_cycle: int = 0
var _longest: String
var _stepped: int = 0

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(1)
		return
	root.size = Gallery.SIZE
	root.content_scale_size = Gallery.SIZE
	var board: Control = Board.new()
	root.add_child(board)
	board.size = Gallery.SIZE
	var types: Array = Gallery.Data.enemies().keys()
	types.append("player")
	types.sort()
	for type: String in types:
		var unit: Dictionary = Gallery.submit(board, type, "front")
		if unit.is_empty():
			push_error("FEL37 failed to instantiate " + type)
			quit(1)
			return
		_inventory(board, unit)
	board.free()
	print("FEL37 PHASE_ROSTER units=%d stepped=%d longest=%s max_cycle=%d" %
		[types.size(), _stepped, _longest, _max_cycle])
	if _longest.is_empty() or not Maquette.handles(_longest):
		quit(1)
		return
	var passed: bool = await _depth4(args[0])
	quit(0 if passed else 1)

func _inventory(board: Control, unit: Dictionary) -> void:
	var name: String = unit["type"]
	var renderer: Node = board.unit_cutout_renderer(unit)
	if not is_instance_valid(renderer):
		var frames: Array[Texture2D] = board._unit_idle_frames(unit)
		var regions: Dictionary = {}
		for frame: Texture2D in frames:
			var key: Array = [frame.atlas, frame.region] if frame is AtlasTexture else [frame]
			regions[key] = true
		print("FEL37 PHASE_UNIT unit=%s kind=%s distinct=%d" %
			[name, "static" if frames.is_empty() else "sheet", maxi(1, regions.size())])
		return
	renderer.set_process(false)
	var slots: int = Sources.HoleMasks.stepped_capacity(renderer)
	if slots == 0:
		print("FEL37 PHASE_UNIT unit=%s kind=continuous distinct_stepped=0" % name)
		return
	var seconds: float = renderer.motion_data()["clips"]["idle"]["seconds"]
	var largest: int = 0
	var stamp := Sources.RasterInputs.new()
	renderer.reduced_motion = false
	renderer.clip = "idle"
	for facing: String in ["front", "rear"]:
		renderer.facing = facing
		for mirrored: bool in [false, true]:
			renderer.mirrored = mirrored
			var painted: Dictionary = {}
			for slot: int in slots:
				var first: float = float(slot) / Pixels.LOOP_FPS
				var end: float = minf(float(slot + 1) / Pixels.LOOP_FPS, seconds)
				renderer.seed_idle_phase((first + end) * 0.5 / seconds)
				stamp.refresh(renderer.viewport, renderer)
				if not painted.has(stamp.values): painted[stamp.values.duplicate()] = true
			largest = maxi(largest, painted.size())
	_stepped += 1
	if largest > _max_cycle:
		_max_cycle = largest
		_longest = name
	print("FEL37 PHASE_UNIT unit=%s kind=stepped slots=%d distinct=%d" % [name, slots, largest])

func _depth4(fixture: String) -> bool:
	var scene: Control = Encounter.load_encounter(root, fixture, false, true)
	if scene == null: return false
	var board: Control = scene.get("board_view")
	var ready: bool = false
	for frame: int in Encounter.SETTLE_LIMIT:
		await _frame()
		if Encounter.ready(scene, board):
			ready = true
			break
	if not ready: return false

	var overlay: Node = board.get_node("OcclusionSilhouettes")
	var masks: Node = overlay.hole_masks
	var stock_stepped: int = 0
	for unit: Dictionary in board._visible_units():
		var actor: Node = board.unit_cutout_renderer(unit)
		stock_stepped += int(Sources.HoleMasks.stepped_capacity(actor) > 0)

	# The prescribed encounter uses continuous idle renderers. Add the longest
	# shipped stepped idle as a proof consumer without changing those actors.
	var renderer: Node = Maquette.renderer_script(_longest).new()
	board.add_child(renderer)
	renderer.present({}, false, true)
	var rim := Sprite2D.new()
	var material := ShaderMaterial.new()
	material.shader = Outline
	material.set_shader_parameter("rim_color", Color.WHITE)
	rim.material = material
	board.add_child(rim)
	masks.bind(rim, {"texture": renderer.texture(), "renderer": renderer})
	var seconds: float = renderer.motion_data()["clips"]["idle"]["seconds"]
	var warm_frames: int = ceili(seconds * Encounter.FPS) * 2
	for frame: int in warm_frames: await _frame()
	var stepped_before: int = masks.stepped_builds
	var total_before: int = masks.builds
	for frame: int in Encounter.FPS: await _frame()
	var steady: int = masks.stepped_builds - stepped_before
	var region: RefCounted = masks._rims[rim.get_instance_id()]["source"]
	var retained: int = region.phase_capacity
	var passed: bool = steady == 0 and region.phases.size() == _max_cycle and _max_cycle <= retained
	print("FEL37 PHASES_SCOPE stock_stepped=%d exercised_stepped=%d other_builds_60f=%d warmup_frames=%d" %
		[stock_stepped, region.phases.size(), masks.builds - total_before - steady, warm_frames])
	print("FEL37 PHASES max_cycle=%d retained=%d steady_builds_60f=%d %s" %
		[_max_cycle, retained, steady, "PASS" if passed else "FAIL"])
	return passed

func _frame() -> void:
	await process_frame
	var complete := Signal(self, "process_settled")
	complete.emit.call_deferred()
	await complete
	RenderingServer.frame_pre_draw.emit()
	RenderingServer.frame_post_draw.emit()

signal process_settled
