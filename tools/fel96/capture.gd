extends SceneTree

const View = preload("res://scripts/event_view.gd")
const Fixtures = preload("res://tests/suites/event_view_suite.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const SIZE: Vector2i = Vector2i(1920, 1080)
const UI_SCALE: float = 1.0
const HELD_EMBERS: int = 35
const MAX_HEALTH: int = 24
const INJURED_HEALTH: int = 18
const SETTLE_FRAMES: int = 2
const OUTPUT: String = "user://fel96-surgeon"
const FULL_REASON: String = "Your Health is full."

var _viewport: SubViewport
var _view: Control
var _requests: Array[String]
var _failures: int = 0


func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()


func _run() -> void:
	Settings.set_storage_path("user://fel96-capture-settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = UI_SCALE
	Settings.save_settings(settings)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = SIZE
	root.content_scale_factor = UI_SCALE
	root.size = SIZE
	_viewport = SubViewport.new()
	_viewport.size = SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_view = View.new()
	_view.size = Vector2(SIZE)
	_viewport.add_child(_view)
	_view.choice_requested.connect(func(id: String) -> void: _requests.append(id))

	var state: Dictionary = Fixtures.fixture("patient_surgeon")
	state["player_max_hp"] = MAX_HEALTH
	state["player_hp"] = MAX_HEALTH
	state["held_embers"] = HELD_EMBERS
	state["unbanked_embers"] = HELD_EMBERS
	_present(state)
	_check_full_health()
	await _capture("surgeon_full_health.png")

	state["player_hp"] = INJURED_HEALTH
	_present(state)
	var stitches: Button = _view.choices[0]
	var preview: Array[Dictionary] = _view.cached_preview_lines("stitches")
	_expect(stitches.choice_id == "stitches" and stitches.available and stitches.tooltip_text.is_empty(), "Stitches become available with no block reason at 18/24 Health")
	_expect(preview.size() == 2 and preview[0].get("amount") == -HELD_EMBERS and preview[1].get("amount") == MAX_HEALTH - INJURED_HEALTH, "Available stitches preview shows the payment and actual heal")
	_expect(_view.focused_choice_index() == 0, "Initial focus returns to available stitches")
	await _capture("surgeon_injured.png")
	_expect(_view.handle_input(_first_choice_key()) and _requests == ["stitches"], "The same number key activates stitches when available")

	_viewport.free()
	print("FEL96 Surgeon capture: %d failures" % _failures)
	quit(int(_failures > 0))


func _present(state: Dictionary) -> void:
	_view.present(state, true)
	_view.finish_animation_for_test()


func _check_full_health() -> void:
	var stitches: Button = _view.choices[0]
	var reason: RichTextLabel = stitches.rows.back()
	_expect(stitches.choice_id == "stitches" and not stitches.available and stitches.get_meta("key_number") == 1, "Stitches retain choice slot 1 while unavailable")
	_expect(stitches.tooltip_text == FULL_REASON and reason.get_parsed_text() == FULL_REASON, "The unavailable plate shows the exact full-Health reason")
	_expect(stitches.plate.modulate.a < _view.choices[1].plate.modulate.a, "Stitches use the standard dimmed plate")
	_expect(_view.focused_choice_index() == 1, "Initial focus skips unavailable stitches")
	_view.move_focus(-1)
	_expect(_view.focused_choice_index() == 0, "Navigation can still focus the unavailable plate")
	stitches.pressed.emit()
	_expect(_requests.is_empty(), "Click signal cannot commit unavailable stitches")
	_expect(_view.handle_input(_first_choice_key()) and _requests.is_empty(), "Number key cannot commit unavailable stitches")
	var confirm := InputEventJoypadButton.new()
	confirm.button_index = JOY_BUTTON_A
	confirm.pressed = true
	_expect(_view.handle_input(confirm) and _requests.is_empty(), "Controller A cannot commit focused unavailable stitches")


func _first_choice_key() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_1
	key.pressed = true
	return key


func _capture(filename: String) -> void:
	for _frame: int in range(SETTLE_FRAMES): await process_frame
	_expect(_view.fit_report().is_empty(), "Event view fits for " + filename)
	if DisplayServer.get_name() == "headless":
		print("FEL96 capture semantics: " + filename)
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var path: String = OUTPUT.path_join(filename)
	var frame: Image = _viewport.get_texture().get_image()
	_expect(frame.get_size() == SIZE and frame.save_png(path) == OK, "Saved " + filename)
	print(ProjectSettings.globalize_path(path))


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		printerr("FEL96 CAPTURE FAIL: " + message)
