extends SceneTree

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Case = preload("res://tools/fel36/board_case.gd")
const Storm = preload("res://assets/units/storm_capacitor_cutout/renderer.gd")
const Crawler = preload("res://scripts/crawler_cutout/renderer.gd")
const SIZE := Vector2i(16, 16)
const WIDE_CHILDREN := 60000
const SETTLE_LIMIT := 1200

var _failures: int

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Case.SIZE
	await _hero()
	_reduced()
	await _storm()
	_reparent()
	_wide()
	_pool()
	print("FEL43 V2R3_REPRO checks=6 failures=%d %s" % [_failures, _status(_failures == 0)])
	quit(int(_failures != 0))

func _hero() -> void:
	var board := Board.new()
	root.add_child(board)
	board.size = Case.SIZE
	Case.submit(board, "crawler", "front")
	var painter: Node = board._occlusion_silhouettes
	painter.current_sources()
	var actor: Node = board.unit_cutout_renderer({"type": "player"})
	var raster: RefCounted = painter.alpha_masks._actions
	var registered: bool = raster._warm_owners.has(actor.get_instance_id())
	for frame: int in SETTLE_LIMIT:
		if not raster.prepare_frame(): break
		await process_frame
	var before: int = raster._textures.size()
	actor.present({"clip": "shoot", "phase": 0.3, "direction": Vector2i.UP}, false)
	raster.collect_cells = true
	raster.capture(actor.viewport, actor.rigs[actor.facing])
	var added: int = raster._textures.size() - before
	_report("hero registered=%s facing=%s inline_entries=%d" % [registered, actor.facing, added],
		registered and actor.facing == "rear" and added == 0)
	board.free()

func _reduced() -> void:
	var board := Board.new()
	root.add_child(board)
	board.size = Case.SIZE
	Case.submit(board, "crawler", "front")
	var painter: Node = board._occlusion_silhouettes
	painter.current_sources()
	var raster: RefCounted = painter.alpha_masks._actions
	var actor: Node = board.unit_cutout_renderer({"type": "player"})
	var crawler: Node = board.unit_cutout_renderer(board.combat_state["enemies"][0])
	var warm: RefCounted = raster._warm_owners[crawler.get_instance_id()]
	var pending: bool = warm.dirty
	board.presentation["protagonist_motion"] = {"clip": "shoot", "phase": 0.3, "direction": Vector2i.UP}
	actor.present(board.presentation["protagonist_motion"], true)
	painter._process(1.0 / 60.0)
	_report("reduced_shoot shown=%s crawler_pending=%s before=%s" % [actor.snapshot()["clip"], warm.dirty, pending],
		actor.snapshot()["clip"] == "shoot" and pending and warm.dirty)
	board.free()

func _storm() -> void:
	var actor := Storm.new()
	root.add_child(actor)
	actor.set_process(false)
	var raster := Alpha.ActionRaster.new()
	raster.collect_cells = true
	raster.queue_preparation(actor)
	var remaining: bool = true
	for frame: int in SETTLE_LIMIT:
		remaining = raster.prepare_frame()
		if not remaining: break
		await process_frame
	actor.present({"clip": "discharge", "phase": 0.30, "direction": Vector2i.DOWN}, false)
	var texture: Texture2D = actor.rigs[actor.facing].bones["column"].get_node("column").texture
	var path: String = texture.get_meta("asset_source_path", "")
	var cached: bool = raster._textures.has(texture.get_instance_id())
	if "source_images" in raster: cached = cached or raster.get("source_images").ready_image(texture) != null
	raster.capture(actor.viewport, actor.rigs[actor.facing])
	_report("storm texture=%s drained=%s before_attack=%s" % [path.get_file(), not remaining, cached],
		path.ends_with("column_glow_2.png") and not remaining and cached)
	actor.free()

func _reparent() -> void:
	var first := Crawler.new()
	var second := Crawler.new()
	root.add_child(first)
	root.add_child(second)
	var raster := Alpha.ActionRaster.new()
	raster.queue_preparation(first)
	var view: SubViewport = first.viewport
	view.reparent(second)
	var accepted: bool = raster._prepare_owner(first.get_instance_id(), view)
	_report("reparent accepted=%s owners=%d" % [accepted, raster._texture_owners.size()],
		not accepted and raster._texture_owners.is_empty())
	first.free()
	second.free()

func _wide() -> void:
	var actor := Crawler.new()
	root.add_child(actor)
	var raster := Alpha.ActionRaster.new()
	raster.queue_preparation(actor)
	var container := Node.new()
	actor.viewport.add_child(container)
	for child: int in WIDE_CHILDREN: container.add_child(Node.new())
	var owner: RefCounted = raster._warm_owners[actor.get_instance_id()]
	raster._select_texture_owner(actor.viewport)
	var started: int = Time.get_ticks_usec()
	var done: bool = raster._index_bindings(actor, owner, started + 650)
	var queued: int = owner.scan.size()
	_report("wide done=%s queued=%d usec=%d" % [done, queued, Time.get_ticks_usec() - started],
		not done and queued < WIDE_CHILDREN / 2)
	actor.free()

func _pool() -> void:
	var painter := Sources.HoleMasks.new()
	root.add_child(painter)
	var mask := Texture2DRD.new()
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; uniform sampler2D copied_mask;"
	var ink := ShaderMaterial.new()
	ink.shader = shader
	ink.set_shader_parameter("copied_mask", mask)
	var sprite := Sprite2D.new()
	sprite.material = ink
	root.add_child(sprite)
	painter._spare_r8[SIZE] = [mask]
	painter._spare_texels = SIZE.x * SIZE.y
	if painter._pass != null: painter._pass._outputs[mask.get_instance_id()] = {"texture": mask}
	var suppressed: bool = painter._take_r8(SIZE) != mask
	if painter._pass != null: painter._pass._outputs.clear()
	_report("r8 copied_mask_rejected=%s" % suppressed, suppressed)
	sprite.free()
	painter.free()

func _report(label: String, valid: bool) -> void:
	_failures += int(not valid)
	print("FEL43 V2R3_REPRO %s %s" % [label, _status(valid)])

static func _status(valid: bool) -> String:
	return "PASS" if valid else "FAIL"
