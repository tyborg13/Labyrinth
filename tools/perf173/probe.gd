extends SceneTree
## Runs two real Fire fights through Continue, Begin and Pass. Saves, telemetry
## and fixtures live in the runner's private user directory.
const Trace = preload("res://tools/perf173/trace.gd")
const CaptureClock = preload("res://tools/perf173/capture_clock.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Ground = preload("res://scripts/board_surface_rules.gd")
const Cel = preload("res://scripts/cel_look.gd")
const ViewportCheck = preload("res://tools/hitch_census/viewport.gd")
const Clock = preload("res://scripts/presentation_clock.gd")
const Bursts = preload("res://scripts/tile_burst_fx.gd")
const SIZE := Vector2i(1920, 1080)
const UI_SCALE := 1.0
const READY_MS := 60000
const SETTLE_FRAMES := 16
const TITLE_IDLE_MS := 1400
const TIMING_FPS := 60
const CAPTURE_FRAMES := 6

var _output: String
var _capture: bool
var _capture_dry: bool
var _capture_count: int
var _capture_frames: Array[Dictionary]
var _reduced: bool
var _entry_only: bool
var _native: bool
var _trace: Trace
var _fixture: RefCounted
var _host: Control
var _images: Array[Image]
var _failure: String
var _first_session_frames: bool
var _first_frames: Dictionary

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--output="): _output = arg.trim_prefix("--output=")
		elif arg == "--capture": _capture = true
		elif arg == "--capture-dry-run": _capture_dry = true
		elif arg == "--reduced-motion": _reduced = true
		elif arg == "--room-entry": _entry_only = true
		elif arg == "--first-session-frames": _first_session_frames = true
		else:
			_reject("Unknown argument " + arg)
			return
	_native = DisplayServer.get_name() != "headless"
	if not _output.is_absolute_path() or FileAccess.file_exists(_output.path_join("receipt.json")):
		_reject("Specify a fresh absolute --output directory")
		return
	if (_capture and not _native) or (_capture_dry and _native) or Cel.mode != "all" or Cel._files.is_empty():
		_reject("Capture needs a native renderer and all runs require the installed cel look")
		return
	if DirAccess.make_dir_recursive_absolute(_output) != OK:
		_reject("Could not create " + _output)
		return
	Store.set_storage_path("user://perf173-profile.json")
	Store.set_run_storage_path("user://perf173-run.save")
	Settings.set_storage_path("user://perf173-settings.json")
	Analytics.set_storage_dir("user://perf173-analytics")
	var settings: Dictionary = Settings.default_settings()
	settings.merge({"ui_scale": UI_SCALE, "display_mode": "windowed", "reduced_motion": _reduced}, true)
	if not Settings.save_settings(settings):
		_reject("Could not write isolated settings")
		return
	_configure_window()
	OS.low_processor_usage_mode = false
	OS.low_processor_usage_mode_sleep_usec = 0
	Engine.max_fps = TIMING_FPS
	_trace = Trace.new()
	root.add_child(_trace)
	if _native:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else:
		# Production Pass waits for post-draw even with the dummy renderer.
		process_frame.connect(_headless_post_draw)
		if not _entry_only: Clock.use_headless_fixed_fps(TIMING_FPS)
	await _boundary()
	var viewport: Dictionary = ViewportCheck.capture(root)
	var validation: Dictionary = ViewportCheck.validate(viewport, SIZE, UI_SCALE)
	if not str(validation.failure).is_empty():
		_reject(validation.failure)
		return
	_fixture = load("res://tools/perf173/fixture.gd").new()
	if _first_session_frames:
		root.get_node("CursorFeedback").set_glyph_visibility_suppressed("perf174-first-frames", true)
		var previous_demo: String = OS.get_environment("LABYRINTH_DEMO")
		OS.set_environment("LABYRINTH_DEMO", "1")
		var opening_captured: bool = await _first_run_frames()
		OS.set_environment("LABYRINTH_DEMO", previous_demo)
		if not opening_captured:
			_reject("Seed 7 did not reach all opening combat capture cues. Recorded " + str(_first_frames.keys()))
			return
	var trials: Dictionary = {}
	var cold: Dictionary = await _fight(false)
	if not _failure.is_empty() or cold.is_empty():
		_reject(_failure if not _failure.is_empty() else "Cold fight produced no receipt")
		return
	trials["cold"] = cold
	if not _entry_only and not _capture and not _capture_dry:
		await _close_scene()
		var warm: Dictionary = await _fight(true)
		if not _failure.is_empty() or warm.is_empty():
			_reject(_failure if not _failure.is_empty() else "Warm fight produced no receipt")
			return
		trials["warm"] = warm
	var report := FileAccess.open(_output.path_join("receipt.json"), FileAccess.WRITE)
	if report == null:
		_reject("Could not write receipt")
		return
	report.store_string(JSON.stringify({
		"trials": trials, "viewport": viewport, "native": _native, "reduced_motion": _reduced,
		"godot": Engine.get_version_info().string, "renderer": RenderingServer.get_current_rendering_driver_name(),
		"gpu": RenderingServer.get_video_adapter_name(), "cpu": OS.get_processor_name(),
		"cel_look": Cel.mode, "user_dir": ProjectSettings.globalize_path("user://"),
		"trial_source": "two different authored depth-1 fights, staged from checkpoints in one process",
		"capture": _capture, "capture_samples": _capture_count, "capture_frames": _capture_frames,
		"first_frames": _first_frames,
		"first_room_loading": {"phases": CaptureClock.first_room_load_phases,
			"extra_usec": CaptureClock.first_room_extra_usec,
			"begin_to_reveal_usec": CaptureClock.first_room_load_finished_usec - CaptureClock.first_room_load_started_usec},
		"metal_bundle": OS.get_environment("PERF173_METAL_BUNDLE"), "revision": OS.get_environment("PERF173_REVISION"),
		"project": OS.get_environment("PERF173_PROJECT"),
	}, "\t"))
	report.close()
	print("PERF173 %s: PASS (%d fight%s%s)" % [
		"CAPTURE" if _capture else "CAPTURE DRY RUN" if _capture_dry else "ROOM ENTRY" if _entry_only else "NATIVE" if _native else "HEADLESS DRY RUN",
		trials.size(), "s" if trials.size() > 1 else "", ", renderer unavailable" if not _native else "",
	])
	await _close_scene()
	Clock.release_shutdown_callables()
	quit()

func _first_run_frames() -> bool:
	const Guide = preload("res://scripts/contextual_combat_tutorial.gd")
	const FIRST_ROOM_SEED: int = 7
	const FIRST_DEMO_FIGHT := Vector2i(1, 1)
	var profile: Dictionary = Guide.complete_tutorial(Store.default_data())
	if not Store.save_data(profile): return false
	seed(FIRST_ROOM_SEED)
	root.set_meta("labyrinth_performance_probe_seed", FIRST_ROOM_SEED)
	if change_scene_to_file("res://scenes/startup.tscn") != OK: return false
	var until: int = Time.get_ticks_msec() + READY_MS
	var gate = preload("res://tools/hitch_census/demo/gate.gd")
	while not gate.ready(current_scene) and Time.get_ticks_msec() < until: await _boundary()
	if not gate.ready(current_scene): return false
	var menu: Node = current_scene
	var start: BaseButton = menu.get("start_button")
	if not _available(start): return false
	await _hover(start)
	CaptureClock.begin(menu)
	CaptureClock.staging_first_room = true
	if _capture_dry: root.set_meta("labyrinth_canvas_cover_exhausted", true)
	root.set_meta("perf174_capture_first_room", true)
	_click(start)
	while Time.get_ticks_msec() < until:
		await _boundary()
		var scene: Node = current_scene
		if is_instance_valid(scene) and scene.has_method("initial_presentation_is_ready") \
				and scene.initial_presentation_is_ready() and scene.board_view.is_visible_in_tree() \
				and not root.has_meta("perf174_capture_first_room"):
			if str(scene._run_state.get("mode")) != "room": return false
			_host = scene
			break
	var first_room_ok: bool = is_instance_valid(_host) and _capture_first_frame("first-room")
	CaptureClock.staging_first_room = false
	if _capture_dry: root.remove_meta("labyrinth_canvas_cover_exhausted")
	if not first_room_ok: return false
	if not await _capture_seed_fight(FIRST_DEMO_FIGHT): return false
	await _close_scene()
	root.remove_meta("labyrinth_performance_probe_seed")
	return true

func _capture_seed_fight(room: Vector2i) -> bool:
	var until: int = Time.get_ticks_msec() + READY_MS
	var gate = preload("res://tools/hitch_census/demo/gate.gd")
	while not gate.ready(_host) and Time.get_ticks_msec() < until: await _boundary()
	if is_instance_valid(_host.get("_large_map_scrim")) and _host._large_map_scrim.visible:
		_host.call("_close_large_map")
		await _boundary()
	CaptureClock.begin(_host)
	_host.call("_on_map_view_room_selected", room)
	var begin: BaseButton
	while Time.get_ticks_msec() < until:
		await _boundary()
		begin = _host.find_child("PreBattleStartButton", true, false)
		if _available(begin): break
	if not _available(begin) or not _capture_first_frame("first-pre-battle"): return false
	await _hover(begin)
	CaptureClock.begin(_host)
	_click(begin)
	while Time.get_ticks_msec() < until:
		await _boundary()
		if _visible_combat():
			if not _hover_first_begin_help(): return false
			if not _capture_first_frame("first-begin"): return false
			break
	if not _first_frames.has("first-begin"): return false
	root.set_meta("perf174_capture_enemy_attack", true)
	while Time.get_ticks_msec() < until:
		await _boundary()
		if root.has_meta("perf174_enemy_attack_tick"):
			root.remove_meta("perf174_capture_enemy_attack")
			root.remove_meta("perf174_enemy_attack_tick")
			return _capture_first_frame("first-enemy-attack")
		if _player_ready():
			var pass_button: BaseButton = _host.call("_selected_card_forecast_chip")
			if _available(pass_button):
				await _hover(pass_button)
				CaptureClock.begin(_host)
				_click(pass_button)
	return false

func _hover_first_begin_help() -> bool:
	# Re-hit the revealed HUD before recording the native cursor. The old
	# button's stationary pointer otherwise retains a platform cursor until
	# Godot processes its deferred hover refresh.
	for node: Node in _host.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree() or control.mouse_default_cursor_shape != Control.CURSOR_HELP \
				or control.mouse_filter == Control.MOUSE_FILTER_IGNORE: continue
		var motion := InputEventMouseMotion.new()
		motion.position = control.get_global_rect().get_center()
		root.push_input(motion, true)
		var hovered := root.gui_get_hovered_control()
		if hovered == null or (hovered != control and not control.is_ancestor_of(hovered)): continue
		var context: Dictionary = root.get_node("CursorFeedback").context_for_control(hovered, motion.position)
		if context["shape"] != Control.CURSOR_HELP: continue
		var native_shape := Input.get_current_cursor_shape()
		print("PERF174C FIRST-BEGIN HOVER: owner=%s resolved_shape=%d native_shape=%d" % [control.name, context["shape"], native_shape])
		return not _native or native_shape == Control.CURSOR_HELP
	return false

func _capture_first_frame(label: String) -> bool:
	var cursor: Node = root.get_node("CursorFeedback")
	var state: Dictionary = {"mouse_mode": Input.get_mouse_mode(), "cursor_shape": Input.get_current_cursor_shape(),
		"glyph_visible": cursor.glyph_for_test().is_visible_in_tree()}
	print("PERF174 FIRST FRAME CURSOR: %s %s" % [label, JSON.stringify(state)])
	_first_frames[label] = {"frame": Engine.get_process_frames(), "tick": CaptureClock.tick(), "cursor": state}
	if not _capture: return true
	RenderingServer.force_sync()
	var image: Image = root.get_texture().get_image()
	if image == null or image.get_size() != SIZE: return false
	image.convert(Image.FORMAT_RGBA8)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(image.get_data())
	_first_frames[label]["rgba_sha256"] = hash.finish().hex_encode()
	var path: String = _output.path_join(label + ".png")
	if image.save_png(path) != OK: return false
	print(path)
	return true

func _fight(warm: bool) -> Dictionary:
	var name: String = "warm" if warm else "cold"
	var fixture: Dictionary = _fixture.make(warm)
	if fixture.is_empty(): return _fail("No authored Fire room with a three-tile Crawler trap")
	var state: Dictionary = fixture.preview
	seed(int(state["seed"]))
	if not Store.save_data(state["progression"]) or not Store.save_run_state(state):
		return _fail("Could not stage the isolated checkpoint")
	var menu: Control = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	_configure_window()
	_trace.start(name + "-title")
	var title_started: int = Time.get_ticks_usec()
	if not _capture and not _capture_dry:
		while Time.get_ticks_usec() - title_started < TITLE_IDLE_MS * 1000:
			await _boundary()
	else:
		await _settle()
	var title: Dictionary = _record(name + "-title", title_started)
	var resume: BaseButton = menu.find_child("ContinueButton", true, false)
	if not _available(resume): return _fail("Continue button unavailable")
	await _hover(resume)
	_trace.start(name + "-continue")
	var started: int = Time.get_ticks_usec()
	_click(resume)
	var until: int = Time.get_ticks_msec() + READY_MS
	while Time.get_ticks_msec() < until:
		await _boundary()
		if is_instance_valid(current_scene) and current_scene.has_method("initial_presentation_is_ready"):
			_host = current_scene
			if _host.initial_presentation_is_ready() and _host._pre_battle_scrim.visible and root.get_node_or_null("MenuRunTransition") == null:
				break
	if Time.get_ticks_msec() >= until: return _fail("Continue did not reveal the Fire dossier")
	var cover: Dictionary = _record(name + "-continue", started)
	_configure_window()
	var begin: BaseButton = _host.find_child("PreBattleStartButton", true, false)
	if not _available(begin): return _fail("Begin button unavailable")
	await _settle()
	await _hover(begin)
	_trace.start(name + "-begin")
	started = Time.get_ticks_usec()
	_click(begin)
	until = Time.get_ticks_msec() + READY_MS
	var visible_combat: bool = false
	while Time.get_ticks_msec() < until:
		await _boundary()
		visible_combat = _visible_combat()
		if visible_combat: break
	if not visible_combat: return _fail("Begin did not reveal combat")
	var entry: Dictionary = _record(name + "-begin", started)
	var result: Dictionary = {"room": str(fixture.room), "seed": state.seed, "encounter": fixture.encounter,
		"title": title, "cover": cover, "entry": entry, "preparation_spans": _preparation_spans(), "warmed_canvas_recipes": root.get_meta(&"labyrinth_warmed_canvas_pipelines", {}).keys()}
	if _entry_only: return result
	until = Time.get_ticks_msec() + READY_MS
	while not _player_ready() and Time.get_ticks_msec() < until:
		await _boundary()
	if not _player_ready(): return _fail("Opening did not hand input to the player")
	var stage: Dictionary = _fixture.plan(_host._combat_state)
	if stage.is_empty() or stage.trap != fixture.stage.trap:
		return _fail("Live opening does not match the Crawler fixture")
	if not (_host._combat_state.get("surfaces", {}) as Dictionary).is_empty():
		return _fail("Ground was present before staging the trap")
	_host._combat_state = stage.state
	_host._run_state["combat_state"] = stage.state
	_host.call("_refresh_ui")
	await _settle()
	result["pass"] = await _pass(name, stage)
	return result

func _pass(name: String, stage: Dictionary) -> Dictionary:
	var button: BaseButton = _host.call("_selected_card_forecast_chip")
	if not _available(button): return _fail("Pass button unavailable")
	await _hover(button)
	if _capture or _capture_dry: CaptureClock.begin(_host)
	_trace.start(name + "-pass")
	var started: int = Time.get_ticks_usec()
	_click(button)
	if not _host._animation_lock: return _fail("Pass click did not reach the live input handler")
	var until: int = Time.get_ticks_msec() + READY_MS
	var witnessed: bool = false
	var ground_with_burst: bool = false
	var first_fire_frame: int = -1
	var first_burst_frame: int = -1
	var last_burst_frame: int = -1
	var player_start_frame: int = -1
	var before_turn: int = int(stage.state.get("turn", 0))
	var burst_receipt: Dictionary = {}
	while Time.get_ticks_msec() < until:
		await _boundary()
		if first_fire_frame < 0 and not (_host.board_view.get_node("PixelGround").field.tiles as Dictionary).is_empty():
			first_fire_frame = Engine.get_process_frames()
		if player_start_frame < 0 and int(_host._combat_state.get("turn", 0)) > before_turn:
			player_start_frame = Engine.get_process_frames()
		if _witness(stage):
			witnessed = true
			var burst: bool = _fire_burst_visible(stage.trap, burst_receipt)
			ground_with_burst = ground_with_burst or burst
			if burst:
				last_burst_frame = Engine.get_process_frames()
				if first_burst_frame < 0: first_burst_frame = last_burst_frame
			if _first_session_frames and burst and not _first_frames.has("first-fire-trap"):
				if not _capture_first_frame("first-fire-trap"): return _fail("Could not save the first Fire trap frame")
			if not _first_session_frames and (_capture or _capture_dry) and _capture_count < CAPTURE_FRAMES and burst:
				var tick: int = CaptureClock.tick()
				if _capture_frames.is_empty() or tick >= int(_capture_frames.back()["tick"]) + CaptureClock.STRIDE:
					var fire_tick: int = _host.board_view.get_node("PixelGround").sheet.tick
					_capture_frames.append({"tick": tick, "visual_ms": CaptureClock.visual_msec(0),
						"fire_tick": fire_tick, "burst": burst_receipt.duplicate(true)})
					_capture_count += 1
					if _capture:
						RenderingServer.force_sync()
						var image: Image = root.get_texture().get_image()
						if image != null: _images.append(image.duplicate())
		if _player_ready(): break
	var result: Dictionary = _record(name + "-pass", started, first_fire_frame, last_burst_frame)
	if not _player_ready() or player_start_frame < 0: return _fail("Pass did not reach the next player turn")
	if not witnessed or not ground_with_burst:
		return _fail("%s Pass missed the Fire contact or burst (ground=%s, overlap=%s, stamps=%s)" % [name, witnessed, ground_with_burst, str(burst_receipt)])
	var final: Dictionary = _host._combat_state
	if not (final.get("traps", []) as Array).is_empty():
		return _fail("Staged trap is still armed after Pass")
	result.merge({"trap": str(stage.trap), "wake": str(stage.tiles), "enemy_id": stage.enemy_id, "ground_and_burst": true, "first_fire_frame": first_fire_frame, "first_crawler_burst_frame": first_burst_frame, "player_start_frame": player_start_frame})
	if _first_session_frames and _first_frames.size() != 5:
		return _fail("Missing first-frame witness: " + str(_first_frames.keys()))
	if not _first_session_frames and (_capture or _capture_dry) and _capture_count != CAPTURE_FRAMES:
		return _fail("Fire capture window has only %d of %d requested samples" % [_capture_count, CAPTURE_FRAMES])
	if _capture and not _first_session_frames and not _save_images():
		return _fail("Could not save %d full-size Fire frames" % CAPTURE_FRAMES)
	if _capture or _capture_dry:
		print("PERF173 CAPTURE SAMPLES: %s" % JSON.stringify(_capture_frames))
	print("PERF173 %s TRAP: tiles=%s crawler=%d burst=seen next_player_turn=seen" % [name, str(stage.tiles), stage.enemy_id])
	return result

func _witness(stage: Dictionary) -> bool:
	var board: Control = _host.board_view
	var pixel: Node = board.get_node("PixelGround")
	if pixel.field.tiles.size() != 3:
		return false
	for tile: Vector2i in stage.tiles:
		if not Ground.has_surface(board.combat_state, tile, "fire"): return false
	var center: Vector2i = stage.trap
	var occupant: Dictionary = pixel.depth.occupied_tiles.get(center, {})
	return str(occupant.get("key", "")) == "enemy_%d" % stage.enemy_id \
		and pixel.sheet.stamps.has(Vector3i(center.x, center.y, 0)) \
		and pixel.sheet.stamps.has(Vector3i(center.x, center.y, 1))

func _fire_burst_visible(center: Vector2i, receipt: Dictionary) -> bool:
	var rows: Dictionary = Bursts.metadata()["rows"]
	var fire: String = Bursts.for_trap("fire")
	for stamp: Node2D in _host.board_view._tile_bursts._stamps:
		if stamp.tile != center:
			continue
		receipt[str(stamp.sample.y)] = [stamp.visible, stamp.is_visible_in_tree(), stamp.sample.x]
		if not stamp.is_visible_in_tree() or stamp.sample.x < 0:
			continue
		var suffix: String = "_front" if stamp.front else "_rear"
		if stamp.sample.y == int(rows[fire + "_hit" + suffix]) or stamp.sample.y == int(rows[fire + "_floor" + suffix]):
			return true
	return false

func _save_images() -> bool:
	if _images.size() != CAPTURE_FRAMES: return false
	var pixels: Dictionary = {}
	for i: int in _images.size():
		var image: Image = _images[i]
		var path: String = _output.path_join("fire-%02d.png" % i)
		if image == null or image.get_size() != SIZE: return false
		var hash := HashingContext.new()
		hash.start(HashingContext.HASH_SHA256)
		hash.update(image.get_data())
		var digest: String = hash.finish().hex_encode()
		if pixels.has(digest):
			printerr("PERF173 duplicate rendered frame at capture %d" % i)
			return false
		pixels[digest] = true
		if image.save_png(path) != OK: return false
		print(path)
	return true

func _record(label: String, started: int, beat_start: int = -1, beat_end: int = -1) -> Dictionary:
	var elapsed: int = Time.get_ticks_usec() - started
	var frames: Array[Dictionary] = _trace.finish()
	var data: Dictionary = Trace.summarize(frames)
	data["elapsed_us"] = elapsed
	data["new_shader_cache_files"] = _trace.new_shader_cache_files
	print("PERF173 %s WORK: %s" % [label, JSON.stringify({
		"canvas_pipelines": data.canvas_pipelines, "texture_delta_frames": data.texture_delta_frames,
		"unknown_texture_delta_frames": data.unknown_texture_delta_frames,
		"texture_submissions": data.texture_submission_count, "texture_allocations": data.texture_allocation_count,
		"new_shader_cache_files": data.new_shader_cache_files,
		"window_focused": data.window_focused, "longest_by_visibility_us": data.longest_by_visibility_us,
	})])
	if beat_start >= 0 and beat_end >= beat_start:
		var beat: Array[Dictionary]
		for row: Dictionary in frames:
			if int(row.frame) >= beat_start and int(row.frame) <= beat_end:
				beat.append(row)
		data["trap_beat"] = Trace.summarize(beat)
	var file := FileAccess.open(_output.path_join(label + ".jsonl"), FileAccess.WRITE)
	if file == null:
		_failure = "Could not write " + label
	else:
		for frame: Dictionary in frames:
			file.store_line(JSON.stringify(frame))
		file.close()
	print("PERF173 %s: elapsed_us=%d longest_us=%d frames=%d" % [label, elapsed, data.longest_us, data.frames])
	if label.ends_with("-pass"):
		if data.has("trap_beat"):
			print("PERF173 %s TRAP BEAT: longest_us=%d frames=%d" % [label, data.trap_beat.longest_us, data.trap_beat.frames])
		for frame: Dictionary in data.top: print("PERF173 TOP " + label + " " + JSON.stringify(frame))
		print("PERF173 SPANS " + label + " " + JSON.stringify(data.spans))
	return data

func _preparation_spans() -> Dictionary:
	var recorded: Dictionary = root.get_meta("perf173_preparation_spans", {})
	return recorded.duplicate()

func _configure_window() -> void:
	root.mode = Window.MODE_WINDOWED
	root.content_scale_size = SIZE
	root.content_scale_factor = UI_SCALE
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	if _native: root.size = SIZE

func _visible_combat() -> bool:
	return _host._run_state.get("mode") == "combat" and not _host._pre_battle_scrim.visible and _host._room_entry.phase.is_empty()

func _player_ready() -> bool:
	return not _host._animation_lock and _fixture.game.is_player_turn(_host._combat_state)

func _available(button: BaseButton) -> bool:
	return is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled

func _hover(button: BaseButton) -> void:
	var event := InputEventMouseMotion.new()
	event.position = button.get_global_rect().get_center()
	root.push_input(event, true)
	await _boundary()

func _click(button: BaseButton) -> void:
	var point: Vector2 = button.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = pressed
		root.push_input(event, true)

func _headless_post_draw() -> void:
	RenderingServer.frame_post_draw.emit()

func _boundary() -> void:
	if _native:
		# Pair every capture with a new simulation step and its completed draw.
		if _capture: await process_frame
		await RenderingServer.frame_post_draw
	else:
		await process_frame

func _settle() -> void:
	for i: int in SETTLE_FRAMES: await _boundary()

func _close_scene() -> void:
	if is_instance_valid(current_scene):
		current_scene.queue_free()
	_host = null
	await process_frame
	await process_frame

func _fail(message: String) -> Dictionary:
	_failure = message
	return {}

func _reject(message: String) -> void:
	printerr("PERF173 FAIL: " + message)
	quit(1)
