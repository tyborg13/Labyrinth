extends SceneTree

const DemoBuild = preload("res://scripts/demo_build.gd")
const ActionIcons = preload("res://scripts/action_icon_library.gd")
const ChroniclePanel = preload("res://scripts/chronicle_panel.gd")
const Grimoire = preload("res://scripts/grimoire_library.gd")
const Glossary = preload("res://scripts/glossary.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const MapPanel = preload("res://scripts/section_map_panel.gd")
const Run = preload("res://scripts/run_engine.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")

const SEED: int = 1
const LEGACY_REVISION: int = 8
const PROOF_SIZE := Vector2i(1920, 1080)
# Existing section map probe framing, also used by tools/run01/visual.gd.
const PANEL_POSITION := Vector2(28, 28)
const PANEL_SIZE := Vector2(1864, 1024)
const UI_SCALE: float = 1.0
const SETTLE_FRAMES: int = 8
const REVISION_9_TABS := ["I", "II", "III", "IV"]
const LEGACY_TABS := ["I", "II", "III", "IV", "V", "VI"]
const DEMO_TABS := ["I"]
const LEGACY_SECTION_I_RECORD := {
	"run_id": "dmo-04-legacy-section-i",
	"outcome": "defeat",
	"sections_total": 6,
	"section_index": 0,
	"room_total": 10,
}

var _assertions: int
var _failures: int

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var capture: bool = OS.get_cmdline_user_args().has("--capture")
	if capture and DisplayServer.get_name() == "headless":
		printerr("DMO-04 capture requires a windowed renderer")
		quit(2)
		return
	Settings.set_storage_path("user://dmo04-settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = UI_SCALE
	Settings.save_settings(settings)
	root.content_scale_size = PROOF_SIZE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_factor = UI_SCALE
	root.size = PROOF_SIZE

	var viewport := SubViewport.new()
	viewport.size = PROOF_SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var map := MapPanel.new()
	map.position = PANEL_POSITION
	map.size = PANEL_SIZE
	viewport.add_child(map)

	var demo: bool = DemoBuild.is_demo()
	var state: Dictionary = Run.new().create_new_run(SEED, Store.default_data())
	_check(int(state.get("section_map_layout_revision", 0)) == 9, "fresh run uses revision 9")
	_check(state["map_sections"].size() == 4, "fresh run generates all four sections")
	_check(Graph.room(state, state["current_room"]).get("type") == "start", "seed 1 opens at the start room")
	map.set_run_state(state)
	var current_tabs: Array = DEMO_TABS if demo else REVISION_9_TABS
	var current_caption: String = "SECTION I · 0/10 ROOMS EXPLORED" if demo else "SECTION I/IV · 0/10 ROOMS EXPLORED"
	await _check_map(map, "demo" if demo else "revision 9", current_tabs, current_caption)
	if capture and _failures == 0:
		await _capture(viewport, "demo-map.png" if demo else "full-map.png")

	if not capture:
		var legacy: Dictionary = {"seed": SEED, "section_map_layout_revision": LEGACY_REVISION}
		Graph.initialize(legacy)
		_check(legacy["map_sections"].size() == 6, "legacy run generates all six sections")
		map.set_run_state(legacy)
		var legacy_tabs: Array = DEMO_TABS if demo else LEGACY_TABS
		var legacy_caption: String = current_caption if demo else "SECTION I/VI · 0/10 ROOMS EXPLORED"
		await _check_map(map, "legacy demo" if demo else "legacy full", legacy_tabs, legacy_caption)
		if not demo:
			state["current_room"] = Graph.section(state, 1)["entry"]
			Graph.refresh_knowledge(state)
			map.set_run_state(state)
			map.select_section(0)
			await _check_map(map, "revision 9 history", REVISION_9_TABS, current_caption + " · HISTORY", 1)
		_check_swept_surfaces(viewport, demo)

	viewport.queue_free()
	await process_frame
	print("DMO-04 CHECK %s: %s (%d assertions, %d failures)" % [
		"DEMO" if demo else "FULL", "PASS" if _failures == 0 else "FAIL", _assertions, _failures])
	quit(int(_failures != 0))

func _check_map(map: MapPanel, label: String, expected_tabs: Array, caption: String, reached: int = 0) -> void:
	for frame: int in SETTLE_FRAMES:
		await process_frame
	var tabs: HBoxContainer = map._tabs
	_check(tabs.get_child_count() == expected_tabs.size(), "%s tab count is %d" % [label, expected_tabs.size()])
	_check(map._progress.text == caption, "%s caption is %s" % [label, caption])
	var observed: Array[String]
	for index: int in tabs.get_child_count():
		var tab: Button = tabs.get_child(index)
		observed.append("%s:%s" % [tab.text, "disabled" if tab.disabled else "enabled"])
		if index >= expected_tabs.size():
			continue
		_check(tab.text == expected_tabs[index] and tab.is_visible_in_tree(), "%s tab %d has its visible numeral" % [label, index])
		_check(tab.disabled == (index > reached), "%s tab %d has its expected disabled state" % [label, index])
		_check(tab.button_pressed == (index == 0), "%s tab %d has its expected pressed state" % [label, index])
	var close: Button = map.find_child("CloseButton", true, false)
	_check(close != null and close.name == "CloseButton" and close.is_visible_in_tree() and not close.disabled, "%s has an active close button" % label)
	_check(close != null and close.get_node_or_null(close.focus_neighbor_left) == tabs.get_child(reached), "%s close focus returns to the last reached tab" % label)
	if close != null:
		var last_reached: Button = tabs.get_child(reached)
		_check(last_reached.get_node_or_null(last_reached.focus_neighbor_right) == close, "%s last reached tab points right to close" % label)
		_check(is_equal_approx(close.get_global_rect().end.x, map._header.get_global_rect().end.x), "%s close stays at the right edge of the header" % label)
	print("DMO-04 MAP %s caption=%s tabs=%s" % [label, map._progress.text, ", ".join(observed)])

func _check_swept_surfaces(viewport: SubViewport, demo: bool) -> void:
	var run_copy: String = "One journey through one section, ending in a dragon." if demo else "One journey through 4 sections, each ending in a dragon."
	_check(ActionIcons.tooltip("run") == "The Run\n" + run_copy, "The Run tooltip uses build-specific copy")
	_check(Glossary.lookup("The Run").get("definition") == run_copy, "The Run glossary lookup uses build-specific copy")
	var entry: Dictionary = Grimoire.entry_def("basic:run")
	_check(entry["body"][0] == run_copy, "Grimoire detail uses build-specific copy")
	var catalog_entry: Dictionary = {}
	for candidate: Dictionary in Grimoire.entries():
		if candidate.get("id") == "basic:run":
			catalog_entry = candidate
			break
	_check(catalog_entry.get("body", []) == entry["body"], "Grimoire search uses the same body as the detail")

	var chronicle := ChroniclePanel.new()
	chronicle.size = Vector2(PROOF_SIZE)
	viewport.add_child(chronicle)
	var profile: Dictionary = Store.default_data()
	profile[Store.CHRONICLE_RECORDS_KEY] = [LEGACY_SECTION_I_RECORD.duplicate(true)]
	chronicle.open(profile, false)
	chronicle.select_record(0)
	var subline: RichTextLabel = chronicle.find_child("ChronicleSubline", true, false)
	_check(subline != null and subline.text.contains("Six sections") == not demo, "Chronicle shows the legacy total only in the full game")
	chronicle.queue_free()

func _capture(viewport: SubViewport, filename: String) -> void:
	await RenderingServer.frame_post_draw
	var screenshot: Image = viewport.get_texture().get_image()
	var output: String = ProjectSettings.globalize_path("user://probes/dmo-04")
	_check(DirAccess.make_dir_recursive_absolute(output) == OK, "create capture directory")
	var path: String = output.path_join(filename)
	if screenshot.get_size() == PROOF_SIZE and screenshot.save_png(path) == OK:
		print(path)
	else:
		_check(false, "write 1920x1080 capture " + filename)

func _check(condition: bool, description: String) -> void:
	_assertions += 1
	if not condition:
		_failures += 1
		printerr("DMO-04 FAIL: " + description)
