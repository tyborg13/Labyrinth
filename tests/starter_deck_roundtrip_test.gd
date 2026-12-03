extends SceneTree

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Store = preload("res://scripts/progression_store.gd")
const Run = preload("res://scripts/run_engine.gd")
const Decks = preload("res://scripts/starter_deck_rules.gd")
const Data = preload("res://scripts/game_data.gd")
const Analytics = preload("res://scripts/analytics_snapshots.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Menu = preload("res://scenes/main_menu.tscn")
const PROOF_SEED := 90101
const PROOF_HELD_EMBERS := 37
const PROOF_UNLOCKED_DEPTH := 1
const CONTINUE_TIMEOUT_MS := 30000

var _failures: Array[String]

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	Store.set_storage_path("user://org01-roundtrip-profile.json")
	Store.set_run_storage_path("user://org01-roundtrip-run.save")
	Settings.set_storage_path("user://org01-roundtrip-settings.json")
	var options := Settings.default_settings()
	options["reduced_motion"] = true
	Settings.save_settings(options)
	var fresh := Store.default_data()
	_expect(fresh[Decks.UNLOCKED_KEY] == ["steel"], "Fresh profile unlocks Steel only")
	var fixture := fresh.duplicate(true)
	fixture.erase(Decks.HISTORY_KEY)
	fixture[Store.CHRONICLE_RECORDS_KEY] = [{
		"run_id": "org01-legacy-chronicle", "outcome": "defeat",
		"dragon_ids": ["tharokh", "vyraketh", "zekarion"], "dragons_slain": 2,
	}]
	var retroactive := Store.normalized_data(fixture)
	_expect(retroactive[Decks.UNLOCKED_KEY] == ["steel", "fire", "earth"], "Legacy Chronicle unlocks Fire and Earth, not the undefeated Lightning dragon")
	var run := Run.new()
	var all_unlocked := retroactive.duplicate(true)
	var ids: Array = Decks.catalog().map(func(deck: Dictionary) -> String: return deck["id"])
	all_unlocked[Decks.UNLOCKED_KEY] = ids
	for id: String in ids:
		var state := run.create_new_run(PROOF_SEED, all_unlocked, true, 0, {}, id)
		var expected: Array = Decks.deck(id)["magic_cards"]
		_expect(state[Decks.STATE_KEY] == id and state["attuned_magic_cards"] == expected, id + " starts with the exact magic list")
		_expect(state["deck_cards"] == Data.compile_deck_cards(Data.starting_equipped_equipment(), expected), id + " uses the standard gear and compiled deck")
		_expect(Analytics.run_started(state, all_unlocked)["starter_deck"] == id, id + " appears in the run-start payload")
	_expect(run.create_new_run(PROOF_SEED, fresh, true, 0, {}, "fire")[Decks.STATE_KEY] == "steel", "Locked Fire cannot start")
	var state := await _start_fire(retroactive)
	if state.is_empty():
		_finish()
		return
	var room: Vector2i = run.available_moves(state)[0]
	state = run.move_to_pre_battle(state, room)
	_expect(state.get("current_room") == room, "Run advances beyond the opening room before Save/Continue")
	state["run_stats"]["dragons_slain"] = ["zekarion"]
	var profile: Dictionary = state["progression"]
	_expect(Decks.record_kills(profile, state), "New kill grants Lightning")
	_expect(not Decks.record_kills(profile, state), "Replaying that kill keeps one receipt")
	Decks.remember_run(profile, state)
	state = run.set_held_embers(state, PROOF_HELD_EMBERS)
	_expect(Store.save_run_state(state), "Fire checkpoint saves")
	_expect(Store.save_data(profile, state), "Additive profile fields save")
	var saved_profile := Store.load_data()
	_expect(saved_profile[Decks.UNLOCKED_KEY] == ["steel", "fire", "lightning", "earth"], "Unlocks survive profile reload")
	_expect(int(saved_profile[Decks.HISTORY_KEY]) == Decks.HISTORY_VERSION, "Historical migration marker survives profile reload")
	_expect(Decks.last_deck(saved_profile) == "fire", "Last deck survives profile reload")
	_expect(Decks.unlocked_this_run(saved_profile, state) == ["lightning"], "First-kill ownership survives reload")
	var later_run := state.duplicate(true)
	later_run["analytics"]["run_id"] = "org01-later-tempest"
	_expect(not Decks.record_kills(saved_profile, later_run) and Decks.unlocked_this_run(saved_profile, later_run).is_empty(), "A later kill cannot gain the unlock line")
	await _continue(state, "Fire Save/Continue")
	var args := OS.get_cmdline_user_args()
	if args.size() == 2: await _continue_patch14(args[0], args[1])
	_finish()

func _finish() -> void:
	for failure: String in _failures: push_error(failure)
	print("STARTER DECK ROUND TRIP: %s" % ("PASS" if _failures.is_empty() else "FAIL"))
	quit(0 if _failures.is_empty() else 1)

func _start_fire(profile: Dictionary) -> Dictionary:
	profile[Store.UMBRA_DEPTH_UNLOCKED_KEY] = PROOF_UNLOCKED_DEPTH
	_expect(Store.save_data(profile), "Save profile before New Descent")
	var menu := Menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu._on_start_button_pressed()
	var descent: Control = menu.get("_new_descent_panel")
	_expect(is_instance_valid(descent), "New Descent opens before the picker")
	if not is_instance_valid(descent): return {}
	descent.begin()
	var picker: Control = menu.get("_starter_deck_picker")
	_expect(is_instance_valid(picker), "New Descent presents the picker")
	if not is_instance_valid(picker): return {}
	var fire: Control = picker.find_child("StarterDeck_fire", true, false)
	fire.grab_focus()
	var accept := InputEventJoypadButton.new()
	accept.button_index = JOY_BUTTON_A
	accept.pressed = true
	root.push_input(accept, true)
	accept = accept.duplicate()
	accept.pressed = false
	root.push_input(accept, true)
	var started := await _wait_for_run()
	_expect(is_instance_valid(started), "Picker Fire launches the new run")
	if not is_instance_valid(started): return {}
	var state: Dictionary = started.get("_run_state")
	_expect(Decks.run_deck(state) == "fire", "Controller A installs Fire through New Descent")
	_expect(Store.load_saved_run().get(Decks.STATE_KEY) == "fire", "Installed Fire checkpoint is durable")
	started.queue_free()
	await process_frame
	return state

func _continue_patch14(profile_path: String, run_path: String) -> void:
	var profile_dest := "user://org01-patch14-profile.json"
	var run_dest := "user://org01-patch14-run.save"
	var profile_copied := DirAccess.copy_absolute(profile_path, ProjectSettings.globalize_path(profile_dest)) == OK
	var run_copied := DirAccess.copy_absolute(run_path, ProjectSettings.globalize_path(run_dest)) == OK
	_expect(profile_copied and run_copied, "Copy original patch 14 profile and checkpoint")
	if not profile_copied or not run_copied: return
	Store.set_storage_path(profile_dest)
	Store.set_run_storage_path(run_dest)
	var source: Dictionary = Store._inspect_run_file(run_dest).get("state", {})
	_expect(not source.is_empty() and not source.has(Decks.STATE_KEY), "Patch 14 source predates starter decks")
	source[Decks.STATE_KEY] = "steel"
	await _continue(source, "Patch 14 Save/Continue")

func _continue(expected: Dictionary, description: String) -> void:
	var menu := Menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	_expect(not menu.continue_button.disabled, description + " offers Continue")
	menu._on_continue_button_pressed()
	var resumed := await _wait_for_run()
	if not is_instance_valid(resumed):
		_expect(false, description + " installs a run")
	else:
		var state: Dictionary = resumed.get("_run_state")
		for key: String in [Decks.STATE_KEY, "attuned_magic_cards", "deck_cards", "seed", "held_embers", "equipped_equipment", "current_room"]:
			_expect(state.get(key) == expected.get(key), description + " preserves " + key)
		print("%s %s" % [description, "PASS" if _failures.is_empty() else "FAIL"])
	if is_instance_valid(resumed):
		resumed.queue_free()
	await process_frame

func _wait_for_run() -> Node:
	var deadline: int = Time.get_ticks_msec() + CONTINUE_TIMEOUT_MS
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("has_installed_run") and current_scene.has_installed_run() and not root.gui_disable_input:
			return current_scene
	return null

func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append(message)
