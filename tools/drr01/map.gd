extends SceneTree

const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Run = preload("res://scripts/run_engine.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Icons = preload("res://scripts/room_icon_library.gd")
const Chronicle = preload("res://scripts/chronicle_rules.gd")
const ChroniclePanel = preload("res://scripts/chronicle_panel.gd")
const SIZE := Vector2i(1920, 1080)
const EMBLEM := "boss_iskaldra"
const WAIT_FRAMES := 600
const SETTLE_SECONDS := 0.5
const PROOF_DATE := {"month": 11, "day": 27}
const OUTPUT := "user://probes/drr01_map"

var _canvas: SubViewport
var _scene: Control
var _profile: Dictionary
var _dry: bool


func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dry = DisplayServer.get_name() == "headless"
	if args.size() != 1:
		_fail("pass the verified Iskaldra pre-battle save directory")
		return
	var saved: Dictionary = _read_fixture(args[0])
	if saved.get("dragon_inspection", {}).get("id") != "iskaldra":
		_fail("fixture must reach Iskaldra")
		return
	_setup()
	var approach: Dictionary = _boss_approach(saved)
	var state: Dictionary = approach.get("state", saved)
	if not await _mount(state):
		_fail("could not open the Rime Hall fixture")
		return
	if approach.is_empty():
		print("DRR01 MAP boss_door SKIP fixture has no playable approach")
		_scene.call("_close_pre_battle_preview")
	elif not await _door(approach["tile"]):
		_fail("boss-door medallion did not resolve in the available approach")
		return
	if not await _map(saved["current_room"]):
		_fail("boss node and legend must both be visible on Iskaldra's section map")
		return
	if not await _chronicle(saved):
		_fail("the Chronicle route did not display Iskaldra's emblem")
		return
	print("DRR01 MAP %s PASS" % ("DRY RUN" if _dry else "NATIVE"))
	quit()


func _read_fixture(directory: String) -> Dictionary:
	Store.set_run_storage_path(directory.path_join("current_run.save"))
	Store.set_storage_path(directory.path_join("progression.json"))
	var saved: Dictionary = Store.load_saved_run()
	_profile = Store.load_data()
	for prompt: String in Tutorial.prompt_ids():
		_profile = Tutorial.resolve_progression(_profile, prompt)
	return saved


func _setup() -> void:
	if _dry:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Store.set_run_storage_path("user://drr01-map.save")
	Store.set_storage_path("user://drr01-map-profile.json")
	var preferences: Dictionary = Settings.default_settings()
	preferences["display_mode"] = Settings.DISPLAY_WINDOWED
	preferences["ui_scale"] = 1.0
	Settings.save_settings(preferences)
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_factor = 1.0
	var container := SubViewportContainer.new()
	container.size = Vector2(SIZE)
	root.add_child(container)
	_canvas = SubViewport.new()
	_canvas.size = SIZE
	_canvas.disable_3d = true
	_canvas.msaa_2d = root.msaa_2d
	_canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED if _dry else SubViewport.UPDATE_ALWAYS
	container.add_child(_canvas)


func _boss_approach(saved: Dictionary) -> Dictionary:
	var engine := Run.new()
	var state: Dictionary = saved.duplicate(true)
	var boss: Vector2i = saved["current_room"]
	state["mode"] = "room"
	state["pre_battle_pending"] = false
	for room: Dictionary in state["rooms"].values():
		if not bool(room.get("cleared", false)):
			continue
		state["current_room"] = room["coord"]
		for option: Dictionary in engine.exit_options(state):
			if option["coord"] != boss:
				continue
			state["current_room_layout"] = engine._display_layout_for_room(int(state["seed"]), room, Vector2i.ZERO)
			return {"state": state, "tile": option["door_tile"]}
	return {}


func _mount(state: Dictionary) -> bool:
	var run: Dictionary = state.duplicate(true)
	run["progression"] = _profile.duplicate(true)
	if not Store.save_data(_profile) or not Store.save_run_state(run):
		return false
	root.set_meta("labyrinth_resume_saved_run", true)
	_scene = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	_canvas.add_child(_scene)
	_scene.call("_close_dialogue")
	for frame: int in WAIT_FRAMES:
		await process_frame
		if bool(_scene.call("initial_presentation_is_ready")):
			return true
	return false


func _door(tile: Vector2i) -> bool:
	await create_timer(SETTLE_SECONDS).timeout
	var board: Control = _scene.get("board_view")
	return (board.get("exit_icon_ids").get(tile) == EMBLEM
		and bool(board.call("_door_destination_medallion_visible", tile))
		and board.call("_door_icon_texture", EMBLEM) != null
		and await _capture("boss_door"))


func _map(boss: Vector2i) -> bool:
	_scene.call("_open_large_map")
	await create_timer(SETTLE_SECONDS).timeout
	var panel: Control = _scene.get("_large_map_view")
	panel.call("scroll_to", panel.call("scroll_limit"))
	await process_frame
	var boss_node: Control = panel.get("node_buttons").get(boss)
	var legend: Control = panel.get("_boss_legend_icon")
	var field: Control = panel.get("_field")
	return (boss_node != null and boss_node.is_visible_in_tree()
		and field.get_global_rect().has_point(boss_node.get_global_rect().get_center())
		and Icons.icon_id_for_room(boss_node.get("room_data")) == EMBLEM
		and legend.is_visible_in_tree() and legend.get_meta("room_icon_id") == EMBLEM
		and await _capture("section_map"))


func _chronicle(saved: Dictionary) -> bool:
	_scene.queue_free()
	await process_frame
	var state: Dictionary = saved.duplicate(true)
	Chronicle.begin_path(state)
	state["run_stats"] = {"killer": {"enemy_type": "iskaldra"}}
	var record: Dictionary = Chronicle.build_record(state, "defeat", {}, PROOF_DATE)
	_profile[Store.CHRONICLE_RECORDS_KEY] = [record]
	Store.clear_saved_run()
	if not Store.save_data(_profile):
		return false
	var menu: Control = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	_canvas.add_child(menu)
	await process_frame
	menu.call("_on_chronicle_button_pressed")
	await create_timer(SETTLE_SECONDS).timeout
	var panel: Control = menu.get("_chronicle")
	return panel.is_visible_in_tree() and _has_emblem(panel) and await _capture("chronicle")


func _has_emblem(node: Node) -> bool:
	if node is ChroniclePanel.RecordIcon and node.is_visible_in_tree() and node.texture == Icons.icon_texture(EMBLEM):
		return true
	for child: Node in node.get_children():
		if _has_emblem(child):
			return true
	return false


func _capture(name: String) -> bool:
	if _dry:
		print("DRR01 MAP %s PASS" % name)
		return true
	if DirAccess.make_dir_recursive_absolute(OUTPUT) != OK:
		return false
	await RenderingServer.frame_post_draw
	var image: Image = _canvas.get_texture().get_image()
	var path: String = OUTPUT.path_join(name + ".png")
	if image == null or image.get_size() != SIZE or image.save_png(path) != OK:
		return false
	print(ProjectSettings.globalize_path(path))
	return true


func _fail(message: String) -> void:
	push_error("DRR01 MAP FAIL: " + message)
	quit(1)
