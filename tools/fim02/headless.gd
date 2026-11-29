extends SceneTree

const Intro = preload("res://scripts/section_map_intro.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Run = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const TransitionSuite = preload("res://tests/suites/section_transition_suite.gd")
const TypedArrays = preload("res://scripts/typed_arrays.gd")
const VIEWPORT := Vector2i(1920, 1080)
const SEED: int = 81
const EPSILON: float = 0.001

var _viewport: Viewport
var _host: Control
var _panel: Control
var _scrim: Control
var _engine := Run.new()
var _failures: int = 0
var _transition_digest: String

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_transition_digest = args[0] if not args.is_empty() else ""
	Settings.set_storage_path("user://fim02-settings.json")
	Store.set_storage_path("user://fim02-profile.json")
	Store.set_run_storage_path("user://fim02-run.save")
	Analytics.set_storage_dir("user://fim02-analytics")
	_set_motion(false)
	root.mode = Window.MODE_WINDOWED
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = VIEWPORT
	root.size = VIEWPORT
	_viewport = root
	_host = load("res://scenes/run_scene.tscn").instantiate()
	_viewport.add_child(_host)
	await process_frame
	_panel = _host.get("_large_map_view")
	_scrim = _host.get("_large_map_scrim")
	await _test_normal()
	await _test_skip()
	await _test_reduced()
	await _test_transition()
	var unchanged: bool = not _transition_digest.is_empty() and FileAccess.get_sha256("res://scripts/section_transition.gd") == _transition_digest
	_check(unchanged, "SectionTransition source matches the release source")
	if unchanged: print("FIM02 TRANSITION unchanged=true")
	_host.queue_free()
	await process_frame
	print("FIM02 %s" % ("PASS" if _failures == 0 else "TEST RESULT: FAIL"))
	quit(0 if _failures == 0 else 1)

func _set_motion(reduced: bool) -> void:
	var settings: Dictionary = Settings.default_settings()
	settings["reduced_motion"] = reduced
	settings["ui_scale"] = 1.0
	Settings.save_settings(settings)
	if _host != null: _host.set("_settings", settings)

func _fresh() -> Dictionary:
	return _engine.create_new_run(SEED, Store.default_data())

func _load_for_toolbar(state: Dictionary) -> void:
	_host.call("_load_run_state", state)
	_host.call("_close_dialogue")
	_host.set("_section_map_presented_key", "%s:%s" % [state["current_room"], state["mode"]])
	await process_frame
	await process_frame
	_host.call("_close_large_map")

func _open_toolbar() -> Node:
	var toolbar: Button = _host.get("_section_map_hud_button")
	toolbar.pressed.emit()
	var intro: Node = _panel.get_node_or_null("SectionMapIntro")
	if intro != null: intro.set_process(false)
	return intro

func _at(intro: Node, seconds: float) -> void:
	intro.advance(seconds - float(intro.elapsed))

func _test_normal() -> void:
	var tally: int = _failures
	await _load_for_toolbar(_fresh())
	var intro: Node = _open_toolbar()
	if not _check(intro != null and _panel.intro_input_locked(), "First toolbar open starts locked"): return
	await process_frame
	await process_frame
	var opening: float = _panel.scroll_offset()
	var state: Dictionary = _host.get("_run_state")
	var section: Dictionary = Graph.section(state, 0)
	var boss: Control = _panel.node_buttons[section["boss"]]
	var banner: Control = intro.get("_banner")
	_check(is_zero_approx(banner.modulate.a) and _viewport.gui_get_focus_owner() == null, "Opening view has no banner, room focus or tooltip at t=0")
	_at(intro, 0.15)
	_check(is_zero_approx(banner.modulate.a) and is_equal_approx(banner.get_node("SectionTextBand").get_rect().get_center().y - _panel.intro_field_rect().get_center().y, 8.0), "Banner begins at the transition's rise offset")
	_at(intro, 0.60)
	_check(is_equal_approx(banner.modulate.a, 1.0) and is_equal_approx(banner.get_node("SectionTextBand").get_rect().get_center().y, _panel.intro_field_rect().get_center().y), "Banner holds at the map field centre")
	_check(banner.get_node("SectionNumeral").text == "SECTION I" and banner.get_node("SectionHeading").text == section["title"], "Banner matches transition wording")
	_at(intro, 1.30)
	_check(is_equal_approx(_panel.scroll_offset(), opening) and is_equal_approx(banner.modulate.a, 1.0), "Opening holds through t=1.30")
	var field: Rect2 = _panel.intro_field_rect()
	_check(field.size.x > 1800.0, "The map field uses the 1920x1080 proof layout")
	var desired_scroll: float = boss.get_global_rect().get_center().x - field.get_center().x + opening
	var target: float = clampf(desired_scroll, 0.0, _panel.scroll_limit())
	_at(intro, 1.95)
	_check(is_equal_approx(_panel.scroll_offset(), lerpf(opening, target, 0.5)) and is_zero_approx(banner.modulate.a), "Pan reaches the halfway point and the banner is gone")
	_at(intro, 2.60)
	var boss_x: float = boss.get_global_rect().get_center().x
	var clamped: bool = not is_equal_approx(desired_scroll, target)
	if _check(is_equal_approx(boss_x, field.get_center().x + desired_scroll - target) and target > opening, "Boss aligns to the clamped field centre"):
		print("FIM02 DRAGON_VIEW boss_screen_x=%.2f field_centre_x=%.2f clamped=%s PASS" % [boss_x, field.get_center().x, str(clamped)])
	_at(intro, 3.30)
	_check(is_equal_approx(_panel.scroll_offset(), target) and _panel.intro_input_locked(), "Dragon hold lasts through t=3.30")
	_at(intro, 3.75)
	_check(is_equal_approx(_panel.scroll_offset(), lerpf(opening, target, 0.5)), "Return passes the halfway point")
	_at(intro, 4.20)
	_check(not _panel.intro_input_locked() and is_equal_approx(_panel.scroll_offset(), opening), "Normal intro unlocks on the opening view")
	_check_event({"section_index": 0, "skipped": false, "elapsed_seconds": 4.20, "reduced_motion": false, "after_transition": false})
	if tally == _failures: print("FIM02 TIMELINE normal end=4.20 pan_out=1.30-2.60 hold=2.60-3.30 pan_back=3.30-4.20 PASS")
	await process_frame
	tally = _failures
	_host.call("_close_large_map")
	_check(_open_toolbar() == null and _scrim.visible, "Second open does not play")
	_check(Store.save_run_state(state), "Introduced section can be saved")
	await _load_for_toolbar(Store.load_saved_run())
	_check(_open_toolbar() == null and _scrim.visible, "Resume does not play")
	state = _fresh()
	state.erase(Run.MAP_INTRO_SECTIONS_KEY)
	_check(Store.save_run_state(state), "Old save can be written")
	await _load_for_toolbar(Store.load_saved_run())
	_check(_open_toolbar() == null and _scrim.visible, "Old save does not play")
	if tally == _failures: print("FIM02 ONCE section=0 second_open_plays=false resume_plays=false old_save_plays=false PASS")

func _test_skip() -> void:
	await _load_for_toolbar(_fresh())
	var intro: Node = _open_toolbar()
	if not _check(intro != null, "Fresh fixture opens an intro for skip"): return
	var state: Dictionary = _host.get("_run_state")
	var origin: Vector2i = state["current_room"]
	var choice: Vector2i = _panel.available_destinations()[0]
	var room: Control = _panel.node_buttons[choice]
	var point: Vector2 = room.get_global_rect().get_center()
	var opening: float = _panel.scroll_offset()
	_at(intro, 0.39)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.position = point
	wheel.pressed = true
	_viewport.push_input(wheel, true)
	if _check(_scrim.visible and intro.active and _panel.intro_input_locked() and is_equal_approx(_panel.scroll_offset(), opening), "Early wheel press is swallowed"):
		print("FIM02 SKIP early_press_swallowed=true PASS")
	_at(intro, 1.0)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	_viewport.push_input(motion, true)
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_RIGHT_X
	stick.axis_value = 1.0
	_viewport.push_input(stick, true)
	_check(intro.active and not room.is_hovered() and not room.has_focus() and _panel.get("_preview") == null, "Mouse and stick motion never skip, select or preview")
	var click := InputEventMouseButton.new()
	click.position = point
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_viewport.push_input(click, true)
	var banner: Control = intro.get("_banner")
	var tween: Tween = intro.get("_skip_fade")
	_check(tween != null and banner.modulate.a > 0.0 and is_zero_approx(tween.get_total_elapsed_time()), "Skip leaves the banner fading independently")
	click = click.duplicate()
	click.pressed = false
	_viewport.push_input(click, true)
	var consumed: bool = _scrim.visible and state["current_room"] == origin and _panel.get("activation_coord") == Graph.INVALID
	if _check(consumed and not _panel.intro_input_locked() and is_equal_approx(_panel.scroll_offset(), opening), "Skip consumes the click and restores the opening view"):
		print("FIM02 SKIP at=1.00 consumed=true view=opening unlocked=true PASS")
	_check_event({"section_index": 0, "skipped": true, "elapsed_seconds": 1.0, "reduced_motion": false, "after_transition": false})
	await process_frame

func _test_reduced() -> void:
	var tally: int = _failures
	_set_motion(true)
	await _load_for_toolbar(_fresh())
	var intro: Node = _open_toolbar()
	if not _check(intro != null, "Fresh reduced-motion fixture opens an intro"): return
	var opening: float = _panel.scroll_offset()
	_at(intro, 0.27)
	_check(Intro.banner_pose_at(0.20, true).y == 0.0 and is_equal_approx(intro.get("_banner").modulate.a, 1.0), "Reduced banner fades in over 0.12s with no rise")
	_at(intro, 1.39)
	_check(is_equal_approx(_panel.scroll_offset(), opening), "Reduced motion keeps the opening view until the cut")
	_at(intro, 1.40)
	var boss: float = _panel.intro_boss_scroll(Graph.section(_host.get("_run_state"), 0)["boss"])
	_check(boss > opening and is_equal_approx(_panel.scroll_offset(), boss), "Reduced motion cuts to the dragon at 1.40")
	_at(intro, 2.39)
	_check(is_equal_approx(_panel.scroll_offset(), boss), "Reduced motion holds on the dragon")
	_at(intro, 2.40)
	_check(not _panel.intro_input_locked() and is_equal_approx(_panel.scroll_offset(), opening), "Reduced motion cuts back and unlocks at 2.40")
	_check_event({"section_index": 0, "skipped": false, "elapsed_seconds": 2.40, "reduced_motion": true, "after_transition": false})
	if tally == _failures: print("FIM02 TIMELINE reduced end=2.40 cuts=2 PASS")
	await process_frame

func _test_transition() -> void:
	var tally: int = _failures
	_set_motion(false)
	var state: Dictionary = TransitionSuite.fixture()
	state[Run.MAP_INTRO_SECTIONS_KEY] = TypedArrays.integers([0])
	await TransitionSuite.install(self, _host, state)
	var button: Button = _host.find_child("DragonRewardContinue", true, false)
	if not _check(button != null, "Section I dragon reward has its live Continue button"): return
	button.pressed.emit()
	var transition: Node = _host.get("_section_transition")
	if not _check(is_instance_valid(transition), "Continue starts the real between-sections card"): return
	transition.set_process(false)
	transition.advance(2.60)
	var intro: Node = _panel.get_node_or_null("SectionMapIntro")
	if not _check(intro != null and intro.get("_banner") == null and _panel.viewed_section == 1, "Card opens the new section with no map banner"): return
	intro.set_process(false)
	var opening: float = _panel.scroll_offset()
	_at(intro, 0.40)
	transition.advance(0.40 + EPSILON)
	_check(is_equal_approx(_panel.scroll_offset(), opening) and _panel.intro_input_locked(), "Crossfade stays at the opening view with input locked")
	_at(intro, 1.70)
	var target: float = _panel.intro_boss_scroll(Graph.section(_host.get("_run_state"), 1)["boss"])
	_check(target > opening and is_equal_approx(_panel.scroll_offset(), target), "Section II reaches the dragon at 1.70")
	_at(intro, 2.40)
	_check(is_equal_approx(_panel.scroll_offset(), target), "Section II holds through 2.40")
	_at(intro, 3.30)
	_check(not _panel.intro_input_locked() and is_equal_approx(_panel.scroll_offset(), opening), "Section II restores its opening view at 3.30")
	_check_event({"section_index": 1, "skipped": false, "elapsed_seconds": 3.30, "reduced_motion": false, "after_transition": true})
	_panel.select_section(0)
	_check(_panel.viewed_section == 0 and not _panel.intro_input_locked(), "Browsing history does not start an intro")
	var legacy: Dictionary = (_host.get("_run_state") as Dictionary).duplicate(true)
	legacy.erase(Run.MAP_INTRO_SECTIONS_KEY)
	_check(_engine.repair_loaded_run_state(legacy)[Run.MAP_INTRO_SECTIONS_KEY] == [0, 1], "A missing intro history in Section II marks both reached sections")
	_check(is_equal_approx(Intro.duration(true, true), 1.40) and Intro.scroll_progress_at(0.39, true, true) == 0.0 and Intro.scroll_progress_at(0.40, true, true) == 1.0 and Intro.scroll_progress_at(1.40, true, true) == 0.0, "Reduced motion after a card cuts at 0.40 and 1.40")
	if tally == _failures: print("FIM02 TIMELINE after_transition end=3.30 PASS")

func _check_event(expected: Dictionary) -> void:
	var count: int = 0
	for row: Dictionary in Analytics.load_all_events():
		if row.get("event_type") != "section_map_intro": continue
		var payload: Dictionary = row.get("payload", {})
		# The JSON reader decodes both integer and fractional numbers as floats.
		if payload.has("section_index"): payload["section_index"] = int(payload["section_index"])
		if payload == expected: count += 1
	_check(count == 1, "One local analytics event for %s" % expected)

func _check(ok: bool, message: String) -> bool:
	if not ok:
		_failures += 1
		push_error("FIM02 " + message)
	return ok
