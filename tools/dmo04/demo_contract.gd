extends SceneTree
## A demo title and map witness that also runs on the earlier candidate.
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Run = preload("res://scripts/run_engine.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Demo = preload("res://scripts/demo_build.gd")
const Rules = preload("res://scripts/demo_rules.gd")
const Menu = preload("res://scenes/main_menu.tscn")
const MapPanel = preload("res://scripts/section_map_panel.gd")
const SEED := 1
const SIZE := Vector2i(1920, 1080)
const SETTLE_FRAMES := 8

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var output: String = OS.get_environment("QA168_OUTPUT")
	if not output.is_absolute_path() or not Demo.is_demo():
		printerr("QA168 DEMO requires LABYRINTH_DEMO=1 and absolute QA168_OUTPUT")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(output)
	Store.set_storage_path(output.path_join("progression.json"))
	Store.set_run_storage_path(output.path_join("run.save"))
	Settings.set_storage_path(output.path_join("settings.json"))
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	Settings.save_settings(settings)
	root.mode = Window.MODE_WINDOWED
	root.size = SIZE
	root.content_scale_size = SIZE
	var native: bool = DisplayServer.get_name() != "headless"
	if not native: process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	var menu: Node = Menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	for frame: int in SETTLE_FRAMES: await process_frame
	var slab: Control = menu.find_child("DailyDescentButton", true, false)
	var title_hidden: bool = slab == null or not slab.is_visible_in_tree()
	if native and not await _capture(output, "demo-title.png"): return
	var map: Control = MapPanel.new()
	root.add_child(map)
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var state: Dictionary = Run.new().create_new_run(SEED, Store.default_data())
	map.set_run_state(state)
	for frame: int in SETTLE_FRAMES: await process_frame
	var tabs: Array[Dictionary]
	for node: Button in map.get("_tabs").get_children():
		tabs.append({"text": node.text, "visible": node.is_visible_in_tree(), "disabled": node.disabled})
	var caption: String = map.get("_progress").text
	if native and not await _capture(output, "demo-map.png"): return
	var scope_ok: bool = Rules.last_section_index() == 0 and Graph.active_section(state) == 0
	var caption_ok: bool = not caption.contains("/IV") and not caption.contains("/VI")
	print("QA168 DEMO seed=%d cutoff=%d generated_sections=%d daily_visible=%s caption=%s tabs=%s expectation=%s" % [
		SEED, Rules.last_section_index(), state["map_sections"].size(), not title_hidden, caption,
		JSON.stringify(tabs), title_hidden and scope_ok and caption_ok])
	var receipt := FileAccess.open(output.path_join("demo.json"), FileAccess.WRITE)
	receipt.store_string(JSON.stringify({"cutoff": Rules.last_section_index(), "caption": caption,
		"tabs": tabs, "daily_visible": not title_hidden, "section_count": state["map_sections"].size()}))
	receipt.close()
	map.queue_free()
	menu.queue_free()
	await process_frame
	quit(int(not (title_hidden and scope_ok and (caption_ok or native))))

func _capture(output: String, filename: String) -> bool:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = output.path_join(filename)
	if image.get_size() == SIZE and image.save_png(path) == OK:
		print(path)
		return true
	printerr("QA168 DEMO capture failed " + filename)
	quit(2)
	return false
