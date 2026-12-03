extends SceneTree
## On patch 14, pass --write. On the task project, pass --continue.

const Profile = preload("res://scripts/progression_store.gd")
const Run = preload("res://scripts/run_engine.gd")
const Menu = preload("res://scenes/main_menu.tscn")
const BOOT_TIMEOUT_MSEC: int = 30000
const FIXTURE_SEED: int = 1401
const FIXTURE_EMBERS: int = 37
const FIXTURE_HP_LOSS: int = 5

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2:
		_fail("expected --write or --continue and a fixture directory")
		return
	var directory: String = args[1]
	Profile.set_storage_path(directory.path_join("progression.json"))
	Profile.set_run_storage_path(directory.path_join("run.save"))
	if args[0] == "--write":
		_write(directory)
	elif args[0] == "--continue":
		await _continue()
	else:
		_fail("unknown fixture mode")

func _write(directory: String) -> void:
	DirAccess.make_dir_recursive_absolute(directory)
	var profile: Dictionary = Profile.prepare_for_new_run(Profile.default_data())
	profile = Profile.mark_emaciated_first_meeting_seen(profile)
	profile["embers"] = FIXTURE_EMBERS
	var run: Dictionary = Run.new().create_new_run(FIXTURE_SEED, profile)
	run["magic_inventory"] = ["spark_dart"]
	run["equipment_inventory"] = ["patched_cloak"]
	run["player_hp"] = int(run["player_max_hp"]) - FIXTURE_HP_LOSS
	if not Profile.save_data(profile) or not Profile.save_run_state(run) or Profile.read_resumable_checkpoint().get("summary", {}).is_empty():
		_fail("patch-14 save write failed")
		return
	print("NPC01 PATCH 14 WRITE: PASS")
	quit()

func _continue() -> void:
	var original: Dictionary = Profile.read_resumable_checkpoint().get("state", {})
	if original.is_empty():
		_fail("patch-14 checkpoint does not validate")
		return
	var menu: Node = Menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	if menu.continue_button.disabled:
		_fail("Continue disabled for the patch-14 save")
		return
	menu.continue_button.pressed.emit()
	var cover: Node = current_scene
	if cover == null or not cover.has_signal("finished"):
		_fail("Continue did not open its loading cover")
		return
	var proof: Dictionary = {}
	cover.finished.connect(func(destination: Node) -> void: proof["run"] = destination)
	var deadline: int = Time.get_ticks_msec() + BOOT_TIMEOUT_MSEC
	while not proof.has("run") and is_instance_valid(cover) and Time.get_ticks_msec() < deadline:
		await process_frame
	if not is_instance_valid(proof.get("run")):
		_fail("Continue did not hand off a run")
		return
	var resumed: Dictionary = proof["run"].get("_run_state")
	var projection: Dictionary = {}
	for key: String in ["seed", "run_index", "current_room", "player_hp", "player_max_hp", "held_embers", "unbanked_embers", "deck_cards", "equipped_equipment", "equipment_inventory", "magic_inventory", "relics", "chronicle_path"]:
		projection[key] = resumed.get(key)
		if key != "deck_cards" and key != "magic_inventory" and resumed.get(key) != original.get(key):
			_fail("Continue changed %s" % key)
			return
	var profile: Dictionary = Profile.load_data()
	if profile.get("embers") != FIXTURE_EMBERS:
		_fail("Continue lost the profile wallet")
		return
	projection["banked_embers"] = profile["embers"]
	print("NPC01 PATCH 14 PROJECTION ", JSON.stringify(projection))
	print("NPC01 PATCH 14 CONTINUE: PASS (seed, room, Health, wallets, equipment, relics and path)")
	quit()

func _fail(message: String) -> void:
	push_error("NPC01 PATCH 14: " + message)
	quit(1)
