extends SceneTree
## Run with the released project and pass a fixture directory and its surface.

const Profile = preload("res://scripts/progression_store.gd")
const Run = preload("res://scripts/run_engine.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Scene = preload("res://scenes/run_scene.tscn")
const SEED := 73491
const RUN_INDEX := 2
const FRAMES := 8

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2 or args[1] not in ["return", "shop"]:
		_fail("expected a fixture directory and return or shop")
		return
	var directory: String = args[0]
	DirAccess.make_dir_recursive_absolute(directory)
	Profile.set_storage_path(directory.path_join("progression.json"))
	Profile.set_run_storage_path(directory.path_join("run.save"))
	Settings.set_storage_path("user://npc01_round3_legacy_settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["reduced_motion"] = true
	Settings.save_settings(settings)
	var profile: Dictionary = Profile.mark_emaciated_first_meeting_seen(Profile.default_data())
	profile["run_counter"] = RUN_INDEX
	var engine := Run.new()
	var state: Dictionary = engine.create_new_run(SEED, profile)
	state.erase("opening_boon")
	if args[1] == "shop" and not _move_to_shop(engine, state):
		_fail("fixture seed has no Scavenger")
		return
	if not Profile.save_data(profile) or not Profile.save_run_state(state):
		_fail("initial checkpoint")
		return
	root.set_meta("labyrinth_resume_saved_run", true)
	var scene: Control = Scene.instantiate()
	root.add_child(scene)
	current_scene = scene
	for _frame: int in FRAMES: await process_frame
	if args[1] == "shop":
		scene.call("_on_merchant_hide_pressed")
		scene.call("_open_large_map", true)
	else:
		var dialogue: Dictionary = scene.get("_dialogue_script")
		if dialogue.get("id") != "room_0_0_emaciated_man":
			_fail("released introduction is not the returning greeting")
			return
		scene.call("_show_dialogue_line", 2)
		if bool(scene.get("_dialogue_text_complete")):
			_fail("final line should still be revealing")
			return
	if not await scene.call("_save_for_quit"):
		_fail("released departure failed")
		return
	var saved: Dictionary = Profile.load_saved_run().get("departure_room_presentation", {})
	var expected: Dictionary = {"map_open": true} if args[1] == "shop" else {"dialogue_id": "room_0_0_emaciated_man", "line_index": 2}
	if saved != expected:
		_fail("unexpected released departure: %s" % saved)
		return
	print("NPC01 RELEASED FIXTURE: PASS %s %s" % [args[1], saved])
	quit()

func _move_to_shop(engine: RefCounted, state: Dictionary) -> bool:
	for room: Dictionary in state.get("rooms", {}).values():
		if room.get("type") != "scavenger": continue
		room["revealed"] = true
		room["visited"] = true
		room["cleared"] = true
		state["current_room"] = room["coord"]
		state["current_room_layout"] = engine.call("_display_layout_for_room", SEED, room, Vector2i.RIGHT)
		return true
	return false

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
