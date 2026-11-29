extends SceneTree

const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Run = preload("res://scripts/run_engine.gd")
const Tutorials = preload("res://scripts/contextual_combat_tutorial.gd")
const VIEWPORT := Vector2i(1920, 1080)
const UI_SCALE: float = 1.0
const SETTLE_FRAMES: int = 8
const OUTPUT_DIR: String = "user://probes/qa153"

var viewport: SubViewport
var _capture_ok: bool = true

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	Store.set_storage_path("user://qa153-profile.json")
	Store.set_run_storage_path("user://qa153-run.save")
	Settings.set_storage_path("user://qa153-settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = "windowed"
	settings["ui_scale"] = UI_SCALE
	settings["reduced_motion"] = true
	settings["sfx_volume"] = 0.0
	settings["music_volume"] = 0.0
	settings["board_health_bars"] = Settings.BOARD_HEALTH_ALWAYS
	Settings.save_settings(settings)
	Settings.apply_settings(settings, root, false)
	root.mode = Window.MODE_WINDOWED
	root.content_scale_size = VIEWPORT
	root.size = VIEWPORT
	viewport = SubViewport.new()
	viewport.size = VIEWPORT
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	await _prove()

func _prove() -> void:
	pass

func _new_run(seed_value: int) -> Control:
	var scene: Control = preload("res://scenes/run_scene.tscn").instantiate()
	viewport.add_child(scene)
	await _settle()
	var profile: Dictionary = Store.default_data()
	for prompt: String in Tutorials.prompt_ids():
		profile = Tutorials.resolve_progression(profile, prompt)
	scene._progression = profile
	scene._load_run_state(Run.new().create_new_run(seed_value, profile))
	await _settle()
	return scene

func _install_combat(scene: Control, state: Dictionary, layout: Dictionary) -> void:
	var run_state: Dictionary = scene._run_state
	run_state["mode"] = "combat"
	run_state["combat_state"] = state
	run_state["current_room"] = state["room_coord"]
	run_state["current_room_layout"] = layout
	scene._combat_state = state
	scene._mark_combat_preview_state_changed()
	scene._reset_card_resolution()
	scene._refresh_ui()

func _settle() -> void:
	for frame: int in range(SETTLE_FRAMES): await process_frame

func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var path: String = OUTPUT_DIR.path_join(name + ".png")
	var dir_error: int = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	var image: Image = viewport.get_texture().get_image()
	if dir_error != OK or image == null or image.get_size() != VIEWPORT or image.save_png(path) != OK:
		_capture_ok = false
		print("QA153 CAPTURE ERROR ", path)
	else:
		print("QA153 CAPTURE ", ProjectSettings.globalize_path(path))

func _finish(case_number: int, fixture_valid: bool, passed: bool, evidence: String) -> void:
	viewport.queue_free()
	await process_frame
	if not fixture_valid or not _capture_ok:
		print("QA153 CASE%d INVALID %s" % [case_number, evidence])
		quit(2)
		return
	print("QA153 CASE%d %s %s" % [case_number, "PASS" if passed else "FAIL", evidence])
	quit(0 if passed else 1)
