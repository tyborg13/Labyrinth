extends SceneTree
## Seed and Crawler fixture distilled from qa-151 actions/diagnostics decision 3.

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Bindings = preload("res://scripts/key_bindings.gd")

const SIZE := Vector2i(1920, 1080)
const SEED := 151201
const FIXTURE_DECISION := 3
const FPS := 120
const HEADLESS_TIME_SCALE := 4.0
const WAIT_FRAMES := 7200
const SETTLE_FRAMES := 50
const SIDE := 9
const HEALTH := 36
const HERO := Vector2i(4, 4)
const FIRST_TILE := Vector2i(4, 5)
const SECOND_TILE := Vector2i(4, 6)
const CAPTURE_DIR := "user://probes/qa152_undo"

var _scene: Control
var _button: Button
var _native: bool
var _failures: int = 0

func _initialize() -> void:
	Runtime.apply_from_environment()
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["combat_speed"] = Settings.COMBAT_FASTEST
	Settings.save_settings(settings)
	Store.save_data(Tutorial.complete_tutorial(Store.load_data()))
	root.set_meta("labyrinth_performance_probe_seed", SEED)
	root.mode = Window.MODE_WINDOWED
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.gui_embed_subwindows = true
	root.content_scale_size = SIZE
	root.size = SIZE
	_native = DisplayServer.get_name() != "headless"
	if _native:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CAPTURE_DIR))
	else:
		process_frame.connect(_headless_frame)
	Engine.max_fps = FPS
	Engine.time_scale = 1.0 if _native else HEADLESS_TIME_SCALE
	_run.call_deferred()

func _headless_frame() -> void:
	RenderingServer.frame_pre_draw.emit()
	RenderingServer.frame_post_draw.emit()

func _setup_fixture() -> bool:
	_scene = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	root.add_child(_scene)
	current_scene = _scene
	var ready: bool = false
	for frame: int in range(WAIT_FRAMES):
		if _scene.initial_presentation_is_ready():
			ready = true
			break
		await process_frame
	if not ready:
		push_error("QA152 UNDO fixture startup timed out")
		return false
	_install()
	_button = _scene.get("_movement_undo_button")
	if not await _settle():
		push_error("QA152 UNDO fixture install timed out")
		return false
	return true

func _run() -> void:
	if not await _setup_fixture():
		quit(2)
		return
	_sample("empty_history", false, HERO)
	await _capture("00_empty_history")

	await _walk(HERO, FIRST_TILE, "first_walk")
	await _capture("01_first_live_walk")
	await _walk(FIRST_TILE, SECOND_TILE, "second_walk")
	await _capture("02_second_live_walk")
	await _undo("first_undo", true, FIRST_TILE)
	await _capture("03_first_live_undo")
	await _undo("last_undo", false, HERO)
	await _capture("04_empty_after_undo")

	_scene.queue_free()
	await process_frame
	print("QA152 UNDO RESULT: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)

func _install() -> void:
	var run: Dictionary = _scene._run_state.duplicate(true)
	var grid: Array = []
	for y: int in range(SIDE):
		var row: Array = []
		for x: int in range(SIDE):
			row.append("wall" if x in [0, SIDE - 1] or y in [0, SIDE - 1] else "stone")
		grid.append(row)
	var layout := {"coord": run.get("current_room", Vector2i.ZERO), "type": "combat",
		"grid": grid, "player_start": HERO, "terrain": [], "loot": [], "traps": [],
		"enemies": [{"id": 1, "type": "crawler", "pos": Vector2i(5, 4), "hp": HEALTH, "max_hp": HEALTH, "block": 0},
			{"id": 2, "type": "crawler", "pos": Vector2i(3, 3), "hp": HEALTH, "max_hp": HEALTH, "block": 0}]}
	var hand: Array[String] = ["quick_stab", "brace", "pale_spark", "clockwork_mark", "quick_stab", "overclock", "whirlwind_slash"]
	var combat: Dictionary = Combat.new().create_combat(SEED + FIXTURE_DECISION, layout,
		{"hp": HEALTH, "max_hp": HEALTH, "deck_cards": hand, "hand_size": hand.size(), "relics": []})
	combat["deck"]["hand"] = hand
	combat["deck"]["draw"] = ["overclock", "pale_spark", "quick_stab", "brace", "quick_stab", "pale_spark", "brace"]
	combat["deck"]["discard"] = []
	combat["umbra"]["radius"] = 99
	run["mode"] = "combat"
	run["combat_state"] = combat
	run["current_room_layout"] = layout
	run["player_hp"] = HEALTH
	run["player_max_hp"] = HEALTH
	_scene._load_run_state(run)
	_scene._close_dialogue()

func _settle() -> bool:
	var stable: int = 0
	for frame: int in range(WAIT_FRAMES):
		await process_frame
		if _scene._animation_lock or _scene._hand_layout_pending_revision >= 0:
			stable = 0
		else:
			stable += 1
			if stable >= SETTLE_FRAMES: return true
	return false

func _walk(origin: Vector2i, destination: Vector2i, label: String) -> void:
	_scene._on_board_tile_clicked(origin)
	_scene._on_board_tile_clicked(destination)
	await _sample_action(label, true, destination)

func _undo(label: String, history_left: bool, destination: Vector2i) -> void:
	var code: Key = Bindings.physical_key(Bindings.UNDO_WALK)
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event, true)
	await _sample_action(label, history_left, destination)

func _sample_action(label: String, expected: bool, tile: Vector2i) -> void:
	if not _scene._animation_lock:
		_failures += 1
		print("QA152 UNDO action did not start case=%s" % label)
		return
	# Check the lock edge immediately and through every observed playback frame.
	var locked_hidden: bool = not _button.is_visible_in_tree() and not _button.undo_available()
	for frame: int in range(WAIT_FRAMES):
		await process_frame
		if not _scene._animation_lock:
			print("QA152 UNDO locked_hidden=%s case=%s" % [locked_hidden, label])
			if not locked_hidden: _failures += 1
			_sample("first_live_frame", expected, tile, label)
			return
		locked_hidden = locked_hidden and not _button.is_visible_in_tree() and not _button.undo_available()
	_failures += 1
	print("QA152 UNDO input unlock timed out case=%s" % label)

func _sample(boundary: String, expected: bool, tile: Vector2i, label: String = "") -> void:
	var visible: bool = _button.is_visible_in_tree()
	var usable: bool = _button.undo_available()
	var meter: bool = _scene._movement_meter.is_visible_in_tree()
	var position: Vector2i = _scene._combat_state["player"]["pos"]
	print("QA152 UNDO %s visible=%s usable=%s case=%s meter=%s tile=%s expected=%s" % [
		boundary, visible, usable, label if not label.is_empty() else boundary, meter, position, expected])
	if visible != expected or usable != expected or not meter or position != tile:
		_failures += 1

func _capture(name: String) -> void:
	if not _native: return
	await RenderingServer.frame_post_draw
	var frame: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(CAPTURE_DIR.path_join(name + ".png"))
	if frame.get_size() != SIZE or frame.save_png(path) != OK:
		_failures += 1
		push_error("QA152 UNDO capture failed: " + path)
	else:
		print("QA152 UNDO CAPTURE: " + path)
