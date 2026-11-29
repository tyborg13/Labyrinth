extends SceneTree

const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const InitialGraph = preload("res://scripts/initial_run_graph.gd")
const TransitionSuite = preload("res://tests/suites/section_transition_suite.gd")
const VIEWPORT := Vector2i(1920, 1080)
const SEED: int = 81
const CLOCK_FPS: int = 60
const WATCHDOG_SECONDS: int = 70
const TAIL_SECONDS: float = 1.0
const SKIP_SECONDS: float = 1.0
const DIALOGUE_POINT := Vector2(960.0, 780.0)
const CASES := ["normal", "skip", "reduced", "section-ii", "release"]
const MENU := preload("res://scenes/main_menu.tscn")

var _host: Control
var _scrim: Control
var _panel: Control
var _case: String
var _out: String
var _semantic: bool
var _first_movie_frame: int = -1
var _map_movie_frame: int = -1
var _started_usec: int
var _failed: bool = false

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2 or args[0] not in CASES or not args[1].is_absolute_path():
		_fail("Expected <case> <absolute-output-directory> [--semantic]")
		return
	_case = args[0]
	_out = args[1]
	_semantic = args.has("--semantic")
	if not _semantic and (DisplayServer.get_name() == "headless" or Engine.get_write_movie_path().is_empty() or OS.get_environment("LABYRINTH_CEL_LOOK") != "all"):
		_fail("Use native.sh with the real renderer, movie clock and cel look")
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_set_up()
	_started_usec = Time.get_ticks_usec()
	var menu: Control = MENU.instantiate()
	root.add_child(menu)
	current_scene = menu
	await _frame()
	_first_movie_frame = Engine.get_frames_drawn()
	if not _semantic and _frame_image() == null: return
	var menu_button: Button = menu.get("continue_button") if _case == "section-ii" else menu.get("start_button")
	await _click_button(menu_button)
	if not await _wait(func() -> bool: return is_instance_valid(current_scene) and current_scene.has_method("has_installed_run") and current_scene.initial_presentation_is_ready() and not root.gui_disable_input, "Run ready after the title handoff"):
		return
	_host = current_scene
	_panel = _host.get("_large_map_view")
	_scrim = _host.get("_large_map_scrim")
	if _case == "section-ii":
		if not await _wait(func() -> bool: return _host.find_child("DragonRewardContinue", true, false) != null, "Dragon reward Continue"): return
		await _click_button(_host.find_child("DragonRewardContinue", true, false))
	else:
		if not await _waypoint_dialogue(): return
	if not await _wait(func() -> bool: return _scrim.visible, "First map opens"): return
	if _case == "release":
		if not await _wait(func() -> bool: return _scrim.modulate.a >= 1.0, "Release map open fade"): return
		_save("release-first-map.png")
	elif not await _record_intro():
		return
	if _failed: return
	var index := FileAccess.open(_out.path_join("take.json"), FileAccess.WRITE)
	if index == null:
		_fail("Could not write the take index")
		return
	index.store_string(JSON.stringify({
		"case": _case, "first_movie_frame": _first_movie_frame,
		"map_movie_frame": _map_movie_frame, "video_frames": Engine.get_frames_drawn() - _first_movie_frame + 1
	}, "\t"))
	index.close()
	print("FIM02 CAPTURE %s %s" % [_case, "SEMANTICS PASS" if _semantic else "PASS"])
	print(_out)
	quit(0 if not _failed else 1)

func _set_up() -> void:
	Settings.set_storage_path("user://fim02-settings.json")
	Store.set_storage_path("user://fim02-profile.json")
	Store.set_run_storage_path("user://fim02-run.save")
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["reduced_motion"] = _case == "reduced"
	Settings.save_settings(settings)
	if _case == "section-ii":
		var state: Dictionary = TransitionSuite.fixture()
		Store.save_data(state["progression"])
		Store.save_run_state(state)
	root.set_meta(InitialGraph.SEED_OVERRIDE, SEED)
	root.mode = Window.MODE_WINDOWED
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = VIEWPORT
	root.size = VIEWPORT
	root.audio_listener_enable_2d = true

func _waypoint_dialogue() -> bool:
	if not await _wait(func() -> bool: return bool(_host.get("_dialogue_active")), "Waypoint dialogue starts"): return false
	if str(_host.get("_dialogue_script").get("npc_id")) != "emaciated_man":
		_fail("Expected the Emaciated Man's Waypoint dialogue")
		return false
	while bool(_host.get("_dialogue_active")) and not _failed:
		if not await _wait(func() -> bool: return bool(_host.get("_dialogue_text_complete")), "Current dialogue line finishes"): return false
		await _click(DIALOGUE_POINT)
	return not _failed

func _record_intro() -> bool:
	var intro: Node = _panel.get_node_or_null("SectionMapIntro")
	if intro == null or not _panel.intro_input_locked():
		_fail("First map open did not start the intro")
		return false
	var opening: float = _panel.scroll_offset()
	var is_section_ii: bool = _case == "section-ii"
	var hold_sample: float = 2.0 if is_section_ii or _case == "reduced" else 2.90
	var banner_taken: bool = is_section_ii
	var dragon_taken: bool = _case == "skip"
	if is_section_ii and (intro.get("_banner") != null or _panel.get("viewed_section") != 1):
		_fail("Section II should arrive with no intro banner")
		return false
	if _case == "skip":
		if not await _wait(func() -> bool: return is_instance_valid(intro) and intro.get("elapsed") >= SKIP_SECONDS, "Skip time"): return false
		_save("banner.png")
		banner_taken = true
		await _click(DIALOGUE_POINT)
		if _panel.intro_input_locked() or not _scrim.visible:
			_fail("Click did not skip while keeping the map open")
			return false
	while _panel.intro_input_locked() and not _failed:
		var elapsed: float = intro.get("elapsed")
		if not banner_taken and elapsed >= 0.70:
			var banner: Control = intro.get("_banner")
			if banner == null or not is_equal_approx(banner.modulate.a, 1.0):
				_fail("Expected the banner at full opacity")
				return false
			_save("banner.png")
			banner_taken = true
		if not dragon_taken and elapsed >= hold_sample:
			if is_equal_approx(_panel.scroll_offset(), opening):
				_fail("Expected the camera to hold on the dragon")
				return false
			_save("dragon.png")
			dragon_taken = true
		await _frame()
	if not banner_taken or not dragon_taken or not _scrim.visible or not is_equal_approx(_panel.scroll_offset(), opening):
		_fail("Intro did not restore the opening map after capturing its required states")
		return false
	var tail_until: int = Engine.get_process_frames() + roundi(TAIL_SECONDS * CLOCK_FPS)
	while Engine.get_process_frames() < tail_until and not _failed: await _frame()
	_save("final.png")
	return not _failed

func _click_button(button: Button) -> void:
	if button == null or not button.is_visible_in_tree() or button.disabled:
		_fail("Expected an enabled, visible button")
		return
	await _click(button.get_global_transform_with_canvas() * (button.size * 0.5))

func _click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	var button := InputEventMouseButton.new()
	button.position = point
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = true
	root.push_input(button, true)
	await _frame()
	button = button.duplicate()
	button.pressed = false
	root.push_input(button, true)
	await _frame()

func _wait(condition: Callable, description: String) -> bool:
	while not _failed and not condition.call():
		if not await _frame(): break
	if _failed: printerr("FIM02 waiting for " + description)
	return not _failed

func _frame() -> bool:
	await process_frame
	if not _semantic: await RenderingServer.frame_post_draw
	if _map_movie_frame < 0 and is_instance_valid(_scrim) and _scrim.visible:
		_map_movie_frame = Engine.get_frames_drawn()
		if _case == "release": _save("release-fade-start.png")
	return _check_time()

func _frame_image() -> Image:
	var image: Image = root.get_texture().get_image()
	if image == null or image.get_size() != VIEWPORT:
		_fail("Expected a real 1920x1080 framebuffer")
		return null
	return image

func _save(name: String) -> void:
	if _semantic: return
	var image: Image = _frame_image()
	if image != null and image.save_png(_out.path_join(name)) != OK: _fail("Could not save " + name)

func _check_time() -> bool:
	if Time.get_ticks_usec() - _started_usec > WATCHDOG_SECONDS * 1000000 and _semantic:
		_fail("Headless capture harness timed out")
	return not _failed

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	push_error("FIM02 TEST RESULT: FAIL — " + message)
	quit(1)
