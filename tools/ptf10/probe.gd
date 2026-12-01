extends SceneTree

const Events = preload("event_checks.gd")
const Hearth = preload("res://tests/suites/ember_hearth_suite.gd")
const HearthScene = preload("res://tests/fixtures/ember_hearth_run_scene.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Graph = preload("res://scripts/section_map_graph.gd")

const HEARTH_FIXTURE_SEED: int = 721
const HEARTH_FIXTURE_ROOM := Vector2i(-3, 3)
const HEARTH_FIXTURE_HP: int = 20
const HEARTH_FIXTURE_MAX_HP: int = 24
const HEARTH_FIXTURE_EMBERS: int = 180
const READY_LIMIT_MSEC: int = 10000
const NO_POINTER := Vector2(1, 1)
const HERO_KEY: String = "player"
const HEARTH_SOURCE: String = "hearth"

var _canvas: SubViewport
var _capture_dir: String
var _baseline: bool
var _failures: Array[String]
var _cases: int = 0

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_baseline = args.has("--baseline")
	var capture_index: int = args.find("--capture")
	if capture_index >= 0 and capture_index + 1 < args.size():
		_capture_dir = args[capture_index + 1]
	if DisplayServer.get_name() == "headless":
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	_run.call_deferred()

func _run() -> void:
	if not _capture_dir.is_empty():
		if DisplayServer.get_name() == "headless":
			push_error("PTF10 capture requires the real renderer.")
			quit(1)
			return
		DirAccess.make_dir_recursive_absolute(_capture_dir)
	Settings.set_storage_path("user://ptf10_settings.json")
	Store.set_storage_path("user://ptf10_profile.json")
	Store.set_run_storage_path("user://ptf10_run.save")
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["board_health_bars"] = Settings.BOARD_HEALTH_CONTEXTUAL
	Settings.save_settings(settings)
	Settings.apply_settings(settings, root, false)
	root.content_scale_size = Events.PROOF_SIZE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size = Events.PROOF_SIZE
	_canvas = SubViewport.new()
	_canvas.size = Events.PROOF_SIZE
	_canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_canvas)

	await _hearth(false)
	if _capture_dir.is_empty():
		await _hearth(true)
		await _headless_events()
	else:
		await _capture_door()
		print(_capture_dir)

	_canvas.queue_free()
	await process_frame
	for failure: String in _failures: push_error(failure)
	if _failures.is_empty():
		print("PTF10 PASS cases=%d" % _cases)
	else:
		print("PTF10 FAIL cases=%d failures=%d" % [_cases, _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func _hearth(controller: bool) -> void:
	var scene: Control = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	scene.set_script(HearthScene)
	_canvas.add_child(scene)
	await process_frame
	var state: Dictionary = _hearth_fixture()
	scene.call("_load_run_state", state)
	var board: Control = scene.get("board_view")
	var plates: RefCounted = board.plate_visibility
	var input: String = "controller" if controller else "mouse"
	var arrived: Dictionary = board.combat_state.get("player", {})
	var opacity: float = plates.opacity(HERO_KEY)
	print("PTF10 HEARTH arrive hero_plate_opacity=%.2f pinned=%s input=%s" % [opacity, _pinned(board), input])
	_expect(state.get("mode") == "campfire" and arrived.get("hp") == HEARTH_FIXTURE_HP, "Production setup presents the wounded hero in a hearth")
	_expect(is_equal_approx(Typography.ui_scale(scene), 1.0), "Hearth is at 100% UI scale")
	if not _baseline:
		_expect(is_equal_approx(opacity, 1.0) and _pinned(board), "The first board submission shows the fully opaque pinned plate")
	await Hearth.wait_ready(self)
	if not _capture_dir.is_empty(): await _capture("hearth_arrive.png")
	if controller:
		var panel: Control = Hearth.panel(scene, 0)
		panel.grab_focus()
		var accept := InputEventJoypadButton.new()
		accept.button_index = JOY_BUTTON_A
		accept.pressed = true
		scene.call("_on_campfire_choice_gui_input", accept, "linger", panel, panel.get_meta("choice_accent"))
	else:
		Hearth.activate(scene, 0)
	var deadline: int = Time.get_ticks_msec() + READY_LIMIT_MSEC
	while int(board.combat_state.get("player", {}).get("hp", 0)) <= HEARTH_FIXTURE_HP and Time.get_ticks_msec() < deadline:
		await process_frame
	var hero: Dictionary = board.combat_state.get("player", {})
	var tracked: Dictionary = board.health_ghost_tracker.sample(HERO_KEY)
	var shown: bool = is_equal_approx(plates.opacity(HERO_KEY), 1.0)
	print("PTF10 HEARTH after_linger hp=%d/%d shown=%s input=%s" % [hero.get("hp", 0), hero.get("max_hp", 0), shown, input])
	_expect(hero.get("hp", 0) > HEARTH_FIXTURE_HP and hero.get("hp") == scene.get("_run_state").get("player_hp"), "Linger's committed Health reaches the board")
	_expect(tracked.get("heal_range", Vector2.ZERO) == Vector2(HEARTH_FIXTURE_HP, hero.get("hp", 0)), "Existing Health change animation receives the healed range")
	_expect(float(tracked.get("heal_flash", 0.0)) > 0.0, "Existing Health change animation is active")
	if not _baseline: _expect(shown and _pinned(board), "The plate stays fully shown while Linger animates")
	if not _capture_dir.is_empty(): await _capture("hearth_after_linger.png")

	await Hearth.wait_finished(self, scene)
	if not _baseline:
		_expect(_pinned(board) and is_equal_approx(plates.opacity(HERO_KEY), 1.0), "The choice has settled and the hero is still pinned in the hearth")
	if _capture_dir.is_empty():
		var next: Dictionary = _next_fight(scene.get("_run_state"))
		_expect(not next.is_empty(), "The hearth has a real adjacent fight")
		if not next.is_empty():
			scene.call("_load_run_state", next)
			_expect(scene.get("_run_state").get("mode") == "combat", "Next fight is presented through production load")
			print("PTF10 HEARTH next_fight pinned=%s input=%s" % [_pinned(board), input])
			_expect(not _pinned(board), "Next fight releases the hearth source")
			_expect(is_zero_approx(plates.opacity(HERO_KEY)), "Next fight starts with the contextual plate hidden")
	scene.queue_free()
	await process_frame

func _pinned(board: Control) -> bool:
	return board.plate_visibility.external_keys.get(HERO_KEY, {}).has(HEARTH_SOURCE)

func _hearth_fixture() -> Dictionary:
	var engine := Events.Run.new()
	var progression: Dictionary = Store.set_embers(Store.default_data(), HEARTH_FIXTURE_EMBERS)
	var state: Dictionary = engine.create_new_run(HEARTH_FIXTURE_SEED, progression)
	var room: Dictionary = Graph.room(state, HEARTH_FIXTURE_ROOM)
	_expect(room.get("type") == "campfire", "Fixture coordinate is an authored hearth on the generated route")
	state["current_room"] = HEARTH_FIXTURE_ROOM
	room["revealed"] = true
	room["visited"] = true
	room["cleared"] = true
	Graph.refresh_knowledge(state)
	state["current_room_layout"] = engine.call("_display_layout_for_room", HEARTH_FIXTURE_SEED, room, Vector2i.RIGHT)
	state["mode"] = "campfire"
	state["player_hp"] = HEARTH_FIXTURE_HP
	state["player_max_hp"] = HEARTH_FIXTURE_MAX_HP
	return state

func _next_fight(state: Dictionary) -> Dictionary:
	var engine := Events.Run.new()
	for move: Vector2i in engine.available_moves(state):
		var next: Dictionary = engine.move_to_room(state, move)
		if next.get("mode") == "combat": return next
	return {}

func _headless_events() -> void:
	var view := Events.View.new()
	_canvas.add_child(view)
	var defects: Array[String]
	for inventory: String in Events.INVENTORIES:
		var count: int = await Events.door_rows(view, inventory, defects)
		_cases += count
	var audited: int = await Events.audit(view, defects)
	print("PTF10 EVENTS audited=%d defects=%s" % [audited, JSON.stringify(defects)])
	_cases += audited
	if not _baseline: _expect(defects.is_empty(), "All audited rows are visible, ordered, concrete and inspectable: " + JSON.stringify(defects))
	view.queue_free()
	await process_frame

func _capture_door() -> void:
	var view := Events.View.new()
	_canvas.add_child(view)
	_expect(is_equal_approx(Typography.ui_scale(view), 1.0), "Event is at 100% UI scale")
	for inventory: String in Events.INVENTORIES:
		await Events.present(view, Events.door_state(inventory), false)
		var deadline: int = Time.get_ticks_msec() + READY_LIMIT_MSEC
		while view.hover_preview.preparation_snapshot()["active"] and Time.get_ticks_msec() < deadline:
			await process_frame
		_expect(not view.hover_preview.preparation_snapshot()["active"], "Native reward stage preparation completed")
		_expect(view.fit_report().is_empty(), "Hungry Door fits at 1920×1080 in " + inventory)
		await Events.pointer(view, NO_POINTER)
		_expect(Events.shown(view).is_empty(), "Rest image has no reward preview in " + inventory)
		await _capture("door_%s_rest.png" % inventory)
		for choice: Button in view.choices:
			var gain_index: int = 0
			for row: RichTextLabel in choice.rows:
				if not row.get_parsed_text().begins_with("Gain "): continue
				gain_index += 1
				await Events.pointer(view, Events.row_point(row))
				await create_timer(view.hover_preview.Separation.FADE_IN_SECONDS).timeout
				if not _baseline:
					var expected: String = ""
					if choice.available:
						var line: Dictionary = row.get_meta("event_preview")
						expected = "gain:ember" if line["kind"] == "plain" else "%s:%s" % [line["kind"], ",".join(line["ids"])]
					_expect(Events.shown(view) == expected, "Hover image matches " + row.get_parsed_text())
				await _capture("door_%s_%s_gain_%d.png" % [inventory, choice.choice_id, gain_index])
	view.queue_free()
	await process_frame

func _capture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = _canvas.get_texture().get_image()
	_expect(image.get_size() == Events.PROOF_SIZE and image.save_png(_capture_dir.path_join(filename)) == OK, "Capture writes " + filename)

func _expect(ok: bool, message: String) -> void:
	_cases += 1
	if not ok: _failures.append(message)
