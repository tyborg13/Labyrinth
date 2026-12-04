extends SceneTree

const BaseProbe = preload("res://tests/chronicle_probe.gd")
const Daily = preload("res://scripts/daily_descent.gd")
const Chronicle = preload("res://scripts/chronicle_rules.gd")
const Run = preload("res://scripts/run_engine.gd")
const Score = preload("res://scripts/run_score_rules.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const DATE: String = "2026-12-05"
const PROBE_SECONDS: float = 133.0
const CAPTURE_SETTLE_FRAMES: int = 4
const PANEL_SETTLE_SECONDS: float = 0.25
const OUTPUT_DIR: String = "user://probes/day01a/1920x1080"

func _initialize() -> void:
	Runtime.apply_from_environment()
	call_deferred("_capture")

func _capture() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("The daily Chronicle probe requires a windowed renderer")
		quit(2)
		return
	Store.set_storage_path("user://day01a-chronicle-profile.json")
	Store.set_run_storage_path("user://day01a-chronicle.save")
	Settings.set_storage_path("user://day01a-chronicle-settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = 1.0
	Settings.save_settings(settings)
	root.content_scale_size = BaseProbe.CAPTURE_SIZE
	root.size = BaseProbe.CAPTURE_SIZE
	root.content_scale_factor = 1.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	var menu: Control = preload("res://scenes/main_menu.tscn").instantiate()
	var canvas: SubViewport = BaseProbe.create_capture_viewport(root)
	canvas.add_child(menu)
	await process_frame
	await RenderingServer.frame_post_draw
	var panel: Control = menu.get_node("ChroniclePanel")
	panel.open(_profile(), false)
	await create_timer(PANEL_SETTLE_SECONDS).timeout
	for index: int in range(2):
		panel.select_record(index)
		for frame: int in range(CAPTURE_SETTLE_FRAMES): await process_frame
		await RenderingServer.frame_post_draw
		var expected: String = "Daily Descent, 5 Dec" if index == 0 else "Daily practice, 5 Dec"
		var subline: RichTextLabel = panel.find_child("ChronicleSubline", true, false)
		var screenshot: Image = canvas.get_texture().get_image()
		var file: String = OUTPUT_DIR.path_join("daily-scored.png" if index == 0 else "daily-practice.png")
		if subline == null or not subline.get_parsed_text().ends_with(" · " + expected) or screenshot == null or screenshot.get_size() != BaseProbe.CAPTURE_SIZE or screenshot.save_png(file) != OK:
			push_error("Daily Chronicle capture failed: " + expected)
			quit(1)
			return
		print("DAILY CHRONICLE PROOF: %s %s" % [expected, ProjectSettings.globalize_path(file)])
	quit(0)

func _profile() -> Dictionary:
	var engine := Run.new()
	var profile: Dictionary = Store.default_data()
	var recipe: Dictionary = Daily.recipe(DATE)
	var records: Array[Dictionary]
	for practice: bool in [false, true]:
		var state: Dictionary = engine.create_daily_run(recipe, profile, practice)
		state["run_index"] = 2 if practice else 1
		state["run_stats"]["run_seconds"] = PROBE_SECONDS
		records.append(Chronicle.build_record(state, "defeat", Score.score(state, "defeat")))
	profile[Store.CHRONICLE_RECORDS_KEY] = records
	return profile
