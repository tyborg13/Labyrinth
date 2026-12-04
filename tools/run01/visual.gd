extends SceneTree
## Native proof for the three changed player-facing surfaces.
const Graph = preload("res://scripts/section_map_graph.gd")
const Run = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const MapPanel = preload("res://scripts/section_map_panel.gd")
const ChroniclePanel = preload("res://scripts/chronicle_panel.gd")
const ChronicleProbe = preload("res://tests/chronicle_probe.gd")
const MapProbe = preload("res://tests/map_03_probe.gd")
const Recap = preload("res://scripts/run_end_recap_overlay.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const OUTPUT: String = "user://probes/run-01"
const SEED: int = 83
const LEGACY_VICTORY_INDEX: int = 1
const RECAP_SECONDS: float = 2100.0
const SETTLE_FRAMES: int = 4
var failed: bool = false
var canvas: SubViewport

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	Settings.set_storage_path("user://run-01-proof-settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = 1.0
	Settings.save_settings(settings)
	root.content_scale_size = MapProbe.PROOF_SIZE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size = MapProbe.PROOF_SIZE
	root.content_scale_factor = 1.0
	canvas = ChronicleProbe.create_capture_viewport(root)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var engine := Run.new()
	var profile: Dictionary = Store.default_data()
	var state: Dictionary = engine.create_new_run(SEED, profile)
	var section: Dictionary = Graph.section(state, state["map_sections"].size() - 1)
	state["current_room"] = section["entry"]
	Graph.room(state, section["entry"])["visited"] = true
	Graph.refresh_knowledge(state)
	var map := MapPanel.new()
	map.position = MapProbe.PANEL_POSITION
	map.size = MapProbe.PANEL_SIZE
	canvas.add_child(map)
	map.set_run_state(state)
	_check(map._tabs.get_child_count() == 4 and map._progress.text.begins_with("SECTION IV/IV") and map._fog.visible, "IV/IV, four controls, final fog")
	await _capture("map_section_iv.png", map)
	map.hide()
	var legacy: Dictionary = {"seed": SEED, "section_map_layout_revision": 8}
	Graph.initialize(legacy)
	map.set_run_state(legacy)
	_check(map._tabs.get_child_count() == 6 and map._progress.text.begins_with("SECTION I/VI"), "Legacy map restores six controls")
	map.queue_free()

	state["current_room"] = section["boss"]
	state["mode"] = "victory"
	state["run_stats"]["run_seconds"] = RECAP_SECONDS
	for info: Dictionary in state["map_sections"]:
		state["run_stats"]["dragons_slain"].append(info["boss_id"])
	var recap := Recap.new()
	recap.size = Vector2(MapProbe.PROOF_SIZE)
	canvas.add_child(recap)
	var model: Dictionary = Recap.build_model(state, profile, "victory", 0)
	var dragon_row: Dictionary = {}
	for row: Dictionary in model["score"]["lines"]:
		if row["id"] == "dragons_slain": dragon_row = row
	_check(dragon_row.get("detail", "") == "All four" and int(dragon_row.get("points", 0)) == 500, "Recap shows All four for 500")
	recap.present(model)
	recap.skip_presentation()
	await _capture("recap_all_four.png", recap)
	recap.queue_free()

	var chronicle := ChroniclePanel.new()
	chronicle.size = Vector2(MapProbe.PROOF_SIZE)
	canvas.add_child(chronicle)
	var legacy_profile: Dictionary = ChronicleProbe.seeded_profile()
	chronicle.open(legacy_profile, false)
	chronicle.select_record(LEGACY_VICTORY_INDEX, true)
	var subline: RichTextLabel = chronicle.find_child("ChronicleSubline", true, false)
	_check(subline != null and "Six sections" in subline.text, "Legacy Chronicle detail shows the run length")
	await _capture("chronicle_six_sections.png", chronicle)
	legacy_profile[Store.CHRONICLE_RECORDS_KEY][LEGACY_VICTORY_INDEX]["sections_total"] = 4
	chronicle.open(legacy_profile, false)
	chronicle.select_record(LEGACY_VICTORY_INDEX, true)
	subline = chronicle.find_child("ChronicleSubline", true, false)
	_check(subline != null and "sections" not in subline.text, "Four-section Chronicle detail uses ordinary facts")
	var veteran: Dictionary = ChronicleProbe.seeded_profile()
	chronicle.open(veteran, false)
	var veteran_chips: int = chronicle._chips.get_child_count()
	_check(not _has_score_chip(chronicle._chips), "Veteran summary hides zero best score")
	await _capture("chronicle_veteran_no_best.png", chronicle)
	veteran = Store.record_chronicle(veteran, {
		"run_id": "run-01-proof-four", "outcome": "victory", "score_total": 500, "sections_total": 4,
	})
	chronicle.open(veteran, false)
	_check(_has_score_chip(chronicle._chips) and chronicle._chips.get_child_count() == veteran_chips + 1, "Four-section score adds the best score chip")
	await _capture("chronicle_four_section_best.png", chronicle)
	print("RUN-01 VISUAL LOGIC: %s" % ("FAIL" if failed else "PASS"))
	quit(int(failed))

func _has_score_chip(node: Node) -> bool:
	if node is Label and node.text == "best score": return true
	for child: Node in node.get_children():
		if _has_score_chip(child): return true
	return false

func _capture(filename: String, surface: Control) -> void:
	for frame: int in range(SETTLE_FRAMES): await process_frame
	_check(surface.is_visible_in_tree() and canvas.size == MapProbe.PROOF_SIZE, "Proof surface visible at 1920×1080")
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var capture: String = OUTPUT.path_join(filename)
	_check(canvas.get_texture().get_image().save_png(capture) == OK, "Save native capture " + filename)
	print(ProjectSettings.globalize_path(capture))

func _check(ok: bool, message: String) -> void:
	if ok: return
	failed = true
	push_error("RUN-01 PROOF: " + message)
