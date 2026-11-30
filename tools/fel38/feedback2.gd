extends "res://tools/fel38/feedback.gd"

const SETTLE_FRAMES := 120
const FLAP_SAMPLES := 6
const INCLUDE_PATH := "res://tools/fel38/feedback_time.gdshaderinc"

signal settled_process

class SizeMasks extends Sources.HoleMasks:
	var measured_size := Vector2i(1, 9)
	var reads: int = 0

	func _live_target_size(_view: SubViewport) -> Vector2i:
		reads += 1
		return measured_size

class ReadyPass extends RetryPass:
	func _source_rd_texture(source: RID) -> RID:
		lookups += 1
		return source

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(1)
		return
	RenderingServer.render_loop_enabled = false
	var passed: bool
	match args[0]:
		"safe": passed = _safe()
		"time-flap": passed = await _time_flap()
		"detached": passed = _detached()
		"size": passed = _size()
		"shader": passed = _shader()
	quit(int(not passed))

func _safe() -> bool:
	var masks := DeviceMasks.new()
	root.add_child(masks)
	var gpu: bool = masks._gpu
	masks.free()
	return _report("SAFE", "simulated_rd=true compute=%s" % gpu, gpu)

func _time_flap() -> bool:
	root.size = Gallery.SIZE
	root.content_scale_size = Gallery.SIZE
	var board := Board.new()
	root.add_child(board)
	board.size = Gallery.SIZE
	Gallery.submit(board, "crawler", "front")
	var state: Dictionary = {
		"grid": board.combat_state["grid"], "room_coord": Vector2i.ONE, "turn": 1,
		"player": {"pos": Vector2i(7, 5), "hp": Gallery.HP, "max_hp": Gallery.HP},
		"enemies": [
			{"id": 1, "type": "vaeloryx", "pos": Vector2i(5, 5), "hp": Gallery.HP, "max_hp": Gallery.HP},
			{"id": 2, "type": "crawler", "pos": Vector2i(4, 4), "hp": Gallery.HP, "max_hp": Gallery.HP},
		]}
	var none: Array[Vector2i]
	board.set_combat_state(state, none, none, Vector2i(-1, -1), "", "", {}, {}, {})
	for frame: int in SETTLE_FRAMES: await _sample_frame()
	var overlay: Node = board.get_node("OcclusionSilhouettes")
	var renderer: Node
	for unit: Dictionary in board._visible_units():
		if unit["key"] == "enemy_2": renderer = board.unit_cutout_renderer(unit)
	if renderer == null: return false
	renderer.set_process(false)
	var initially_visible: bool = overlay.entries.has("enemy_2")
	var item := Sprite2D.new()
	item.name = "TimedCoverageFixture"
	var ink := ShaderMaterial.new()
	var timed := Shader.new()
	timed.resource_name = "FlapTimedAlpha"
	timed.code = _timed_code()
	ink.shader = timed
	item.material = ink
	renderer.viewport.add_child(item)
	await _sample_frame()
	var suppressed: bool = not overlay.entries.has("enemy_2")
	var before: int = overlay.coverage_builds
	var xray_frames: int = 0
	for index: int in FLAP_SAMPLES:
		item.visible = index % 2 == 0
		await _sample_frame()
		xray_frames += int(overlay.entries.has("enemy_2"))
	var builds: int = overlay.coverage_builds - before
	var clean := Shader.new()
	clean.code = "shader_type canvas_item; void fragment() { COLOR.a *= 1.0; }"
	# The sprite is hidden. Material replacement and edits still reconcile.
	ink.shader = clean
	await _sample_frame()
	var swapped: bool = overlay.entries.has("enemy_2")
	clean.code = _timed_code()
	await _sample_frame()
	var edited: bool = not overlay.entries.has("enemy_2")
	board.free()
	return _report("TIME_FLAP", "initial=%s suppressed=%s toggles=%d rebuilds=%d xray_frames=%d swap=%s edit=%s" %
		[initially_visible, suppressed, FLAP_SAMPLES, builds, xray_frames, swapped, edited],
		initially_visible and suppressed and builds == 0 and xray_frames == 0 and swapped and edited)

static func _timed_code() -> String:
	return "shader_type canvas_item; void fragment() { COLOR.a *= step(0.5, fract(TIME)); }"

func _sample_frame() -> void:
	await process_frame
	settled_process.emit.call_deferred()
	await settled_process
	RenderingServer.frame_pre_draw.emit()
	RenderingServer.frame_post_draw.emit()

func _detach(view: SubViewport) -> void:
	root.remove_child(view)

func _detached() -> bool:
	var masks := Sources.HoleMasks.new()
	root.add_child(masks)
	masks._track_viewport(root)
	node_added.connect(masks._track_viewport)
	node_removed.connect(masks._untrack_viewport)
	var detached: SubViewport = _view(root, SIZE, SubViewport.UPDATE_ALWAYS)
	var live: SubViewport = _view(root, SIZE, SubViewport.UPDATE_DISABLED)
	RenderingServer.request_frame_drawn_callback(_detach.bind(detached))
	masks._request_live_draw(live)
	masks._draw_live_inputs()
	var removed: bool = not detached.is_inside_tree()
	var outside: int = _mode(detached)
	if removed: root.add_child(detached)
	var reattached: int = _mode(detached)
	detached.free()
	live.free()
	node_added.disconnect(masks._track_viewport)
	node_removed.disconnect(masks._untrack_viewport)
	masks.free()
	return _report("DETACHED", "removed=%s outside=%d reattached=%d" % [removed, outside, reattached],
		removed and outside == SubViewport.UPDATE_ALWAYS and reattached == SubViewport.UPDATE_ALWAYS)

func _size() -> bool:
	var masks := SizeMasks.new()
	root.add_child(masks)
	masks._track_viewport(root)
	node_added.connect(masks._track_viewport)
	node_removed.connect(masks._untrack_viewport)
	var pass_model := ReadyPass.new()
	pass_model._scratch_texels = SIZE.x * SIZE.y
	masks._pass = pass_model
	masks._gpu = true
	var actor: Actor = _actor(masks)
	var rid: RID = actor.viewport.get_viewport_rid()
	RenderingServer.viewport_set_size(rid, 1, SIZE.y)
	var draws: Array[int]
	draws.append(0)
	var sentinel := Resource.new()
	sentinel.changed.connect(func() -> void: draws[0] += 1)
	RenderingServer.request_frame_drawn_callback(sentinel.emit_changed)
	masks.sample()
	var first_writes: int = pass_model.writes
	var first_draws: int = draws[0]
	var job: Dictionary = masks._masks.values()[0].job
	var queued: int = job["queued_revision"]
	var completed: int = job["completed_revision"]
	masks.measured_size = SIZE
	RenderingServer.viewport_set_size(rid, SIZE.x, SIZE.y)
	masks.sample()
	var valid_writes: int = pass_model.writes
	var valid_draws: int = draws[0]
	# A subsequent pose uses the cached size. Re-track and resize each refresh it.
	actor.body.position.x += 1.0
	masks.sample()
	var cached_reads: int = masks.reads
	actor.viewport.size.x += 1
	actor.body.position.x += 1.0
	masks.sample()
	var resized_reads: int = masks.reads
	masks._untrack_viewport(actor.viewport)
	masks._track_viewport(actor.viewport)
	actor.body.position.x += 1.0
	masks.sample()
	var retracked_reads: int = masks.reads
	actor.free()
	node_added.disconnect(masks._track_viewport)
	node_removed.disconnect(masks._untrack_viewport)
	masks._gpu = false
	masks.free()
	var passed: bool = first_writes == 0 and first_draws == 0 and queued == -1 and completed == -1 \
		and valid_writes == 1 and valid_draws == 1 and cached_reads == 2 and resized_reads == 3 and retracked_reads == 4
	return _report("SKIPPED_SIZE", "undersized_writes=%d undersized_draws=%d queued=%d completed=%d restored_writes=%d restored_draws=%d size_reads=[%d,%d,%d]" %
		[first_writes, first_draws, queued, completed, valid_writes, valid_draws, cached_reads, resized_reads, retracked_reads], passed)

func _shader() -> bool:
	var actor: Actor = _actor(null)
	var ink: ShaderMaterial = _ink(actor, "#include \"%s\"\nvoid fragment() { COLOR.a *= coverage(); }" % INCLUDE_PATH)
	var stamp := Sources.RasterInputs.new()
	stamp.refresh(actor.viewport, actor)
	var included: bool = stamp.time_shader == ink.shader
	var include := load(INCLUDE_PATH) as ShaderInclude
	var original: String = include.code
	include.code = "float coverage() { return 1.0; }"
	stamp.refresh(actor.viewport, actor)
	var edited: bool = stamp.time_shader == null
	include.code = original
	stamp.refresh(actor.viewport, actor)
	var restored: bool = stamp.time_shader == ink.shader
	var opacity: int = 0
	for form: String in ["COLOR.a = (COLOR.a * opacity);", "COLOR.a = ((opacity * COLOR.a));",
			"COLOR.w = (COLOR.a * opacity);", "COLOR.a *= (opacity);"]:
		ink = _ink(actor, "uniform float opacity = 0.6; void fragment() { %s }" % form)
		var state: Alpha.ShaderCoverage = stamp.shader_inputs(ink.shader)
		opacity += int(is_equal_approx(state.opacity(ink, actor.body), OPACITY))
	actor.free()
	return _report("SHADER_INCLUDE", "time=%s edit=%s restored=%s opacity_forms=%d" %
		[included, edited, restored, opacity], included and edited and restored and opacity == 4)
