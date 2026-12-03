extends SceneTree
## Stage the production RunScene by resuming a generated ordinary combat save.

const Run = preload("res://scripts/run_engine.gd")
const RunScene = preload("res://scripts/run_scene.gd")
const Scene = preload("res://scenes/run_scene.tscn")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Clock = preload("res://scripts/presentation_clock.gd")
const SIZE := Vector2i(1920, 1080)
const UI_SCALE := 1.0
const SEED := 1
const HERO := Vector2i(3, 5)
const ENEMY := Vector2i(4, 3)
const PARKED_POINTER := Vector2(960, 100)
const WAIT_MSEC := 8000
const SETTLE_FRAMES := 3
const FULL_HAND := ["quick_stab", "guarded_step", "rallying_breath", "stormstring_shot", "flowing_step", "sidestep_slash", "quick_stab"]

var canvas: SubViewport
var scene: RunScene
var base: Dictionary
var dry: bool
var failures: int = 0

class HeadlessDraw extends Node:
	func _process(_delta: float) -> void:
		RenderingServer.frame_post_draw.emit()

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	await process_frame
	await _run()

func _run() -> void:
	_finish()

func _start() -> bool:
	dry = DisplayServer.get_name() == "headless"
	var profile: Dictionary = Tutorial.complete_tutorial(Store.default_data())
	var engine := Run.new()
	var run: Dictionary = engine.create_new_run(SEED, profile)
	for room: Vector2i in engine.available_moves(run):
		if engine.room_metadata(run, room).get("type") != "combat": continue
		base = engine.move_to_room(run, room)
		if base.get("mode") == "combat": break
	if not _check(base.get("mode") == "combat", "generated an ordinary fight"): return false
	var state: Dictionary = base["combat_state"]
	if not _check(not state["enemies"].is_empty(), "generated a real enemy"): return false
	var enemy: Dictionary = state["enemies"][0]
	var enemies: Array[Dictionary] = [enemy]
	state["enemies"] = enemies
	for key: String in ["terrain", "traps"]:
		(state[key] as Array).clear()
	state["player"]["pos"] = HERO
	enemy["pos"] = ENEMY

	Settings.set_storage_path("user://fel85-settings.json")
	Store.set_storage_path("user://fel85-profile.json")
	Store.set_run_storage_path("user://fel85-run.save")
	Analytics.set_storage_dir("user://fel85-analytics")
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = UI_SCALE
	if not _check(Settings.save_settings(settings) and Store.save_data(profile), "isolated settings and profile"): return false
	Settings.apply_settings(settings, root, false)
	root.size = SIZE
	canvas = SubViewport.new()
	canvas.size = SIZE
	canvas.disable_3d = true
	canvas.msaa_2d = root.msaa_2d
	canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED if dry else SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	if dry:
		var draw := HeadlessDraw.new()
		draw.process_priority = 1000
		canvas.add_child(draw)
	if not _check(Store.save_run_state(_run_with_hand(FULL_HAND)), "saved staged fight"): return false
	root.set_meta("labyrinth_resume_saved_run", true)
	scene = Scene.instantiate()
	canvas.add_child(scene)
	var ready: bool = await _wait(_scene_ready)
	return _check(ready and scene._run_state.get("mode") == "combat" and scene.board_view.is_visible_in_tree()
		and canvas.size == SIZE and is_equal_approx(Typography.ui_scale(scene), UI_SCALE), "live combat at 1920x1080 and 100% UI scale")

func _scene_ready() -> bool:
	return scene.initial_presentation_is_ready() and not scene._animation_lock

func _run_with_hand(cards: Array) -> Dictionary:
	var run: Dictionary = base.duplicate(true)
	var deck: Dictionary = run["combat_state"]["deck"]
	var hand: Array[String]
	hand.assign(cards)
	deck["hand"] = hand
	deck.erase("hand_uids")
	return run

func _load(run: Dictionary, reduced: bool = false) -> void:
	root.get_node("InputRouter").set_modality("pointer")
	_motion(PARKED_POINTER)
	scene._settings["reduced_motion"] = reduced
	scene._load_run_state(run)
	await _settle()

func _card(index: int) -> CardWidget:
	return scene._hand_card_control(index) as CardWidget

func _card_point(index: int) -> Vector2:
	var card: CardWidget = _card(index)
	return card.get_global_transform_with_canvas() * (card.size * 0.5)

func _motion(point: Vector2, from: Vector2 = PARKED_POINTER, dragging: bool = false) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	motion.relative = point - from
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT if dragging else 0
	canvas.push_input(motion, true)

func _button(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	canvas.push_input(event, true)

func _settle() -> void:
	for _frame: int in range(SETTLE_FRAMES):
		await process_frame

func _wait(condition: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	return condition.call()

func _check(ok: bool, description: String) -> bool:
	if not ok:
		failures += 1
		printerr("FEL85 FAIL " + description)
	return ok

func _finish() -> void:
	if is_instance_valid(scene):
		scene.queue_free()
		await _settle()
	if is_instance_valid(canvas):
		canvas.queue_free()
		await _settle()
	Clock.release_shutdown_callables()
	print("FEL85 ", "PASS" if failures == 0 else "FAIL", " (", failures, " failures)")
	quit(0 if failures == 0 else 1)
