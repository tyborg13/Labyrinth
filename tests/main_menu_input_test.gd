extends SceneTree

const PerfGroup = preload("res://tests/helpers/perf_group.gd")
const RunEngine = preload("res://scripts/run_engine.gd")
const MenuRunTransition = preload("res://scripts/menu_run_transition.gd")
const ObservedStartup = preload("res://tests/helpers/observed_startup.gd")

const MusicLibrary = preload("res://scripts/music_library.gd")
const ParallelRuntime = preload("res://scripts/parallel_runtime.gd")
const ProgressionStore = preload("res://scripts/progression_store.gd")
const SettingsStore = preload("res://scripts/settings_store.gd")

const PROGRESSION_PATH: String = "user://main_menu_input_test_progression.json"
const RUN_PATH: String = "user://main_menu_input_test_run.save"
const LOAD_COMPLETION_TIMEOUT_MS: int = 60000
const FADE_ELAPSED_TOLERANCE: float = 0.0001
const COARSE_STARTUP_FPS: int = 10
const COARSE_RUN_ENTRY_FPS: int = 4
const AUDIO_HANDOFF_STEP_SECONDS: float = 0.01
const AUDIO_HANDOFF_TIMEOUT_MS: int = 1500

var _failures: Array[String] = []

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	ProgressionStore.set_storage_path(PROGRESSION_PATH)
	ProgressionStore.set_run_storage_path(RUN_PATH)
	ProgressionStore.clear_saved_run()
	if OS.get_cmdline_user_args().has("--qa79-menu-slow-frame"):
		SettingsStore.set_storage_path("user://startup_input_test_settings.json")
		var previous_fps: int = Engine.max_fps
		Engine.max_fps = COARSE_RUN_ENTRY_FPS
		await _test_run_entry("new", false)
		Engine.max_fps = previous_fps
		_finish()
		return
	await _test_hover_and_press_same_frame_activates_once()
	await _test_empty_space_pointer_motion_preserves_navigation_focus()
	await _test_disabled_pointer_target_preserves_navigation_focus()
	SettingsStore.set_storage_path("user://startup_input_test_settings.json")
	var previous_fps: int = Engine.max_fps
	if OS.get_cmdline_user_args().has("--qa42-coarse-startup"):
		Engine.max_fps = COARSE_STARTUP_FPS
	await _test_startup_sequence(false)
	await _test_startup_sequence(true)
	await _test_startup_interruption_restores_input()
	Engine.max_fps = previous_fps
	await _test_run_entry("new", false)
	await _test_run_entry("continue", false)
	await _test_run_entry("replace", false)
	await _test_run_entry("new", true)
	await _test_run_entry("continue", true)
	await _test_loading_failure_preserves_save_and_recovers_focus()
	await _test_staged_loading_teardown(false)
	await _test_staged_loading_teardown(true)
	_finish()

func _finish() -> void:
	SettingsStore.clear_storage()
	_cleanup_storage()
	if _failures.is_empty():
		print("TEST RESULT: PASS — main menu input and startup transitions")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("TEST RESULT: FAIL — %d main menu first-click input failure(s)" % _failures.size())
	quit(1)

func _test_staged_loading_teardown(during_reveal: bool) -> void:
	var settings: Dictionary = SettingsStore.default_settings()
	settings["reduced_motion"] = false
	SettingsStore.save_settings(settings)
	var saved: Dictionary = RunEngine.new().create_new_run(82914, ProgressionStore.default_data())
	ProgressionStore.save_run_state(saved)
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var bridge := MenuRunTransition.new()
	var commits: Array[int]
	bridge.begin(menu, "res://scenes/run_scene.tscn", func() -> void: commits.append(1))
	var detached: Node
	for frame: int in range(1200):
		await process_frame
		if is_instance_valid(bridge.destination) and ((during_reveal and bridge.phase == &"revealing") or (not during_reveal and bridge.destination.get_parent() == null)):
			detached = bridge.destination
			break
	_expect(detached != null, "Teardown fixture must reach its requested loading phase")
	if detached != null:
		var expected_save: Dictionary = ProgressionStore.load_saved_run() if during_reveal else saved
		bridge.free()
		for frame: int in range(8): await process_frame
		if during_reveal:
			_expect(is_instance_valid(detached) and detached.process_mode != Node.PROCESS_MODE_DISABLED, "Reveal teardown must restore attached destination processing")
			detached.free()
		else:
			_expect(not is_instance_valid(detached), "Transition teardown must free its detached destination")
		_expect(not root.gui_disable_input, "Transition teardown must release viewport input")
		_expect(commits.size() == (1 if during_reveal else 0), "New Run intent must only commit after preparation succeeds")
		_expect(ProgressionStore.load_saved_run() == expected_save, "Teardown must preserve the save committed at its loading phase")
	else:
		if is_instance_valid(bridge): bridge.queue_free()
	current_scene = null
	ProgressionStore.clear_saved_run()

func _test_hover_and_press_same_frame_activates_once() -> void:
	var packed: PackedScene = load("res://scenes/main_menu.tscn")
	_expect(packed != null, "Main menu scene should load")
	if packed == null:
		return
	var instance: Node = packed.instantiate()
	root.add_child(instance)
	await process_frame
	await process_frame
	var start_button: Button = instance.get_node("MenuColumn/StartButton")
	var settings_button: Button = instance.get_node("MenuColumn/SettingsButton")
	var settings_panel: PanelContainer = instance.get_node("SettingsPanel")
	var navigation_event := InputEventKey.new()
	navigation_event.keycode = KEY_DOWN
	navigation_event.pressed = true
	instance.call("_unhandled_input", navigation_event)
	_expect(start_button.has_focus(), "Keyboard navigation should focus the default enabled main-menu action")
	var held_motion := InputEventMouseMotion.new()
	held_motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	instance.call("_input", held_motion)
	_expect(start_button.has_focus(), "Mouse movement during a held click should not clear button focus before release")

	await _click_after_hover(instance, settings_button)
	_expect(settings_panel.visible, "Hover followed immediately by a click should open Settings on the first release")
	var settings_back_button: Button = settings_panel.call("back_button") as Button
	settings_back_button.pressed.emit()
	await process_frame
	_expect(not settings_panel.visible, "Settings Back should return to the main menu")
	instance.call("_unhandled_input", navigation_event)
	_expect(settings_button.has_focus(), "Keyboard navigation should resume at the last Settings selection after Settings closes")
	await _click_after_hover(instance, settings_button)
	_expect(settings_panel.visible, "Settings should reopen on the first pointer click after focus recovery")

	var music_player: AudioStreamPlayer = instance.get_node_or_null("MusicPlayer") as AudioStreamPlayer
	_expect(music_player != null, "Main menu should create its dedicated music player")
	if music_player != null:
		var entry: Dictionary = MusicLibrary.entry(MusicLibrary.OLD_CASTLE_MENU_TRACK_ID)
		_expect(music_player.bus == SettingsStore.MUSIC_BUS, "Main-menu music should use the Music bus")
		_expect(music_player.playing, "The Old Castle main-menu track should start automatically")
		_expect(is_equal_approx(music_player.volume_db, float(entry.get("volume_db", 0.0))), "Main-menu playback should use the authored track volume")
		_expect(music_player.stream is AudioStreamOggVorbis, "The Old Castle main-menu track should use the promoted Ogg")
		if music_player.stream is AudioStreamOggVorbis:
			var ogg_stream: AudioStreamOggVorbis = music_player.stream as AudioStreamOggVorbis
			_expect(ogg_stream.loop, "The Old Castle main-menu Ogg should loop natively")
			_expect(ogg_stream.get_length() > 131.5 and ogg_stream.get_length() < 131.6, "The Old Castle main-menu Ogg should retain its verified duration")
		music_player.stop()
		music_player.stream = null
	instance.queue_free()
	await process_frame

func _test_empty_space_pointer_motion_preserves_navigation_focus() -> void:
	var saved := RunEngine.new().create_new_run(82273, ProgressionStore.default_data())
	ProgressionStore.save_run_state(saved)
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	var continue_button: Button = menu.get_node("MenuColumn/ContinueButton")
	var start_button: Button = menu.get_node("MenuColumn/StartButton")
	var daily_button: Button = menu.get_node("MenuColumn/DailyDescentButton")
	var chronicle_button: Button = menu.get_node("MenuColumn/ChronicleButton")
	var grimoire_button: Button = menu.get_node("MenuColumn/GrimoireButton")
	var settings_button: Button = menu.get_node("MenuColumn/SettingsButton")
	var quit_button: Button = menu.get_node("MenuColumn/QuitButton")
	continue_button.grab_focus()
	await process_frame
	_expect(continue_button.has_focus(), "Valid-save navigation should begin on Continue Run")

	var empty_motion := InputEventMouseMotion.new()
	empty_motion.position = Vector2(1700.0, 920.0)
	empty_motion.global_position = empty_motion.position
	menu.call("_input", empty_motion)
	await process_frame
	_expect(continue_button.has_focus(), "Pointer motion over empty space must not clear Continue Run focus")

	await _push_navigation_down(menu.get_viewport())
	menu.call("_input", empty_motion)
	await process_frame
	_expect(start_button.has_focus(), "Empty-space pointer motion must preserve New Game focus during sequential navigation")
	_expect(bool(start_button.get_meta("umbra_selected", false)) and not bool(continue_button.get_meta("umbra_selected", false)), "Empty-space pointer motion must not snap the molten selection back to Continue Run")

	var before_chronicle: Button = start_button
	if daily_button.visible:
		await _push_navigation_down(menu.get_viewport())
		menu.call("_input", empty_motion)
		await process_frame
		_expect(daily_button.has_focus(), "Empty-space pointer motion must preserve Daily Descent focus after New Game")
		_expect(bool(daily_button.get_meta("umbra_selected", false)) and not bool(start_button.get_meta("umbra_selected", false)), "Sequential navigation must advance the molten selection to Daily Descent")
		before_chronicle = daily_button

	await _push_navigation_down(menu.get_viewport())
	menu.call("_input", empty_motion)
	await process_frame
	_expect(chronicle_button.has_focus(), "Empty-space pointer motion must preserve Chronicle focus before Grimoire")
	_expect(bool(chronicle_button.get_meta("umbra_selected", false)) and not bool(before_chronicle.get_meta("umbra_selected", false)), "Sequential navigation must advance the molten selection to Chronicle")

	await _push_navigation_down(menu.get_viewport())
	menu.call("_input", empty_motion)
	await process_frame
	_expect(grimoire_button.has_focus(), "Empty-space pointer motion must preserve Grimoire focus between Chronicle and Settings")
	_expect(bool(grimoire_button.get_meta("umbra_selected", false)) and not bool(chronicle_button.get_meta("umbra_selected", false)), "Sequential navigation must advance the molten selection to Grimoire")

	await _push_navigation_down(menu.get_viewport())
	menu.call("_input", empty_motion)
	await process_frame
	_expect(settings_button.has_focus(), "Empty-space pointer motion must preserve Settings focus farther down the list")
	_expect(bool(settings_button.get_meta("umbra_selected", false)) and not bool(continue_button.get_meta("umbra_selected", false)), "Sequential navigation must retain the last focused Umbra selection")
	_expect(menu._using_keyboard_navigation, "Empty-space pointer motion must preserve keyboard/controller ownership")

	var settings_panel: PanelContainer = menu.get_node("SettingsPanel")
	var settings_back_button: Button = settings_panel.call("back_button") as Button
	await _send_accept(KEY_ENTER)
	_expect(settings_panel.visible, "Keyboard accept after empty-space pointer motion should open Settings")
	_expect(settings_back_button.has_focus(), "Keyboard ownership should focus Settings Back after empty-space pointer motion")
	await _send_accept(KEY_ENTER)
	_expect(not settings_panel.visible, "Keyboard accept on Settings Back should close Settings")
	_expect(settings_button.has_focus(), "Returning from Settings should restore focus to Settings after empty-space pointer motion")

	var start_center: Vector2 = start_button.get_global_rect().get_center()
	var start_hover := InputEventMouseMotion.new()
	start_hover.position = start_center
	start_hover.global_position = start_center
	menu.get_viewport().push_input(start_hover, true)
	await process_frame
	_expect(start_button.is_hovered(), "Mixed-input regression should establish a real stale New Game hover")
	menu._using_keyboard_navigation = true
	settings_button.grab_focus()
	menu.call_deferred("_restore_umbra_selection")
	await process_frame
	await process_frame
	_expect(settings_button.has_focus(), "Later keyboard focus should remain on Settings while New Game is hovered")
	_expect(bool(settings_button.get_meta("umbra_selected", false)) and not bool(start_button.get_meta("umbra_selected", false)), "Focused Settings must outrank an earlier stale New Game hover during deferred restoration")
	menu.get_viewport().push_input(empty_motion, true)
	await process_frame

	settings_button.mouse_entered.emit()
	await process_frame
	settings_button.mouse_exited.emit()
	await process_frame
	_expect(not settings_button.has_focus() and bool(settings_button.get_meta("umbra_selected", false)), "Pointer movement through an action gap should retain the last hovered selection without fabricating focus")
	var navigation_resume := InputEventKey.new()
	navigation_resume.keycode = KEY_DOWN
	navigation_resume.pressed = true
	menu.call("_unhandled_input", navigation_resume)
	await process_frame
	_expect(settings_button.has_focus() and not continue_button.has_focus(), "Keyboard/controller handoff from a pointer gap must resume at the last selection instead of Continue Run")
	await _push_navigation_down(menu.get_viewport())
	_expect(quit_button.has_focus(), "Sequential navigation reaches Quit after Settings")
	_stop_menu_music(menu)
	menu.queue_free()
	await process_frame
	ProgressionStore.clear_saved_run()

func _test_disabled_pointer_target_preserves_navigation_focus() -> void:
	ProgressionStore.clear_saved_run()
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	var continue_button: Button = menu.get_node("MenuColumn/ContinueButton")
	var settings_button: Button = menu.get_node("MenuColumn/SettingsButton")
	_expect(continue_button.disabled, "Continue should be disabled without a saved run")
	menu._using_keyboard_navigation = true
	settings_button.grab_focus()
	await process_frame
	continue_button.mouse_entered.emit()
	await process_frame
	_expect(menu._using_keyboard_navigation, "Hovering disabled Continue must not steal keyboard/controller ownership")
	_expect(settings_button.has_focus(), "Hovering disabled Continue must not clear the current navigation focus")
	_expect(bool(settings_button.get_meta("umbra_selected", false)) and not bool(continue_button.get_meta("umbra_selected", false)), "Disabled Continue must not replace the active molten selection")
	_stop_menu_music(menu)
	menu.queue_free()
	await process_frame

func _push_navigation_down(viewport: Viewport) -> void:
	var down_event := InputEventKey.new()
	down_event.keycode = KEY_DOWN
	down_event.physical_keycode = KEY_DOWN
	down_event.pressed = true
	viewport.push_input(down_event, true)
	await process_frame
	var release_event := InputEventKey.new()
	release_event.keycode = KEY_DOWN
	release_event.physical_keycode = KEY_DOWN
	release_event.pressed = false
	viewport.push_input(release_event, true)
	await process_frame

func _click_after_hover(instance: Node, button: Button) -> void:
	var button_center: Vector2 = button.get_global_rect().get_center()
	var hover_event := InputEventMouseMotion.new()
	hover_event.position = button_center
	hover_event.global_position = button_center
	instance.get_viewport().push_input(hover_event, true)
	var press_event := InputEventMouseButton.new()
	press_event.button_index = MOUSE_BUTTON_LEFT
	press_event.pressed = true
	press_event.position = button_center
	press_event.global_position = button_center
	instance.get_viewport().push_input(press_event, true)
	await process_frame
	var release_event := InputEventMouseButton.new()
	release_event.button_index = MOUSE_BUTTON_LEFT
	release_event.pressed = false
	release_event.position = button_center
	release_event.global_position = button_center
	instance.get_viewport().push_input(release_event, true)
	await process_frame

func _test_startup_sequence(reduced_motion: bool) -> void:
	# Keep the menu cached so resource loading cannot extend the measured hold.
	var ready_menu: PackedScene = load("res://scenes/main_menu.tscn")
	_expect(ready_menu != null, "Startup timing should use a loaded menu")
	var settings: Dictionary = SettingsStore.default_settings()
	settings["reduced_motion"] = reduced_motion
	_expect(SettingsStore.save_settings(settings), "Startup test settings should save")
	var packed: PackedScene = load("res://scenes/startup.tscn")
	var startup = packed.instantiate()
	startup.set_script(ObservedStartup)
	# Keep the record array before finished queues the startup node for deletion.
	var fades: Array = startup.get("fade_records")
	var phase_times: Dictionary = {}
	var result: Array[Control] = []
	startup.phase_changed.connect(func(value: StringName):
		phase_times[str(value)] = Time.get_ticks_msec()
		if value == &"menu_fade_in" and not reduced_motion:
			_assert_fading_menu_blocks_input(startup.menu)
	)
	startup.finished.connect(func(value: Control): result.append(value))
	var cursor := root.get_node_or_null("CursorFeedback") as CanvasLayer
	var cursor_was_visible: bool = cursor.visible if cursor != null else false
	root.add_child(startup)
	_expect(root.gui_disable_input, "Startup should gate hidden GUI input")
	if cursor != null:
		_expect(not cursor.visible and not cursor.is_processing_input(), "Startup should hide the cursor and suppress click feedback")
	while startup.phase != &"hold":
		await process_frame
	_expect(is_equal_approx(startup.seal.modulate.a, 1.0), "The one-second hold should be fully opaque")
	while result.is_empty() and startup.phase != &"menu_fade_in":
		await process_frame
	while result.is_empty():
		_expect(root.gui_disable_input, "Startup must retain its GUI gate on every unfinished fade frame")
		await process_frame
	var menu: Control = result[0]
	var hold_ms: int = phase_times["fade_out"] - phase_times["hold"]
	_expect(hold_ms >= 1000, "The ready-menu seal retains its full one-second hold")
	if PerfGroup.enabled(): _expect(hold_ms < 1500, "The ready-menu hold finishes within scheduling slack")
	# The real production tweens own fade time. A phase timestamp taken partway
	# through a loaded frame omits that frame's first tween step.
	_expect(fades.size() == 3, "Startup must execute all three production fades")
	var approved_seconds: Array[float]
	approved_seconds.assign([0.4, 0.35, 0.4])
	for index: int in range(mini(fades.size(), approved_seconds.size())):
		var fade: Dictionary = fades[index]
		_expect(is_equal_approx(float(fade["seconds"]), approved_seconds[index]), "Startup fade %d keeps its authored duration" % index)
		_expect(is_equal_approx(float(fade["from"]), 1.0 if index == 1 else 0.0) and is_equal_approx(float(fade["to"]), 0.0 if index == 1 else 1.0), "Startup fade %d retains its opacity endpoints" % index)
		_expect(int(fade["tweens"]) == (0 if reduced_motion else 1), "Startup fade %d uses a production tween only with normal motion" % index)
		if not reduced_motion:
			_expect(float(fade["elapsed"]) + FADE_ELAPSED_TOLERANCE >= approved_seconds[index], "Startup fade %d must actually run its authored tween duration" % index)
	if reduced_motion and PerfGroup.enabled():
		_expect(phase_times["menu_black"] - phase_times["fade_out"] < 50, "Reduced motion should omit the seal fade-out")
		_expect(phase_times["complete"] - phase_times["menu_fade_in"] < 50, "Reduced motion should omit the menu fade")
	_expect(not root.gui_disable_input, "Finished startup should restore GUI input")
	_expect(current_scene == menu and is_equal_approx(menu.modulate.a, 1.0), "The existing menu should become the fully visible current scene")
	if cursor != null:
		_expect(cursor.visible == cursor_was_visible and cursor.is_processing_input(), "Startup should restore the cursor and its input")
	var settings_button: Button = menu.get_node("MenuColumn/SettingsButton")
	var settings_panel: PanelContainer = menu.get_node("SettingsPanel")
	await _click_after_hover(menu, settings_button)
	_expect(settings_panel.visible, "The first pointer click after startup should work")
	settings_panel.call("back_button").pressed.emit()
	await process_frame
	settings_button.grab_focus()
	await _send_accept(KEY_ENTER)
	_expect(settings_panel.visible, "Keyboard activation should work after startup")
	settings_panel.call("back_button").pressed.emit()
	await process_frame
	settings_button.grab_focus()
	await _send_accept(0, JOY_BUTTON_A)
	_expect(settings_panel.visible, "Controller activation should work after startup")
	print("Startup timing reduced_motion=%s: %s" % [reduced_motion, JSON.stringify(phase_times)])
	print("STARTUP PRODUCTION FADES reduced_motion=%s: %s" % [reduced_motion, JSON.stringify(fades)])
	_stop_menu_music(menu)
	menu.queue_free()
	await process_frame
	# Normal return paths load this scene directly and must never replay startup.
	var returning_menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(returning_menu)
	await process_frame
	_expect(not root.gui_disable_input and is_equal_approx(returning_menu.modulate.a, 1.0), "Returning to the menu should not replay the intro")
	_stop_menu_music(returning_menu)
	returning_menu.queue_free()
	await process_frame

func _assert_fading_menu_blocks_input(menu: Control) -> void:
	var button: Button = menu.get_node("MenuColumn/SettingsButton")
	button.grab_focus()
	var point: Vector2 = button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	# Route each complete input gesture synchronously while the production fade
	# owns input. Six awaited frames can outlast a fade under scheduler pressure.
	for pressed: bool in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = pressed
		mouse.position = point
		mouse.global_position = point
		root.push_input(mouse, true)
		var keyboard := InputEventKey.new()
		keyboard.keycode = KEY_ENTER
		keyboard.pressed = pressed
		root.push_input(keyboard, true)
		var joy := InputEventJoypadButton.new()
		joy.button_index = JOY_BUTTON_A
		joy.pressed = pressed
		root.push_input(joy, true)
	_expect(not menu.get_node("SettingsPanel").visible, "Pointer, keyboard and controller must not activate the fading menu")

func _test_startup_interruption_restores_input() -> void:
	var startup = load("res://scenes/startup.tscn").instantiate()
	root.add_child(startup)
	_expect(root.gui_disable_input, "Startup interruption test should begin locked")
	startup.queue_free()
	await process_frame
	_expect(not root.gui_disable_input, "Interrupted startup should not strand the input lock")

func _test_run_entry(mode: String, reduced_motion: bool) -> void:
	var settings := SettingsStore.default_settings()
	settings["reduced_motion"] = reduced_motion
	SettingsStore.save_settings(settings)
	ProgressionStore.clear_saved_run()
	var progression := ProgressionStore.default_data()
	progression["embers"] = 42
	ProgressionStore.save_data(progression)
	var saved: Dictionary = {}
	if mode != "new":
		saved = RunEngine.new().create_debug_boss_run(progression) if mode == "continue" else RunEngine.new().create_new_run(82271, progression)
		saved["debug_boss_run"] = false
		saved["seed"] = 82271
		ProgressionStore.save_run_state(saved)
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame
	var music: AudioStreamPlayer = menu.get_node("MusicPlayer")
	# A nonzero position makes an accidental restart distinguishable from
	# continuous playback across the menu reparent and process lock.
	music.seek(20.0)
	await create_timer(0.06).timeout
	var original_playback := music.get_stream_playback()
	var previous_music_position := music.get_playback_position()
	var music_kept_playing := true
	var room_music_waited := true
	var start_button: Button = menu.get_node("MenuColumn/StartButton")
	var phase_times: Dictionary = {}
	var result: Array[Node]
	var observation: Dictionary = {"started": false, "transition": null, "phase_times": phase_times, "result": result, "manual_audio_clock": not PerfGroup.enabled(), "handoff_tween": null, "audio_start_volume": music.volume_linear}
	# The loading label enters after begin() locks input and before loading is
	# deferred. This catches pointer, keyboard and direct controller activation
	# without yielding a frame that may already finish a reduced-motion load.
	var observe: Callable = _observe_run_entry_node.bind(menu, mode, reduced_motion, observation)
	node_added.connect(observe)
	if mode == "continue":
		var continue_button: Button = menu.get_node("MenuColumn/ContinueButton")
		continue_button.grab_focus()
		await _send_accept(0, JOY_BUTTON_A)
	elif mode == "replace":
		await _click_after_hover(menu, start_button)
		_expect(menu._replacement_confirmation_open, "New Run with a save must still require confirmation")
		_expect(current_scene == menu and not root.gui_disable_input, "Opening confirmation must not start loading")
		menu.replacement_confirm_button.grab_focus()
		await _send_accept(KEY_ENTER)
	else:
		await _click_after_hover(menu, start_button)
	node_added.disconnect(observe)
	_expect(bool(observation["started"]), "%s should enter the shared loading flow" % mode)
	var transition: CanvasLayer = observation["transition"] as CanvasLayer
	if not bool(observation["started"]):
		_stop_menu_music(menu)
		menu.queue_free()
		current_scene = null
		await process_frame
		return
	var deadline: int = Time.get_ticks_msec() + LOAD_COMPLETION_TIMEOUT_MS
	while result.is_empty() and Time.get_ticks_msec() < deadline:
		if is_instance_valid(transition) and transition.phase in [&"loading", &"preparing", &"revealing"]:
			var position := music.get_playback_position()
			music_kept_playing = music_kept_playing and music.playing and not music.stream_paused and music.has_stream_playback() and music.get_stream_playback() == original_playback and position >= previous_music_position
			previous_music_position = position
			if is_instance_valid(transition.destination) and transition.destination.is_inside_tree():
				var room_music := transition.destination.get_node_or_null("MusicPlayer") as AudioStreamPlayer
				room_music_waited = room_music_waited and (room_music == null or not room_music.playing)
		await process_frame
	_expect(music_kept_playing and previous_music_position > 20.06, "Menu music must advance without pausing, stopping or restarting during loading and room preparation")
	_expect(room_music_waited, "Room music must wait for the ready-to-reveal handoff")
	_expect(not result.is_empty(), "%s loading should finish (last phase=%s)" % [mode, str(transition.phase) if is_instance_valid(transition) else "freed"])
	if result.is_empty():
		# A failed fixture must not keep loading into the next test's save/profile.
		var pending: Node = transition.destination if is_instance_valid(transition) else null
		if is_instance_valid(menu): _stop_menu_music(menu)
		if is_instance_valid(transition): transition.free()
		if is_instance_valid(pending): pending.free()
		if is_instance_valid(menu): menu.free()
		current_scene = null
		return
	var room: Node = result[0]
	var room_music := room.get_node_or_null("MusicPlayer") as AudioStreamPlayer
	var entry: Dictionary = MusicLibrary.entry(str(room.get("_active_music_id")))
	if mode == "continue":
		_expect(not entry.is_empty(), "Combat Continue must retain its existing music selection")
	_expect(room_music == null or not room_music.playing, "Room music must wait while menu music fades out")
	_expect(current_scene == room and not root.gui_disable_input, "The completed room must become current with restored input")
	_expect(room.process_mode == Node.PROCESS_MODE_INHERIT, "The room must resume normal processing")
	await process_frame
	_expect(not is_instance_valid(menu) and not is_instance_valid(transition), "Visual completion must free the menu/helper without waiting for audio")
	var handoff_start: int = int(phase_times["complete"])
	var menu_stopped_ms := -1
	var room_started_ms := -1
	var no_overlap := true
	var menu_faded_down := true
	# The outgoing player may already be freed after one coarse frame. Its
	# initial level was captured synchronously before the production handoff.
	var previous_volume: float = observation["audio_start_volume"]
	var initial_room_volume := -1.0
	var room_fade_completion: Dictionary = {"finished": false}
	var handoff_tween: Tween = observation["handoff_tween"]
	var room_fade: Tween
	var audio_clock_seconds: float = 0.0
	while (audio_clock_seconds * 1000.0 if observation["manual_audio_clock"] else Time.get_ticks_msec() - handoff_start) < AUDIO_HANDOFF_TIMEOUT_MS:
		var outgoing := is_instance_valid(music) and music.playing
		var incoming := room_music != null and room_music.playing
		no_overlap = no_overlap and not (outgoing and incoming)
		var elapsed: int = roundi(audio_clock_seconds * 1000.0) if observation["manual_audio_clock"] else Time.get_ticks_msec() - handoff_start
		if outgoing:
			menu_faded_down = menu_faded_down and music.volume_linear <= previous_volume + 0.001 and music.get_stream_playback() == original_playback
			previous_volume = music.volume_linear
		elif menu_stopped_ms < 0:
			menu_stopped_ms = elapsed
		if incoming and room_started_ms < 0:
			room_started_ms = elapsed
			initial_room_volume = room_music.volume_linear
			room_fade = room.get("_music_tween")
			_expect(room_fade != null, "The incoming room track must retain its fade-in tween")
			if room_fade != null:
				if room_fade.is_valid():
					room_fade.finished.connect(func() -> void: room_fade_completion["finished"] = true, CONNECT_ONE_SHOT)
				else:
					room_fade_completion["finished"] = true
		# process_frame resumes before tweens advance. After a stall, wall time
		# can exceed the fade duration while its final step is still pending.
		if not room.get("_initial_music_deferred") and not is_instance_valid(music) and (not incoming or bool(room_fade_completion["finished"])):
			break
		if observation["manual_audio_clock"]:
			if handoff_tween != null and handoff_tween.is_valid(): handoff_tween.custom_step(AUDIO_HANDOFF_STEP_SECONDS)
			if room_fade != null and room_fade.is_valid(): room_fade.custom_step(AUDIO_HANDOFF_STEP_SECONDS)
		audio_clock_seconds += AUDIO_HANDOFF_STEP_SECONDS
		await process_frame
	_expect(no_overlap, "Menu and room tracks must never play simultaneously")
	_expect(menu_faded_down and menu_stopped_ms >= 150, "Menu audio retains its authored fade after room activation")
	if PerfGroup.enabled(): _expect(menu_stopped_ms < 450, "Menu audio fade finishes within scheduling slack")
	_expect(not room.get("_initial_music_deferred"), "Music deferral must clear after the intentional gap, even in unscored rooms")
	_expect(not is_instance_valid(music) and room.get_node_or_null("MenuMusicTail") == null, "Outgoing music must be freed before the new track begins")
	if not entry.is_empty():
		var target_volume := db_to_linear(float(entry.get("volume_db", -12.0)))
		_expect(room_started_ms - menu_stopped_ms >= 60, "The intentional gap separates the tracks")
		if PerfGroup.enabled(): _expect(room_started_ms - menu_stopped_ms < 250, "Music handoff finishes within scheduling slack")
		_expect(initial_room_volume >= 0.0 and initial_room_volume < target_volume, "The room track must begin with a fade-in")
		_expect(bool(room_fade_completion["finished"]), "The short room fade-in must finish before its level is sampled")
		_expect(is_equal_approx(room_music.volume_linear, target_volume), "The short room fade-in must reach the authored level")
		var playing_track := room_music.get_stream_playback()
		room.call("start_initial_music_after_loading", MenuRunTransition.ROOM_MUSIC_FADE_IN_SECONDS)
		_expect(room_music.get_stream_playback() == playing_track, "Repeated completion must not restart the room track")
	else:
		_expect(room_music == null or not room_music.playing, "Unscored rooms must retain their quiet context")
	print("Music handoff %s: menu stopped=%d ms, room started=%d ms, overlap=%s" % [mode, menu_stopped_ms, room_started_ms, not no_overlap])
	room.call("_play_music", MusicLibrary.entry(MusicLibrary.LANTERNS_TRACK_ID).merged({"id": "test.later_in_run"}, true))
	room_music = room.get_node("MusicPlayer")
	_expect(room_music.playing and is_equal_approx(room_music.volume_db, -60.0) and room.get("_music_tween") != null, "Later in-run music changes must retain their existing fade")
	var run_state: Dictionary = room.get("_run_state")
	if mode == "continue":
		_expect(int(run_state.get("seed")) == 82271, "Continue must load the same saved run")
	elif mode == "replace":
		_expect(int(run_state.get("seed")) != 82271 and int(ProgressionStore.load_data().get("embers")) == 0, "Confirmed replacement must create a new run with the established ember reset")
	_expect(not root.has_meta("labyrinth_resume_saved_run"), "Resume metadata must be consumed exactly once")
	var reveal_ms: int = int(phase_times.get("complete", 0)) - int(phase_times.get("revealing", 0))
	if not reduced_motion or PerfGroup.enabled():
		_expect(reveal_ms < 50 if reduced_motion else reveal_ms >= 175, "Reveal timing must respect reduced motion")
	print("Run entry PASS: %s reduced_motion=%s reveal_ms=%d" % [mode, reduced_motion, reveal_ms])
	await process_frame
	_expect(not is_instance_valid(menu) and not is_instance_valid(transition), "Completion must free the old menu and loading layer")
	room.queue_free()
	await process_frame
	await process_frame

func _observe_run_entry_node(node: Node, menu: Control, mode: String, reduced_motion: bool, observation: Dictionary) -> void:
	var transition: CanvasLayer = root.get_node_or_null("MenuRunTransition") as CanvasLayer
	if transition != null and node == transition.message_label:
		_observe_run_entry_start(menu, mode, reduced_motion, observation)

func _observe_run_entry_start(menu: Control, mode: String, reduced_motion: bool, observation: Dictionary) -> void:
	if bool(observation["started"]): return
	var transition: CanvasLayer = root.get_node_or_null("MenuRunTransition") as CanvasLayer
	if transition == null: return # New Run may first open replacement confirmation.
	observation["started"] = true
	observation["transition"] = transition
	var music: AudioStreamPlayer = menu.get_node("MusicPlayer")
	var start_button: Button = menu.get_node("MenuColumn/StartButton")
	_observe_music_handoff(music, transition, observation)
	_expect(music.playing and not music.stream_paused, "Locking the menu must not pause its music")
	_expect(menu.is_inside_tree() and menu.is_visible_in_tree(), "The actual main menu must remain visible while loading")
	_expect(root.gui_disable_input and menu.process_mode == Node.PROCESS_MODE_DISABLED, "Loading must block GUI, keyboard and controller input")
	_expect(start_button.disabled and menu.replacement_confirm_button.disabled, "Loading must also guard repeated semantic button activation")
	menu.call("_on_start_button_pressed")
	menu.call("_on_continue_button_pressed")
	menu.call("_on_replacement_confirm_button_pressed")
	menu.call("_on_settings_button_pressed")
	menu.call("_on_replacement_cancel_button_pressed")
	_expect(not menu.settings_panel.visible and current_scene == transition, "Repeated activation and cancel must neither reopen the menu nor create another run")
	_expect(not menu._replacement_confirmation_open, "The replacement prompt must be dismissed under loading")
	transition.set_process(false)
	var counts: Array[int]
	var message_size: Vector2 = transition.message_label.get_minimum_size()
	for index: int in range(5):
		transition._elapsed = float(index) * MenuRunTransition.DOT_SECONDS + 0.001
		transition._update_dots()
		counts.append(transition.message_label.visible_characters)
		_expect(transition.message_label.get_minimum_size() == message_size, "Cycling dots must not resize or recenter the message")
	if reduced_motion:
		_expect(counts == [-1, -1, -1, -1, -1], "Reduced motion must keep the complete static loading message")
	else:
		var base: int = MenuRunTransition.MESSAGE.length()
		_expect(counts == [base + 1, base + 2, base + 3, base, base + 1], "Loading dots must cycle 1, 2, 3, none, 1 without rewriting the label")
	var phase_times: Dictionary = observation["phase_times"]
	var result: Array = observation["result"]
	transition.phase_changed.connect(func(value: StringName):
		phase_times[str(value)] = Time.get_ticks_msec()
		if value == &"complete":
			_expect(music.playing and not music.stream_paused and music.get_parent() == transition.destination, "Menu fade-out must not delay room activation")
		if value == &"revealing":
			_expect(music.playing and not music.stream_paused, "Menu music must continue through the visual reveal")
			_expect(transition.destination.initial_presentation_is_ready(), "Reveal must wait for the complete hand/dock layout, even without a fade")
			if mode == "continue":
				_expect(int(transition.destination.get("_hand_layout_pending_revision")) == -1, "Combat Continue must settle the card hand before revealing")
			_expect(transition.destination.is_node_ready(), "Reveal must wait for the real destination ready lifecycle")
			_expect(not transition.destination.get("_run_state").is_empty(), "Reveal must wait for the room state to exist")
			_expect(transition.destination.process_mode == Node.PROCESS_MODE_DISABLED, "Hidden room input must stay disabled through reveal")
	)
	transition.finished.connect(func(node: Node): result.append(node))

func _observe_music_handoff(music: AudioStreamPlayer, transition: CanvasLayer, observation: Dictionary) -> void:
	# The production handoff creates its room-owned tween immediately before
	# renaming/reparenting this player. Capture that exact tween synchronously.
	# Functional checks advance its real steps rather than requiring a process
	# frame to land inside a 200 ms fade or 100 ms gap. Perf checks stay live.
	music.renamed.connect(func() -> void:
		if music.name != &"MenuMusicTail": return
		var tweens: Array[Tween] = get_processed_tweens()
		_expect(not tweens.is_empty(), "The outgoing music must retain its production handoff tween")
		if tweens.is_empty(): return
		var handoff: Tween = tweens.back()
		observation["handoff_tween"] = handoff
		var manual_audio_clock: bool = observation["manual_audio_clock"]
		if manual_audio_clock: handoff.pause()
		var room: Node = transition.destination
		handoff.finished.connect(func() -> void:
			var fade: Tween = room.get("_music_tween")
			if fade != null and manual_audio_clock: fade.pause()
		, CONNECT_ONE_SHOT)
	)

func _test_loading_failure_preserves_save_and_recovers_focus() -> void:
	var saved := RunEngine.new().create_new_run(82272, ProgressionStore.default_data())
	ProgressionStore.save_run_state(saved)
	var before := FileAccess.get_file_as_bytes(RUN_PATH)
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	var music: AudioStreamPlayer = menu.get_node("MusicPlayer")
	var original_playback := music.get_stream_playback()
	var original_music_process_mode := music.process_mode
	menu._using_keyboard_navigation = true
	# A valid resource of the wrong type exercises recoverable scene failure
	# without generating an intentional engine missing-resource error.
	menu.call("_change_scene_to_file", "res://themes/default_theme.tres", Callable(menu, "_prepare_new_game"))
	var deadline := Time.get_ticks_msec() + 5000
	while menu._loading_run and Time.get_ticks_msec() < deadline:
		_expect(music.playing and not music.stream_paused, "Music must continue while a failing load is pending")
		await process_frame
	_expect(music.playing and not music.stream_paused and music.get_stream_playback() == original_playback, "Failed loading must preserve the same playing menu track")
	_expect(music.process_mode == original_music_process_mode, "Failure must restore the music processing policy")
	_expect(not menu._loading_run and current_scene == menu, "A failed load must restore the existing menu")
	_expect(not root.gui_disable_input and menu.process_mode == Node.PROCESS_MODE_INHERIT, "A failed load must restore input and processing")
	_expect(FileAccess.get_file_as_bytes(RUN_PATH) == before, "A failed New Run load must leave the previous save byte-for-byte intact")
	_expect(menu._loading_error != null and menu._loading_error.visible, "A failed load must show a recoverable error")
	menu._loading_error.hide()
	menu._loading_error.confirmed.emit()
	await process_frame
	_expect(menu.continue_button.has_focus(), "Dismissing a loading error must recover keyboard/controller focus")
	menu.call("_on_settings_button_pressed")
	_expect(menu.settings_panel.visible, "Menu actions must work again after a failed load")
	_stop_menu_music(menu)
	menu.queue_free()
	await process_frame

func _send_accept(key: int, joy_button: int = -1) -> void:
	for pressed: bool in [true, false]:
		var event: InputEvent
		if joy_button >= 0:
			var joy := InputEventJoypadButton.new()
			joy.button_index = joy_button
			joy.pressed = pressed
			event = joy
		else:
			var keyboard := InputEventKey.new()
			keyboard.keycode = key
			keyboard.pressed = pressed
			event = keyboard
		root.push_input(event, true)
		await process_frame

func _stop_menu_music(menu: Control) -> void:
	var music := menu.get_node_or_null("MusicPlayer") as AudioStreamPlayer
	if music != null:
		music.stop()
		music.stream = null

func _cleanup_storage() -> void:
	ProgressionStore.clear_saved_run()
	if FileAccess.file_exists(PROGRESSION_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROGRESSION_PATH))

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
