extends SceneTree
## Actor-anchor and unmodified-title witnesses using the existing resolver fixture.
const Callouts = preload("res://scripts/intent_callouts.gd")
const Suite = preload("res://tests/suites/enemy_no_action_suite.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Identity = preload("res://scripts/enemy_identity.gd")
const Run = preload("res://scripts/run_engine.gd")
const Size := Vector2i(1920, 1080)
const SETTLE_FRAMES: int = 8
const SAMPLE_TIMEOUT_MSEC: int = 6000
const BOSS_TYPE := "noctyrax"
const OTHER_ACTOR := "enemy_2"
const OUTPUT := "user://probes/fel55"
const CASES := {"same_actor": "out_of_range", "other_actor": "immobilized", "boss_actor": "immobilized", "frozen_drawn": "frozen"}

var _scene: Control
var _banner: Label
var _reason: Control
var _canvas: SubViewport
var _done: bool = false
var _combat := Suite.Combat.new()

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	Settings.apply_settings(settings, root, false)
	root.size = Size
	root.content_scale_size = Size
	root.content_scale_factor = 1.0
	_canvas = SubViewport.new()
	_canvas.size = Size
	_canvas.msaa_2d = root.msaa_2d
	_canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_canvas)
	_scene = load("res://scenes/run_scene.tscn").instantiate()
	_canvas.add_child(_scene)
	await _settle()
	_scene.call("_load_run_state", Run.new().create_new_run(Suite.FIXTURE_SEED, Store.default_data()))
	await _settle()
	_banner = _scene.get("action_banner")
	var report: PackedStringArray
	var all_passed: bool = true
	for key: String in CASES:
		var passed: bool = await _test_case(key, CASES[key])
		all_passed = all_passed and passed
		report.append("%s=%s" % [key, "PASS" if passed else "FAIL"])
	print("FEL55 PAIR " + " ".join(report))
	_canvas.queue_free()
	await process_frame
	quit(0 if all_passed else 1)

func _test_case(key: String, reason_id: String) -> bool:
	var state: Dictionary = Suite.state_for(_combat, reason_id)
	if key == "boss_actor": state["enemies"][0]["type"] = BOSS_TYPE
	var run: Dictionary = (_scene.get("_run_state") as Dictionary).duplicate(true)
	run.merge({"mode": "combat", "current_room": Vector2i(1, 0), "current_room_layout": Suite.layout(), "combat_state": state}, true)
	_scene.set("_run_state", run)
	_scene.set("_combat_state", state.duplicate(true))
	_scene.set("_animation_lock", true)
	_scene.get("_intent_callouts").set("_announced", {})
	_scene.call("_mark_combat_preview_state_changed")
	_scene.call("_refresh_ui")
	await _settle()
	var actor_name: String = Identity.display_name(state["enemies"][0])
	var move_name: String = state["enemies"][0]["intent"]["name"]
	var same_actor: bool = key in ["same_actor", "frozen_drawn"]
	_scene.get("_hero_facing").set("enemy_step", {"actor_key": "enemy_1" if same_actor else OTHER_ACTOR})
	var title: String = "%s: %s" % [actor_name, "Frozen" if key == "frozen_drawn" else move_name] if same_actor else "Stone Warden: Brace"
	_scene.call("_set_action_banner", title)
	var previous_rect: Rect2 = _banner.get_global_rect()
	var phase: Dictionary = Suite.resolve(_combat, state)
	var entries: Array[Dictionary] = Suite.entries(Suite.callout_steps(_combat, state, phase))
	if entries.size() != 1: return false
	_done = false
	_play(state, entries[0])
	_reason = Callouts.overlay(_scene)
	var deadline: int = Time.get_ticks_msec() + SAMPLE_TIMEOUT_MSEC
	while _reason.layout.is_empty() and not _done and Time.get_ticks_msec() < deadline: await process_frame
	var layout: Dictionary = _reason.layout
	if layout.is_empty(): return false
	var reason_rect: Rect2 = layout["rect"]
	var actor: Rect2 = layout["body"]
	var anchor: Rect2 = layout["anchor"]
	var clamps: Array = layout["clamps"]
	var valid: bool = _banner.text == title and _banner.get_global_rect() == previous_rect
	valid = valid and layout["entry"]["text"] == Suite.EXPECTED[reason_id]
	if not clamps.has("top"): valid = valid and is_equal_approx(anchor.position.y - reason_rect.end.y, 6.0)
	if not clamps.has("left") and not clamps.has("right"):
		valid = valid and is_equal_approx(reason_rect.get_center().x, actor.get_center().x)
	if key == "boss_actor":
		var boss: Control = _scene.get("_boss_health_overlay")
		var local: Transform2D = _reason.get_global_transform_with_canvas().affine_inverse()
		var boss_rect: Rect2 = local * boss.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, boss.size)
		var gap: float = reason_rect.position.y - boss_rect.end.y
		valid = valid and boss.is_visible_in_tree() and clamps.has("top") and gap >= 6.0
		print("FEL55 BOSS actor=%s reason=%s clamp=%s gap_to_boss_bar_px=%.3f" % [actor_name, layout["entry"]["text"], "+".join(clamps), gap])
	elif not clamps.is_empty():
		print("FEL55 CLAMP fixture=pair case=%s actor=%s reason=%s edges=%s" % [key, actor_name, layout["entry"]["text"], "+".join(clamps)])
	if valid and DisplayServer.get_name() != "headless": valid = await _capture(key)
	while not _done and Time.get_ticks_msec() < deadline:
		valid = valid and _banner.text == title and _banner.get_global_rect() == previous_rect
		await process_frame
	return valid and _done and not _reason.visible

func _play(state: Dictionary, entry: Dictionary) -> void:
	await Callouts.play(_scene, state, entry)
	_done = true

func _settle() -> void:
	for _frame: int in range(SETTLE_FRAMES): await process_frame

func _capture(key: String) -> bool:
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(OUTPUT)
	DirAccess.make_dir_recursive_absolute(path)
	var image: Image = _canvas.get_texture().get_image()
	var filename: String = path.path_join(key + ".png")
	print(filename)
	return image != null and image.get_size() == Size and image.save_png(filename) == OK
