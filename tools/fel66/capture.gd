extends SceneTree

const Factory = preload("res://tools/guardian_inspection.gd")
const RunEngine = preload("res://scripts/run_engine.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Terrain = preload("res://scripts/combat_terrain_rules.gd")
const Surfaces = preload("res://scripts/board_surface_rules.gd")
const GroundField = preload("res://scripts/board_pixel_surface_field.gd")
const Outcomes = preload("res://scripts/combat_outcome_feedback.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Hover = preload("res://tools/txt43/native_hover.gd")

const SIZE := Vector2i(1920, 1080)
const SEED: int = 7262026
const HERO_TILE := Vector2i(4, 6)
const CRAGHIDE_TILE := Vector2i(3, 3)
const RELOCATED_MITE_TILE := Vector2i(3, 2)
const RISE_TILE := Vector2i(5, 6)
const SECOND_OUTCROP_TILE := Vector2i(6, 5)
const PILLAR_TILE := Vector2i(5, 5)
const FRONT_OFFSETS: Array[Vector2i] = [Vector2i.ONE, Vector2i.RIGHT, Vector2i.DOWN]
const PARKED_POINTER := Vector2(8, 8)
const OUTCROP_TOOLTIP_TITLE: String = "Crag Outcrop"
const FIXTURE_VISION_BONUS: int = 12
const FIXTURE_OUTCROP_HEALTH: int = 3
const SETTLE_FRAMES: int = 4
const READY_FRAME_LIMIT: int = 600
const FOCUS_SETTLE_SECONDS: float = 0.28
const INVERSE_PROGRESS_ITERATIONS: int = 24
const RISE_POSES: Array[float] = [0.1, 0.3, 0.6, 1.0]
const SINK_POSES: Array[float] = [0.3, 0.7, 0.9]
const PERF_WARMUP_CYCLES: int = 2
const PERF_SAMPLE_CYCLES: int = 10
const PERF_PHASE_FRAMES: int = 20
const CLIP_FPS: int = 30
const CLIP_REST_FRAMES: int = CLIP_FPS / 2
const CLIP_ACTION_LIMIT_FRAMES: int = CLIP_FPS * 5

var _combat := Combat.new()
var _canvas: SubViewport
var _scene: Control
var _board: Control
var _headless: bool
var _baseline: bool
var _clip: bool
var _output: String
var _failed: bool

class ClipPacing extends "res://scripts/combat_pacing.gd":
	# Advance the production animation scheduler one game-speed tick per PNG.
	# Saving a frame to disk must not consume any of the next animation beat.
	func _sync_clock() -> void:
		_clock_usec += _movie_clock.advance(Engine.get_process_frames(), 1.0 / CLIP_FPS,
			Engine.time_scale, is_inside_tree() and get_tree().paused)

class HeadlessDraw extends Node:
	func _process(_delta: float) -> void:
		RenderingServer.frame_post_draw.emit()

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_headless = DisplayServer.get_name() == "headless"
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_baseline = args.has("--baseline")
	_clip = args.has("--clip")
	for argument: String in args:
		if argument.begins_with("--output="): _output = argument.trim_prefix("--output=")
	if _headless and args.has("--validate"):
		var draw := HeadlessDraw.new()
		draw.process_priority = 1000
		root.add_child.call_deferred(draw)
	call_deferred("_run", args)

func _run(args: PackedStringArray) -> void:
	if _headless and not args.has("--validate"):
		_fail("Use the native visual runner for images or --validate for fixture checks.")
		return
	if not _headless and OS.get_environment("LABYRINTH_CEL_LOOK") != "all":
		_fail("Set LABYRINTH_CEL_LOOK=all.")
		return
	if _output.is_empty() or DirAccess.make_dir_recursive_absolute(_output) != OK:
		_fail("Supply a writable --output= directory.")
		return
	var engine := RunEngine.new()
	var run: Dictionary = Factory.build(engine, _combat, engine.create_new_run(SEED, Store.default_data()),
		{"guardian_id": "craghide", "guardian_case": "encounter"})
	var before: Dictionary = run["combat_state"]
	if not _stage(before):
		_fail("The Craghide fixture cannot be staged.")
		return
	print("FEL66 TILES rise_sink=%s hero_rest=%s craghide_rest=%s relocated_mite=%s second_outcrop=%s pillar=%s front=%s enemy_xray=%s hero_reveal=%s tooltip=%s" % [
		RISE_TILE, HERO_TILE, CRAGHIDE_TILE, RELOCATED_MITE_TILE, SECOND_OUTCROP_TILE, PILLAR_TILE,
		FRONT_OFFSETS.map(func(offset: Vector2i) -> Vector2i: return RISE_TILE + offset),
		RISE_TILE - Vector2i.ONE, RISE_TILE - Vector2i.ONE, RISE_TILE])
	var after: Dictionary = _play_geode(before)
	var terrain_index: int = _combat._terrain_index_at_tile(after, RISE_TILE)
	if terrain_index < 0:
		_fail("Playing Geode did not raise the evidence Outcrop.")
		return
	var terrain: Dictionary = after["terrain"][terrain_index]
	await _mount(run)
	if _failed: return
	var events: Array = Outcomes.prepare(_scene.call("_surface_events_between", before, after))
	if not events.any(func(event: Dictionary) -> bool: return event.get("terrain_id") == terrain["id"]):
		_fail("Geode did not produce the terrain_created feedback event.")
		return
	_render(after, {})
	await _settle()
	if not _clear_front(_board.get("_occlusion_silhouettes"), after):
		_fail("An actor or prop occupies one of the Geode tile's front neighbours.")
		return
	var destroyed: Dictionary = _combat._damage_terrain(after.duplicate(true), terrain_index, int(terrain["hp"]))
	var destruction: Array[Dictionary] = _scene.call("_destroyed_terrain_units_between_states", after, destroyed)
	if destruction.size() != 1 or not Surfaces.has_rubble(destroyed, RISE_TILE):
		_fail("The actual terrain damage path did not produce one destruction and Rubble.")
		return
	if args.has("--perf"):
		await _measure(after, destroyed, events, destruction[0])
	elif _clip:
		await _capture_clips(before, after, destroyed)
	else:
		await _capture_sequence(after, destroyed, events, terrain, destruction[0])
	if not _failed: print("FEL66 %s: PASS" % ("FIXTURE" if _headless else "NATIVE"))
	await _shutdown()

func _stage(state: Dictionary) -> bool:
	if state["enemies"].is_empty() or state["enemies"][0]["type"] != "craghide": return false
	if state["grid"][PILLAR_TILE.y][PILLAR_TILE.x] != "pillar": return false
	state["player"]["pos"] = HERO_TILE
	state["enemies"][0]["pos"] = CRAGHIDE_TILE
	for enemy: Dictionary in state["enemies"]:
		if enemy["type"] == "stoneback_mite" and enemy["pos"] == RISE_TILE:
			enemy["pos"] = RELOCATED_MITE_TILE
	var hand: Array = state["deck"]["hand"]
	if hand.is_empty(): return false
	hand[0] = "geode"
	state["umbra"]["vision_bonus"] = FIXTURE_VISION_BONUS
	var source := {"actor_kind": "enemy", "actor_id": state["enemies"][0]["id"], "element": "earth"}
	return Terrain.raise_outcrop(_combat, state, SECOND_OUTCROP_TILE, FIXTURE_OUTCROP_HEALTH, source)

func _clear_front(overlay: Node, state: Dictionary) -> bool:
	var sources: Array = overlay.call("current_sources")
	for offset: Vector2i in FRONT_OFFSETS:
		var tile: Vector2i = RISE_TILE + offset
		if not Terrain.is_empty_floor(_combat, state, tile): return false
		for source: Dictionary in sources:
			if source.get("tile") == tile and source.get("kind") in ["prop", "terrain", "unit", "loot", "trap"]:
				return false
	return true

func _play_geode(before: Dictionary) -> Dictionary:
	var after: Dictionary = _combat.prepare_player_card(before, 0)
	for action: Dictionary in _combat.card_play_actions("geode", after):
		after = _combat.apply_player_action(after, action, RISE_TILE if _combat.player_action_needs_target(action) else Vector2i(-1, -1))
	return _combat.finish_player_card(after, 0)

func _mount(run: Dictionary) -> void:
	Settings.set_storage_path("user://fel66-settings.json")
	Store.set_storage_path("user://fel66-profile.json")
	Store.set_run_storage_path("user://fel66-run.save")
	var settings: Dictionary = Settings.default_settings()
	settings.merge({"ui_scale": 1.0, "display_mode": Settings.DISPLAY_WINDOWED, "reduced_motion": false}, true)
	Settings.save_settings(settings)
	Settings.apply_settings(settings, root, false)
	root.size = SIZE
	root.content_scale_size = SIZE
	root.gui_embed_subwindows = true
	_canvas = SubViewport.new()
	_canvas.size = SIZE
	_canvas.disable_3d = true
	_canvas.msaa_2d = Viewport.MSAA_4X
	_canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED if _headless else SubViewport.UPDATE_ALWAYS
	# Keep this viewport's GUI pointer independent of the OS cursor.
	root.add_child(_canvas)
	Hover.prepare(_canvas)
	_scene = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	if _clip:
		_scene.get("_combat_pacing").free()
		var pacing := ClipPacing.new()
		_scene.set("_combat_pacing", pacing)
		pacing.install(_scene)
	_canvas.add_child(_scene)
	await process_frame
	_scene.call("_load_run_state", run)
	_scene.call("_close_dialogue")
	_board = _scene.get("board_view")
	for frame: int in READY_FRAME_LIMIT:
		await process_frame
		if _scene.call("initial_presentation_is_ready") and not _scene.get("_animation_lock"):
			if _canvas.size != SIZE or not is_equal_approx(Typography.ui_scale(_scene), 1.0):
				_fail("The mounted fixture needs a 1920x1080 canvas at 100% UI scale.")
			Hover.move_pointer(_canvas, PARKED_POINTER)
			return
	_fail("The Craghide scene did not reach combat readiness.")

func _render(state: Dictionary, presentation: Dictionary) -> void:
	_scene.call("_render_board_state", state, presentation)

func _sample_rise(progress: float, events: Array, terrain_id: String) -> Dictionary:
	# Convert the requested outcrop_progress output to its feedback-clock input.
	var low: float = 0.0
	var high: float = 1.0
	for iteration: int in INVERSE_PROGRESS_ITERATIONS:
		var mid: float = (low + high) * 0.5
		if Outcomes.outcrop_progress(events, terrain_id, mid, false) < progress: low = mid
		else: high = mid
	return {"surface_feedback_events": events, "surface_feedback_progress": 1.0 if progress == 1.0 else (low + high) * 0.5}

func _sample_sink(progress: float, terrain: Dictionary) -> Dictionary:
	return {"terrain_destruction_units": [terrain.merged({"destruction_progress": progress}, true)]}

func _capture_sequence(after: Dictionary, destroyed: Dictionary, events: Array, terrain: Dictionary, destruction: Dictionary) -> void:
	await _capture("rest")
	for progress: float in RISE_POSES:
		_render(after, _sample_rise(progress, events, str(terrain["id"])))
		if not is_equal_approx(float(_board.call("_procedural_terrain_rise", terrain)), progress):
			_fail("The Geode frame did not reach the requested rise progress.")
			return
		await _capture("rise_%03d" % roundi(progress * 100.0))
	_render(destroyed, _sample_sink(0.0, destruction))
	await _settle()
	if not _rubble_is_visible():
		_fail("Rubble was absent on the first destruction frame.")
		return
	print("FEL66 RUBBLE tile=%s destruction_progress=0 visible=true" % RISE_TILE)
	for progress: float in SINK_POSES:
		_render(destroyed, _sample_sink(progress, destruction))
		await _capture("sink_%03d" % roundi(progress * 100.0))
	_render(destroyed, {})
	await _capture("rubble")

	var enemy_pose: Dictionary = after.duplicate(true)
	enemy_pose["enemies"][0]["pos"] = RISE_TILE - Vector2i.ONE
	_render_pose(enemy_pose)
	await _settle()
	var overlay: Node = _board.get("_occlusion_silhouettes")
	if not _clear_front(overlay, enemy_pose):
		_fail("The x-ray fixture has a foreground obstruction ahead of the Outcrop.")
		return
	overlay.call("sync_coverage")
	var enemy_key: String = "enemy_%s" % enemy_pose["enemies"][0]["id"]
	var enemy_rim: Dictionary = overlay.get("entries").get(enemy_key, {})
	var xray: bool = enemy_rim.get("on", false)
	var blockers: Array = enemy_rim.get("fill_blockers", [])
	var outcrop_checker: bool = blockers.any(func(blocker: Dictionary) -> bool:
		return blocker.get("tile") == RISE_TILE and blocker.get("coverage_source", {}).get("data", {}).get("kind") == "crag_outcrop")
	print("FEL66 XRAY key=%s active=%s outcrop_checker=%s coverage=%.3f" % [enemy_key, xray, outcrop_checker, float(enemy_rim.get("coverage", 0.0))])
	if (not xray or not outcrop_checker) and not _baseline:
		_fail("The evidence enemy has no active Outcrop x-ray and checker.")
		return
	await _capture("enemy_xray")

	var hero_pose: Dictionary = after.duplicate(true)
	var reveal_tile: Vector2i = RISE_TILE - Vector2i.ONE
	hero_pose["player"]["pos"] = reveal_tile
	_render_pose(hero_pose)
	Hover.move_pointer(_canvas, PARKED_POINTER)
	_board.call("set_tooltips_enabled", false)
	await _settle()
	var reveal: Node = _board.get("_occlusion_reveal")
	reveal.call("set_focus", reveal_tile)
	await create_timer(FOCUS_SETTLE_SECONDS).timeout
	var alpha: Color = _board.call("_occlusion_reveal_tint", "terrain", RISE_TILE, Color.WHITE)
	print("FEL66 REVEAL raw_alpha=%.3f floor=%.2f" % [alpha.a, _board.PROCEDURAL_TERRAIN_REVEAL_FLOOR])
	if alpha.a >= _board.PROCEDURAL_TERRAIN_REVEAL_FLOOR and not _baseline:
		_fail("The foreground Outcrop did not reach the 0.58 reveal floor.")
		return
	if (_board.get("_hover_tile") as Vector2i).x >= 0 or not _canvas.get_embedded_subwindows().is_empty():
		_fail("The hero reveal must have no board hover or tooltip.")
		return
	await _capture("hero_reveal")
	reveal.call("set_focus", Vector2i(-1, -1))

	_render_pose(after)
	_board.call("set_tooltips_enabled", true)
	await _settle()
	await _capture_outcrop_tooltip()

func _rubble_is_visible() -> bool:
	var ground: Node2D = _board.get("_pixel_ground")
	if is_instance_valid(ground):
		return ground.is_visible_in_tree() and GroundField.tile_kind(ground.field.tiles.get(RISE_TILE, 0), GroundField.RUBBLE)
	var layer: Control = _board.get("_scene_render_layers_by_tile").get(RISE_TILE)
	if not is_instance_valid(layer): return false
	# Threat isolation can move the retained Rubble under a slice of this tile.
	return layer.find_children("SurfaceRubble", "Node2D", true, false).any(
		func(rubble: Node2D) -> bool: return rubble.is_visible_in_tree())

func _capture_outcrop_tooltip() -> void:
	var local: Vector2 = _board.call("_tile_center", RISE_TILE)
	var point: Vector2 = _board.get_global_transform_with_canvas() * local
	Hover.move_pointer(_canvas, point)
	await process_frame
	var pointer: Vector2 = _board.get_local_mouse_position()
	var picked: Vector2i = _board.get("_hover_tile")
	var hovered: Control = _canvas.gui_get_hovered_control()
	var on_unit: bool = _board.call("_pointer_on_unit", pointer)
	var detail: Dictionary = _board.call("tile_tooltip_detail", _board.call("_get_tooltip", pointer))
	if hovered != _board or picked != RISE_TILE or on_unit or not str(detail.get("text", "")).begins_with(OUTCROP_TOOLTIP_TITLE + "\n"):
		_fail("Outcrop hover did not resolve at the live pointer (owner=%s tile=%s unit=%s text=%s)." % [
			hovered, picked, on_unit, JSON.stringify(detail.get("text", ""))])
		return
	var error: String = await Hover.capture(_board, point, OUTCROP_TOOLTIP_TITLE, _output.path_join("tooltip.png"))
	if not error.is_empty():
		if _baseline: print("FEL66 BASELINE NOTE: " + error)
		else: _fail(error)
		return
	print("FEL66 TOOLTIP owner=board tile=%s unit=%s embedded=true title=%s" % [picked, on_unit, OUTCROP_TOOLTIP_TITLE])

func _render_pose(state: Dictionary) -> void:
	_scene.set("_combat_state", state)
	_render(state, {})

func _capture(name: String) -> void:
	await _settle()
	if _headless: return
	await RenderingServer.frame_post_draw
	_write_image(name)

func _write_image(name: String) -> void:
	var image: Image = _canvas.get_texture().get_image()
	var path: String = _output.path_join(name + ".png")
	if image == null or image.get_size() != SIZE or image.save_png(path) != OK:
		_fail("Could not save the exact-size image " + name)
		return
	print(path)

func _capture_clips(before: Dictionary, after: Dictionary, destroyed: Dictionary) -> void:
	if DirAccess.make_dir_recursive_absolute(_output.path_join("clip")) != OK:
		_fail("Could not create the clip output directory.")
		return
	await _capture_clip("rise", before, after, "_animate_surface_change")
	if not _failed:
		await _capture_clip("sink", after, destroyed, "_animate_defeats_and_terrain_destruction")

func _capture_clip(label: String, before: Dictionary, after: Dictionary, animation: String) -> void:
	_render_pose(before)
	await _settle()
	var index: int = 0
	for frame: int in CLIP_REST_FRAMES:
		await process_frame
		await _clip_frame(label, index)
		index += 1
	await process_frame
	var complete: Array[bool] = [false]
	_play_clip(animation, before, after, complete)
	var active: int = 0
	while not complete[0] and not _failed and active < CLIP_ACTION_LIMIT_FRAMES:
		await _clip_frame(label, index)
		active += 1
		index += 1
		await process_frame
	if not complete[0] or active == 0:
		_fail("The production %s animation did not finish in the clip frame budget." % label)
		return
	for frame: int in CLIP_REST_FRAMES:
		await _clip_frame(label, index)
		index += 1
		await process_frame
	print("FEL66 CLIP %s fps=%d preroll=%d action=%d postroll=%d total=%d" % [
		label, CLIP_FPS, CLIP_REST_FRAMES, active, CLIP_REST_FRAMES, index])

func _play_clip(animation: String, before: Dictionary, after: Dictionary, complete: Array[bool]) -> void:
	await _scene.call(animation, before, after)
	_scene.set("_combat_state", after)
	complete[0] = true

func _clip_frame(label: String, index: int) -> void:
	await RenderingServer.frame_post_draw
	if not _headless: _write_image("clip/%s_%04d" % [label, index])

func _settle() -> void:
	for index: int in SETTLE_FRAMES:
		await process_frame

func _measure(after: Dictionary, destroyed: Dictionary, events: Array, destruction: Dictionary) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	var samples: Dictionary = {"rise_us": [], "sink_us": [], "submit_us": []}
	for cycle: int in (PERF_WARMUP_CYCLES + PERF_SAMPLE_CYCLES):
		for phase: String in ["rise", "sink"]:
			for frame: int in PERF_PHASE_FRAMES:
				var progress: float = float(frame) / float(PERF_PHASE_FRAMES - 1)
				var presentation: Dictionary = _sample_rise(progress, events, str(destruction["id"])) if phase == "rise" else _sample_sink(progress, destruction)
				var started: int = Time.get_ticks_usec()
				_render(after if phase == "rise" else destroyed, presentation)
				var submitted: int = Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
				if cycle >= PERF_WARMUP_CYCLES:
					samples[phase + "_us"].append(Time.get_ticks_usec() - started)
					samples["submit_us"].append(submitted - started)
				await process_frame
	var receipt := FileAccess.open(_output.path_join("perf.json"), FileAccess.WRITE)
	if receipt == null:
		_fail("Could not save perf.json.")
		return
	receipt.store_string(JSON.stringify({"samples": samples, "size": [SIZE.x, SIZE.y], "ui_scale": 1.0,
		"engine": Engine.get_version_info()["string"], "renderer": RenderingServer.get_current_rendering_driver_name()}, "  "))
	receipt.close()
	print("FEL66 PERF samples=%d" % (PERF_SAMPLE_CYCLES * PERF_PHASE_FRAMES * 2))

func _fail(message: String) -> void:
	if not _failed:
		_failed = true
		push_error("TEST RESULT: FAIL " + message)
		_shutdown.call_deferred()

func _shutdown() -> void:
	if is_instance_valid(_scene):
		_canvas.queue_free()
		await _settle()
	quit(1 if _failed else 0)
