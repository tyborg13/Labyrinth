extends "res://tools/fel18/fixture_hand.gd"

const Observe = preload("res://tools/fel18/observe.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Gestures = preload("res://tools/fel18/gestures.gd")
const Clock = preload("res://scripts/presentation_clock.gd")
const RUN_SCENE := "res://scenes/run_scene.tscn"
const NO_POINTER := Vector2(12, 540)
const READY_LIMIT := 360
const SETTLE_FRAMES := 48
const EVIDENCE_LEAD := 3

const MOVIE_STRIP_FRAMES := 6

var _dry: bool
var _movie: bool
var _movie_last_slot: int = -1
var _movie_frames: int = 0
var _movie_strip_frames: int = 0
var _movie_crop := Rect2()
var _replay_root: String
var _motion_points: Array[Array]
var _replay_points: Array
var _replay_cursor: int = 0
var _perf: bool
var _output: String
var _viewport: SubViewport
var _preview: TextureRect
var _scene: Node
var _pointer := NO_POINTER
var _left_down := false
var _case: Dictionary
var _frames: Array[Dictionary]
var _events: Array[Dictionary]
var _issues: Array[String]
var _subcase: String
var _sweep: String
var _case_path: String
var _rest_next := false
var _input_next := false
var _failure := false
var _fight_staging: Dictionary
var _run_scene: PackedScene
var _work_path: String


func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	_dry = OS.get_environment("FEL18_DRY_RUN") == "1"
	_output = OS.get_environment("FEL18_CAPTURE_DIR")
	_movie = OS.get_environment("FEL18_MOVIE") == "1"
	_replay_root = OS.get_environment("FEL18_REPLAY_DIR")
	_perf = OS.get_environment("FEL18_PERF") == "1"
	if _dry:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit.call_deferred())
	call_deferred("_run")


func _run() -> void:
	if _dry != (DisplayServer.get_name() == "headless") or not DirAccess.dir_exists_absolute(_output):
		_abort("use native.sh to select the renderer and allocate the output")
		return
	if not _dry and (Engine.get_write_movie_path().is_empty() or Clock._read_movie_fps() != Plan.FPS):
		_abort("native capture requires the fixed 60 Hz MovieWriter clock")
		return
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["reduced_motion"] = OS.get_environment("FEL18_REDUCED_MOTION") == "1"
	Settings.set_storage_path("user://fel18_settings.json")
	if not Settings.save_settings(settings):
		_abort("could not store the isolated UI settings")
		return
	var plan: Array[Dictionary] = Plan.matrix()
	if not _json(_output.path_join("plan.json"), plan): return
	var fight: String = OS.get_environment("FEL18_FIGHT")
	var hand_size: int = int(OS.get_environment("FEL18_HAND_SIZE"))
	if _dry and fight.is_empty():
		fight = Plan.DRY_FIGHT
		hand_size = Plan.DRY_SIZE
	if not Plan.FIXTURES.has(fight) or not Plan.HAND_SIZES.has(hand_size):
		_abort("invalid fight or hand size")
		return
	if not _dry:
		root.mode = Window.MODE_WINDOWED
		root.content_scale_size = Plan.SIZE
		root.size = Plan.SIZE
	_run_scene = load(RUN_SCENE)
	_work_path = ProjectSettings.globalize_path("user://fel18_checkpoint")
	_fight_staging = stage_fight(fight, hand_size, _work_path.path_join("prepared"))
	if _fight_staging.is_empty() or not _json(_output.path_join("hand.json"), _fight_staging):
		_abort("could not stage the requested hand from the fixture deck")
		return
	print("FEL18 HAND %s/%d %s" % [fight, hand_size, _fight_staging["override"]])
	var gestures := Gestures.new(self)
	if await _run_special():
		await _close_scene()
		quit(1 if _failure else 0)
		return
	if _movie:
		_case = {"fight": fight, "size": hand_size, "interaction": "movie"}
		await gestures.perform("movie")
		if _failure: return
		if not _issues.is_empty() or _movie_strip_frames != MOVIE_STRIP_FRAMES:
			_abort("movie gesture or six-frame hand-off witness incomplete")
			return
		if not _json(_output.path_join("movie.json"), {"frames": _movie_frames,
				"crop": [_movie_crop.position.x, _movie_crop.position.y, _movie_crop.size.x, _movie_crop.size.y]}):
			return
		print("FEL24 MOVIE PASS frames=%d strip=%d" % [_movie_frames, _movie_strip_frames])
		quit()
		return
	var completed := 0
	var interactions: PackedStringArray = OS.get_environment("FEL18_INTERACTIONS").split(",", false)
	for entry: Dictionary in plan:
		if _failure: return
		if entry["fight"] != fight or entry["size"] != hand_size: continue
		if not interactions.is_empty() and entry["interaction"] not in interactions: continue
		_case = entry
		_case_path = _output.path_join(entry["interaction"])
		if DirAccess.make_dir_recursive_absolute(_case_path.path_join("frames")) != OK:
			_abort("cannot create " + _case_path)
			return
		_frames.clear()
		_motion_points.clear()
		_replay_cursor = 0
		if not _replay_root.is_empty():
			var replay: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
				_replay_root.path_join(entry["interaction"]).path_join("trace.json")))
			_replay_points = replay["motion_points"]
		_events.clear()
		_issues.clear()
		_sweep = ""
		await gestures.perform(entry["interaction"])
		if not _failure: await tick(EVIDENCE_LEAD)
		if _failure: return
		if not _replay_root.is_empty() and _replay_cursor != _replay_points.size():
			_abort("pointer replay ended before its last motion")
			return
		if _frames.is_empty() or not _json(_case_path.path_join("trace.json"),
				{"case": _case, "frames": _frames, "events": _events, "issues": _issues, "motion_points": _motion_points}):
			_abort("no sampled frames for " + entry["interaction"])
			return
		if _perf:
			var phase: Dictionary = _scene.runtime_performance_instrumentation_snapshot().get("hand_hover_tween_setup", {})
			var hand: Control = _scene.get("hand_box")
			var metrics: Dictionary = {"tween": phase["total_usec"], "tween_calls": phase["count"],
				"layout": hand.get("_fel24_layout_usec"), "layout_calls": hand.get("_fel24_layout_calls"),
				"frames": _frames.size()}
			if not _json(_output.path_join("perf.json"), metrics): return
		print("FEL18 CASE %s/%d %s frames=%d events=%d issues=%d" %
			[fight, hand_size, entry["interaction"], _frames.size(), _events.size(), _issues.size()])
		completed += 1
	await _close_scene()
	if _dry:
		print("FEL18 DRY PASS cases=%d" % plan.size())
	else:
		print("FEL18 NATIVE PASS fight=%s hand=%d cases=%d" % [fight, hand_size, completed])
	quit()


func _run_special() -> bool:
	return false


func begin(subcase: String) -> bool:
	var router: Node = root.get_node("InputRouter")
	router.set_forced_state_for_test("pointer", "steam_deck")
	await _close_scene()
	_subcase = subcase
	var working: String = _work_path.path_join("live-" + _case["interaction"] + "-" + subcase)
	if not Checkpoint.stage(_work_path.path_join("prepared"), working):
		return _abort("cannot restore prepared checkpoint")
	_viewport = SubViewport.new()
	_viewport.size = Plan.SIZE
	_viewport.msaa_2d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.gui_embed_subwindows = true
	root.add_child(_viewport)
	if not _dry:
		_preview = TextureRect.new()
		_preview.texture = _viewport.get_texture()
		_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(_preview)
		_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport.notify_mouse_entered()
	_left_down = false
	_pointer = NO_POINTER
	root.set_meta("labyrinth_resume_saved_run", true)
	_scene = _run_scene.instantiate()
	_viewport.add_child(_scene)
	point(NO_POINTER)
	for index: int in range(READY_LIMIT):
		await RenderingServer.frame_post_draw
		if _ready(): break
	if not _ready(): return _abort("production Continue did not reach combat input")
	for index: int in range(SETTLE_FRAMES): await RenderingServer.frame_post_draw
	var differences: Dictionary = Checkpoint.compare(_scene, _fight_staging["source"])
	if not _fight_staging["override"].is_empty(): differences.erase("hand")
	var actual: Dictionary = Checkpoint.snapshot(_scene)
	if not differences.is_empty() or actual["hand"][0] != _fight_staging["hand"]:
		return _abort("Continue witness mismatch: %s" % [differences.keys()])
	if _perf:
		_scene.set_runtime_performance_instrumentation_enabled(true)
		_scene.get("hand_box").set("_fel24_layout_usec", 0)
		_scene.get("hand_box").set("_fel24_layout_calls", 0)
	_rest_next = true
	return true


func _close_scene() -> void:
	if not is_instance_valid(_viewport): return
	if is_instance_valid(_preview): _preview.queue_free()
	_viewport.queue_free()
	await process_frame


func _ready() -> bool:
	var state: Dictionary = _scene.get("_combat_state")
	var hand: Control = _scene.get("hand_box")
	var centering: Tween = _scene.get("_board_centering_tween")
	return (_scene.has_installed_run() and _scene.initial_presentation_is_ready()
		and not _scene.get("_animation_lock") and not _scene.get("_dialogue_active")
		and (centering == null or not centering.is_running())
		and hand.get_child_count() == _case["size"]
		and not state.is_empty() and _scene.get("_combat_engine").is_player_turn(state))


func rest() -> void:
	_rest_next = true


func tick(count: int = 1) -> void:
	for index: int in range(count):
		if _failure: return
		# Renderer callbacks can mutate the next pose after submission. Read the
		# scene before drawing and take its pixels after the same draw.
		if _dry: await RenderingServer.frame_post_draw
		else: await RenderingServer.frame_pre_draw
		if _movie:
			await _movie_sample()
			continue
		var frame: Dictionary = Observe.frame(_scene, _pointer, _rest_next)
		frame.merge({"frame": _frames.size(), "segment": _subcase, "sweep": _sweep, "rest": _rest_next, "input": _input_next})
		_frames.append(frame)
		_rest_next = false
		_input_next = false
		if not _dry:
			await RenderingServer.frame_post_draw
			var image: Image = _viewport.get_texture().get_image()
			if image == null or image.get_size() != Plan.SIZE:
				_abort("renderer did not return a 1920x1080 frame")
				return
			if image.save_png(_case_path.path_join("frames/%06d.png" % frame["frame"])) != OK:
				_abort("could not save renderer frame")
				return
			if frame["frame"] == 0:
				var path: String = _output.path_join(_case["interaction"] + "-proof.png")
				if image.save_png(path) != OK:
					_abort("could not save proof image")
					return
				print(path)


func _movie_sample() -> void:
	var index: int = _scene.get("_hovered_card_index")
	var first_handoff: bool = _movie_last_slot >= 0 and index >= 0 and index != _movie_last_slot
	if index >= 0:
		_movie_last_slot = index
	var strip_frame: bool = first_handoff or _movie_strip_frames > 0
	strip_frame = strip_frame and _movie_strip_frames < MOVIE_STRIP_FRAMES
	if strip_frame:
		var hand: Control = _scene.get("hand_box")
		for slot_index: int in range(hand.get_child_count()):
			var card: Control = _scene.call("_hand_card_control", slot_index)
			var bounds: Rect2 = card.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, card.size)
			_movie_crop = _movie_crop.merge(bounds) if _movie_crop.has_area() else bounds
	var witness: bool = _movie_frames == 0
	_movie_frames += 1
	if not _dry:
		await RenderingServer.frame_post_draw
		if strip_frame or witness:
			var name: String = "movie-hand.png" if witness else "movie-%02d.png" % (_movie_strip_frames + 1)
			var path: String = _output.path_join(name)
			var image: Image = _viewport.get_texture().get_image()
			if image == null or image.get_size() != Plan.SIZE or image.save_png(path) != OK:
				_abort("could not save " + path)
				return
			print(path)
	if strip_frame:
		_movie_strip_frames += 1


func mark(kind: String, slot: int = -1, detail: Dictionary = {}) -> void:
	if _movie: return
	var event: Dictionary = {"frame": _frames.size(), "segment": _subcase, "kind": kind, "slot": slot}
	if slot >= 0:
		var widget: Control = _scene.call("_hand_card_control", slot)
		if is_instance_valid(widget):
			event["node"] = str(widget.get_instance_id())
			event["card"] = widget.card_id
	event.merge(detail)
	_events.append(event)


func issue(message: String) -> void:
	var label: String = "%s/%d %s/%s" % [_case["fight"], _case["size"], _case["interaction"], _subcase]
	_issues.append(label + ": " + message)
	print("FEL18 COVERAGE ", _issues.back())


func point(position: Vector2) -> void:
	if not _movie:
		if not _replay_root.is_empty():
			if _replay_cursor >= _replay_points.size():
				_abort("pointer replay has no next motion")
				return
			var replay_point: Array = _replay_points[_replay_cursor]
			position = Vector2(replay_point[0], replay_point[1])
			_replay_cursor += 1
		_motion_points.append(Observe.xy(position))
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	event.relative = position - _pointer
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if _left_down else 0
	_pointer = position
	_input_next = true
	_viewport.push_input(event, true)


func button(index: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = _pointer
	event.global_position = _pointer
	event.button_index = index
	event.pressed = pressed
	if index == MOUSE_BUTTON_LEFT: _left_down = pressed
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if _left_down else 0
	_input_next = true
	_viewport.push_input(event, true)


func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	_input_next = true
	_viewport.push_input(event, true)


func joy(index: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = pressed
	event.pressure = 1.0 if pressed else 0.0
	_input_next = true
	_viewport.push_input(event, true)


func _json(path: String, value: Variant) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null or not file.store_string(JSON.stringify(value) + "\n"):
		return _abort("cannot write " + path)
	return true


func _abort(message: String) -> bool:
	_failure = true
	printerr("FEL18 FAIL " + message)
	quit(1)
	return false
