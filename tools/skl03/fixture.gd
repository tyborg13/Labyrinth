extends RefCounted

const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const RunEngine = preload("res://scripts/run_engine.gd")
const Scene = preload("res://scenes/run_scene.tscn")
const SIZE := Vector2i(1920, 1080)
const SEED := 84303
const LEVEL := 13
const HELD_EMBERS := 689
const SHARDS := 2
const CAMPFIRE_COORD := Vector2i(0, 2)
const LEGACY_SKILL := "quick_wits"
const MID_BUILD := {
	"reavers_edge": 1, "kindling": 3, "slow_burn": 1, "battering_wind": 2,
	"off_balance": 1, "conductor": 1, "bitter_cold": 1,
}

static var _fixture_index: int

static func setup(tree: SceneTree) -> SubViewport:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	preload("res://scripts/analytics_store.gd").set_storage_dir("user://skl03_analytics")
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.msaa_2d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(viewport)
	return viewport

static func profile(ranks: Dictionary = MID_BUILD, shards: int = SHARDS, level: int = LEVEL) -> Dictionary:
	var result: Dictionary = Tutorial.complete_tutorial(Store.default_data())
	result["level"] = level
	result["moltshards"] = shards
	result["skill_ranks"] = ranks.duplicate()
	return result

static func install(viewport: SubViewport, profile_data: Dictionary, reduced: bool, legacy: bool = false, campfire: bool = false) -> Node:
	_fixture_index += 1
	Store.set_storage_path("user://skl03_profile_%d.json" % _fixture_index)
	Store.set_run_storage_path("user://skl03_run_%d.save" % _fixture_index)
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["reduced_motion"] = reduced
	Settings.save_settings(settings)
	Settings.apply_settings(settings, null, false)
	if legacy:
		var old: Dictionary = profile_data.duplicate(true)
		old.erase("skill_ranks")
		old["skill_ids"] = [LEGACY_SKILL]
		var file := FileAccess.open(Store._storage_path, FileAccess.WRITE)
		if file == null: return null
		file.store_string(JSON.stringify(old))
		file.close()
	elif not Store.save_data(profile_data):
		return null
	var scene: Node = Scene.instantiate()
	viewport.add_child(scene)
	var tree: SceneTree = viewport.get_tree()
	await tree.process_frame
	var engine := RunEngine.new()
	var persisted: Dictionary = Store.load_data()
	var held: int = HELD_EMBERS
	if campfire:
		held += Store.next_level_cost(persisted)
	var run: Dictionary = engine.set_held_embers(engine.create_new_run(SEED, persisted, false), held)
	if campfire:
		var room: Dictionary = engine.room_metadata(run, CAMPFIRE_COORD)
		room["revealed"] = true
		room["visited"] = true
		room["cleared"] = true
		run["rooms"]["%d,%d" % [CAMPFIRE_COORD.x, CAMPFIRE_COORD.y]] = room
		run["current_room"] = CAMPFIRE_COORD
		run["current_room_layout"] = engine.call("_display_layout_for_room", SEED, room, Vector2i.RIGHT)
		run["mode"] = "campfire"
	scene.call("_load_run_state", run)
	scene.call("_close_dialogue")
	if campfire:
		await scene.call("_open_level_up_overlay", "campfire")
	else:
		scene.call("_open_character_overlay", "skills")
	await tree.process_frame
	await tree.process_frame
	return scene


static func accept_button(button: Button) -> void:
	button.grab_focus()
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.pressed = down
		button.get_viewport().push_input(event, true)
