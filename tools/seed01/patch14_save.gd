extends SceneTree

# The same tool runs against both commits. The write path uses patch-14's
# checkpoint and profile writers. The read path opens the real title Continue.
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Store = preload("res://scripts/progression_store.gd")
const EngineRules = preload("res://scripts/run_engine.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Menu = preload("res://scenes/main_menu.tscn")
const PROOF_SEED: int = 83
const PROOF_DEPTH: int = 2
const PROOF_LEVEL: int = 4
const PATCH14_SKILLS := ["quick_wits", "measured_breath"]
const PROOF_EMBERS: int = 57
const LOST_EMBERS: int = 91
const LOST_COORD := Vector2i(1, -1)
const PROOF_RUN_INDEX: int = 5
const PROOF_HEIRLOOM: String = "duelist_rapier"
const PROOF_RELIC: String = "eclipse_mantle"
const PROOF_GIFT_ID: String = "patch14-gift"
const PROOF_MOLTSHARD_ID: String = "patch14-first-dragon"
const LOAD_TIMEOUT_MSEC: int = 60000

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["write", "continue"]:
		_fail("Expected write or continue and the fixture directory")
		return
	var fixture: String = args[1]
	Store.set_storage_path(fixture.path_join("progression.json"))
	Store.set_run_storage_path(fixture.path_join("run.save"))
	Settings.set_storage_path("user://seed01-patch14-settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["reduced_motion"] = true
	Settings.save_settings(settings)
	if args[0] == "write":
		_write_fixture(fixture)
	else:
		await _continue_fixture(fixture)

func _write_fixture(fixture: String) -> void:
	var profile: Dictionary = Store.default_data()
	profile["level"] = PROOF_LEVEL
	for skill_id: String in PATCH14_SKILLS:
		profile = Store.learn_skill(profile, skill_id)
	profile["run_counter"] = PROOF_RUN_INDEX
	profile[Store.UMBRA_DEPTH_UNLOCKED_KEY] = PROOF_DEPTH
	profile = Store.add_moltshard_for_award(profile, PROOF_MOLTSHARD_ID)
	profile = Store.leave_heirloom(profile, PROOF_HEIRLOOM)
	profile = Store.record_lost_embers(profile, LOST_EMBERS, LOST_COORD, PROOF_RUN_INDEX)
	profile = Store.set_embers(profile, PROOF_EMBERS)
	var engine := EngineRules.new()
	var past: Dictionary = engine.create_new_run(PROOF_SEED, profile, true, PROOF_DEPTH)
	past["mode"] = "defeat"
	# One prior result with a distinct legacy identity.
	past["run_index"] = PROOF_RUN_INDEX - 1
	profile = Store.record_run_result(profile, EngineRules.run_result_id(past), {}, past, "defeat")["data"]
	profile = Store.record_run_completion(profile, past)
	var state: Dictionary = engine.create_new_run(PROOF_SEED, profile, true, PROOF_DEPTH)
	profile = Store.award_starting_relic_gift(profile, PROOF_GIFT_ID, PROOF_RELIC)
	state["progression"] = profile.duplicate(true)
	if not Store.save_data(profile) or not Store.save_run_state(state):
		_fail("Patch-14 writers could not persist the fixture")
		return
	var persisted: Dictionary = Store.load_data()
	if not _fixture_fields_present(persisted):
		_fail("Patch-14 writers omitted a required fixture value")
		return
	var expected := FileAccess.open(fixture.path_join("expected.json"), FileAccess.WRITE)
	if expected == null:
		_fail("Cannot write the original profile snapshot")
		return
	expected.store_string(JSON.stringify(_profile_values(persisted), "\t"))
	expected.close()
	print("SEED01 PATCH14 WRITE: PASS (checkpoint and profile written)")
	quit(0)

func _continue_fixture(fixture: String) -> void:
	var expected: Variant = JSON.parse_string(FileAccess.get_file_as_string(fixture.path_join("expected.json")))
	var original: Dictionary = _read_original_profile(fixture)
	if not expected is Dictionary or original.get("skill_ids", []) != PATCH14_SKILLS:
		_fail("Patch-14 fixture profile changed before Continue")
		return
	var menu: Control = Menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	if menu.continue_button.disabled:
		_fail("Continue is unavailable for the patch-14 checkpoint")
		return
	menu._on_continue_button_pressed()
	var deadline: int = Time.get_ticks_msec() + LOAD_TIMEOUT_MSEC
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("has_installed_run"): break
	if not is_instance_valid(current_scene) or not current_scene.has_method("has_installed_run"):
		_fail("Continue did not reach the run")
		return
	var state: Dictionary = current_scene.get("_run_state")
	var profile: Dictionary = Store.load_data()
	if int(state.get("seed", -1)) != PROOF_SEED or bool(state.get("seeded", false)) or int(state.get("umbra_depth", 0)) != PROOF_DEPTH or EngineRules.new().held_embers(state) != PROOF_EMBERS:
		_fail("Continue changed the seed, Depth, flag or active Embers")
		return
	var bank_differences: Array[String] = _profile_differences(expected, profile)
	var embedded_differences: Array[String] = _profile_differences(expected, state["progression"])
	if not bank_differences.is_empty() or not embedded_differences.is_empty():
		_fail("Continue changed patch-14 values: bank=%s checkpoint=%s" % [bank_differences, embedded_differences])
		return
	var refunded_points: int = Store.unspent_skill_points(profile)
	if not Store.selected_skill_ids(profile).is_empty() or not Store.selected_skill_ids(state["progression"]).is_empty() or refunded_points != Store.skill_points_for_level(PROOF_LEVEL):
		_fail("Patch-14 Continue did not apply the released skill refund")
		return
	print("SEED01 PATCH14 CONTINUE: PASS (Embers, Lost Embers, Moltshard and award ID, level, heirloom, relic gift, Chronicle record and totals)")
	print("SEED01 PATCH14 SKILLS: %s refunded by release migration; %d points available at level %d" % [str(PATCH14_SKILLS), refunded_points, PROOF_LEVEL])
	quit(0)

func _fixture_fields_present(profile: Dictionary) -> bool:
	return (
		int(profile["embers"]) == PROOF_EMBERS and int(Store.recovery_marker(profile).get("amount", 0)) == LOST_EMBERS
		and Store.moltshard_count(profile) == 1 and Store.has_moltshard_award(profile, PROOF_MOLTSHARD_ID)
		and int(profile["level"]) == PROOF_LEVEL and Store.selected_skill_ids(profile) == PATCH14_SKILLS
		and Store.heirloom(profile) == PROOF_HEIRLOOM
		and JSON.stringify(Store.pending_starting_relic_gifts(profile)) == JSON.stringify([{"id": PROOF_GIFT_ID, "relic_id": PROOF_RELIC}])
		and Store.chronicle_records(profile).size() == 1
	)

func _profile_values(profile: Dictionary) -> Dictionary:
	return {
		"embers": profile["embers"],
		"lost_embers": Store.recovery_marker(profile),
		"moltshards": Store.moltshard_count(profile),
		"moltshard_awards": profile.get(Store.MOLTSHARD_AWARD_IDS_KEY, []),
		"level": profile["level"],
		"heirloom": Store.heirloom(profile),
		"pending_relic_gifts": Store.pending_starting_relic_gifts(profile),
		"chronicle_records": Store.chronicle_records(profile),
		"chronicle_totals": Store.chronicle_totals(profile),
	}

func _profile_differences(expected: Dictionary, profile: Dictionary) -> Array[String]:
	# Compare in the original serialized type system, where JSON numbers are
	# floats even when the run's embedded Variant stores the same value as int.
	var actual: Dictionary = JSON.parse_string(JSON.stringify(_profile_values(profile)))
	var differences: Array[String]
	for key: String in expected:
		if expected[key] != actual.get(key): differences.append(key)
	return differences

func _read_original_profile(fixture: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(fixture.path_join("progression.json")))
	return parsed if parsed is Dictionary else {}

func _fail(message: String) -> void:
	printerr("SEED01 PATCH14: FAIL ", message)
	quit(1)
