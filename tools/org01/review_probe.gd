extends SceneTree

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Store = preload("res://scripts/progression_store.gd")
const Demo = preload("res://scripts/demo_build.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Decks = preload("res://scripts/starter_deck_rules.gd")
const Settings = preload("res://scripts/settings_store.gd")
const MenuScene = preload("res://scenes/main_menu.tscn")
const RunScene = preload("res://scenes/run_scene.tscn")
const Run = preload("res://scripts/run_engine.gd")
const VIEWPORT_SIZE := Vector2i(1920, 1080)
const SEED := 90101
const RUN_INDEX := 7
const LEGACY_KILLER_RUN_COUNT := 50
const PROFILE_PATH := "user://org01-review-profile.json"
const RUN_PATH := "user://org01-review-run.save"
const CHROME := ["Title", "TitleShadow", "TitleRim", "TitleFaceBlend", "MenuColumn", "ProfileBlock", "BuildLabel"]

class MenuProbe extends "res://scripts/main_menu.gd":
	var started: String = ""
	func _change_scene_to_file(_path: String, prepare_run: Callable = Callable(), _typed_seed: Variant = null) -> void:
		if prepare_run.is_valid(): prepare_run.call()
		started = str(get_tree().root.get_meta("labyrinth_requested_starter_deck", "steel"))
		if get_tree().root.has_meta("labyrinth_requested_starter_deck"):
			get_tree().root.remove_meta("labyrinth_requested_starter_deck")

var _canvas := SubViewport.new()
var _failures: int

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	Store.set_storage_path(PROFILE_PATH)
	Store.set_run_storage_path(RUN_PATH)
	Settings.set_storage_path("user://org01-review-settings.json")
	var settings := Settings.default_settings()
	settings["reduced_motion"] = true
	Settings.save_settings(settings)
	Settings.apply_settings(settings, root, false)
	_canvas.size = VIEWPORT_SIZE
	root.add_child(_canvas)
	_canvas.notify_mouse_entered()
	var demo_requested: bool = OS.get_cmdline_user_args().has("--demo")
	_report("demo mode", Demo.is_demo() == demo_requested, "DemoBuild.is_demo()=%s" % Demo.is_demo())
	await _entry()
	if not demo_requested:
		await _rise_again()
		_legacy_profile()
		await _interactions()
	print("ORG-01 REVIEW PROBE: %d failures" % _failures)
	quit(0 if _failures == 0 else 1)

func _profile(depth: int, deck: String = "fire") -> Dictionary:
	var profile := Tutorial.dismiss_tutorial(Store.default_data())
	profile["run_counter"] = RUN_INDEX
	profile[Store.UMBRA_DEPTH_UNLOCKED_KEY] = depth
	if deck != "steel": profile[Decks.UNLOCKED_KEY].append(deck)
	return profile

func _menu(profile: Dictionary) -> Control:
	Store.clear_saved_run()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE_PATH + ".backup"))
	Store.save_data(profile)
	var menu := MenuScene.instantiate()
	menu.set_script(MenuProbe)
	_canvas.add_child(menu)
	await process_frame
	return menu

func _entry() -> void:
	var unlocked_deck: String = "earth" if Demo.is_demo() else "fire"
	var menu := await _menu(_dragon_kill_profile(unlocked_deck))
	menu._on_start_button_pressed()
	_report("1a New Game after dragon kill, Depth 0", is_instance_valid(menu._starter_deck_picker) and menu.started.is_empty(),
		"picker=%s started=%s deck=%s" % [is_instance_valid(menu._starter_deck_picker), menu.started, unlocked_deck])
	if is_instance_valid(menu._starter_deck_picker):
		_key(KEY_ESCAPE)
		_report("1a Back from direct picker", menu._starter_deck_picker == null and menu.menu_column.visible, "title restored")
		menu._on_start_button_pressed()
		var picker: Control = menu._starter_deck_picker
		picker.find_child("StarterDeck_" + unlocked_deck, true, false).grab_focus()
		_key(KEY_ENTER)
		_report("1a Direct picker launches earned deck", menu.started == unlocked_deck, "started=%s" % menu.started)
	menu.queue_free()
	await process_frame
	if Demo.is_demo(): return

	menu = await _menu(_profile(1, "steel"))
	menu._on_start_button_pressed()
	menu._new_descent_panel.begin()
	_report("1b Steel-only with Depth", menu._starter_deck_picker == null and menu.started == "steel",
		"picker=%s started=%s" % [is_instance_valid(menu._starter_deck_picker), menu.started])
	menu.queue_free()
	await process_frame
	var first := Store.default_data()
	first[Decks.UNLOCKED_KEY].append("fire")
	menu = await _menu(first)
	menu._on_start_button_pressed()
	_report("1c first-run tutorial", menu._starter_deck_picker == null and menu.started == "steel", "started=%s" % menu.started)
	menu.queue_free()
	await process_frame

func _dragon_kill_profile(id: String) -> Dictionary:
	var profile := _profile(0, "steel")
	var engine := Run.new()
	var state := engine.create_new_run(SEED, profile)
	for room: Dictionary in state["rooms"].values():
		if room.get("type") != "boss" or room.get("boss_id") != Decks.deck(id)["dragon_id"]: continue
		state["mode"] = "combat"
		state["current_room"] = room["coord"]
		var layout: Dictionary = engine._combat_layout_for_room(room, Vector2i(1, 0), state)
		var combat: Dictionary = engine._combat_engine.create_combat(SEED, layout, engine._player_snapshot(state))
		for enemy: Dictionary in combat["enemies"]: enemy["hp"] = 0
		var won := engine.finish_combat(state, combat)
		profile = won["progression"]
		_report("1a earned-deck fixture", Decks.unlocked(profile, id), "dragon=%s deck=%s" % [room["boss_id"], id])
		return profile
	_report("1a earned-deck fixture", false, "proof seed is missing the required dragon")
	return profile

func _rise_again() -> void:
	var profile := _profile(0)
	Store.save_data(profile)
	var scene := RunScene.instantiate()
	_canvas.add_child(scene)
	await process_frame
	var state := Run.new().create_new_run(SEED, profile, true, 0, {}, "fire")
	state["mode"] = "defeat"
	state["game_over"] = true
	scene.set("_progression", profile)
	scene.call("_load_run_state", state)
	await process_frame
	var recap: Control = scene.get("_run_end_recap")
	var terminal: Dictionary = scene.get("_run_state")
	recap.new_run_pressed.emit()
	await process_frame
	var next: Dictionary = scene.get("_run_state")
	var last := Decks.last_deck(Store.load_data())
	_report("2 Rise Again", terminal.get(Decks.STATE_KEY) == "fire" and next.get("mode") == "room" and
		next.get(Decks.STATE_KEY) == "fire" and next.get("attuned_magic_cards") == Decks.deck("fire")["magic_cards"] and last == "fire",
		"ended=%s next=%s default=%s cards=%s" % [terminal.get(Decks.STATE_KEY), next.get(Decks.STATE_KEY), last, next.get("attuned_magic_cards")])
	scene.queue_free()
	await process_frame

func _legacy_profile() -> void:
	var profile := Store.default_data()
	profile.erase(Decks.UNLOCKED_KEY)
	profile.erase("starter_deck_history_version")
	profile[Store.UMBRA_DEPTH_UNLOCKED_KEY] = 1
	profile[Store.CHRONICLE_TOTALS_KEY] = {"runs": LEGACY_KILLER_RUN_COUNT + 1, "escapes": 1}
	for index: int in range(LEGACY_KILLER_RUN_COUNT):
		profile[Store.CHRONICLE_RECORDS_KEY].append({"run_id": "legacy-%d" % index, "outcome": "defeat"})
	var file := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(profile))
	file.close()
	var loaded := Store.load_data()
	var all_decks: Array = Decks.catalog().map(func(deck: Dictionary) -> String: return deck["id"])
	_report("3 evicted lifetime escape", loaded[Decks.UNLOCKED_KEY] == all_decks,
		"retained=%d escapes=%d unlocked=%s" % [loaded[Store.CHRONICLE_RECORDS_KEY].size(), loaded[Store.CHRONICLE_TOTALS_KEY]["escapes"], loaded[Decks.UNLOCKED_KEY]])
	var legacy := Store.default_data()
	legacy.erase("starter_deck_history_version")
	legacy[Store.RUN_RESULT_LEDGER_KEY] = [{
		"result_id": "old-result", "outcome": "defeat", "lines": [
			{"id": "dragons_slain", "detail": "Tharokh", "points": 50},
		],
	}]
	legacy[Store.PROGRESSION_ANALYTICS_OUTBOX_KEY] = [
		{"event_type": "reward_claimed", "idempotency_key": "reward_claimed|old-fire", "context": {"run_id": "old-fire"},
			"payload": {"reward_kind": "dragon_milestone", "boss_id": "vyraketh"}},
		{"event_type": "combat_ended", "idempotency_key": "guardian-win", "context": {"room_type": "guardian", "boss_id": "zekarion"},
			"payload": {"outcome": "victory"}},
	]
	var historic := Store.normalized_data(legacy)
	_report("3 named historical evidence", historic[Decks.UNLOCKED_KEY] == ["steel", "fire", "earth"],
		"score and claim=%s" % [historic[Decks.UNLOCKED_KEY]])
	historic[Store.CHRONICLE_TOTALS_KEY]["escapes"] = 1
	var after_migration := Store.normalized_data(historic)
	_report("3 post-migration aggregate is insufficient", after_migration[Decks.UNLOCKED_KEY] == historic[Decks.UNLOCKED_KEY],
		"escape-total change=%s" % [after_migration[Decks.UNLOCKED_KEY]])
	var settled := Store.record_chronicle(after_migration, {
		"run_id": "pending-legacy-terminal", "outcome": "defeat", "dragon_kill_ids": ["zekarion"],
	})
	_report("3 post-migration exact checkpoint kill", settled[Decks.UNLOCKED_KEY] == ["steel", "fire", "lightning", "earth"],
		"settled kill=%s" % [settled[Decks.UNLOCKED_KEY]])



func _interactions() -> void:
	var menu := await _menu(_profile(1))
	var visible_before := _visible_chrome(menu)
	menu._on_start_button_pressed()
	menu._new_descent_panel.begin()
	var picker: Control = menu._starter_deck_picker
	var scrim: ColorRect
	for child: Node in picker.get_children():
		if child is ColorRect: scrim = child
	_report("7 picker chrome and scrim", _visible_chrome(menu).is_empty() and menu.get_node("MenuArt").visible and is_equal_approx(scrim.color.a, 0.80),
		"visible=%s scrim=%.2f painting=%s" % [_visible_chrome(menu), scrim.color.a, menu.get_node("MenuArt").visible])
	picker.find_child("StarterDeck_fire", true, false).grab_focus()
	_key(KEY_ESCAPE)
	_report("7 Back restores chrome", _visible_chrome(menu) == visible_before, "visible=%s" % [_visible_chrome(menu)])
	menu._new_descent_panel.begin()
	picker = menu._starter_deck_picker
	var focused := _canvas.gui_get_focus_owner()
	_report("4 Back retains Fire focus", focused.name == "StarterDeck_fire", "focused=%s" % focused.name)
	var steel: Control = picker.find_child("StarterDeck_steel", true, false)
	steel.grab_focus()
	_key(KEY_DOWN)
	await process_frame
	var first_open: bool = picker.find_child("StarterDeckCardPopup", true, false) != null
	_mouse(steel.strips[1].get_global_rect().get_center())
	await process_frame
	var second_open: bool = picker.find_child("StarterDeckCardPopup", true, false) != null and picker.get("_preview_owner") == steel.strips[1]
	_mouse(steel.get_global_rect().position + Vector2(30, 250))
	await process_frame
	var restored: bool = picker.find_child("StarterDeckCardPopup", true, false) != null
	_report("5 focus popup after pointer leaves", first_open and second_open and restored and
		_canvas.gui_get_focus_owner() == steel.strips[0] and picker.get("_preview_owner") == steel.strips[0],
		"initial=%s hover=%s after-leave=%s focus=%s" % [first_open, second_open, restored, _canvas.gui_get_focus_owner().name])
	var locked: Control = picker.find_child("StarterDeck_lightning", true, false)
	_mouse(locked.strips[0].get_global_rect().get_center())
	await process_frame
	var popup_was_open: bool = picker.find_child("StarterDeckCardPopup", true, false) != null
	var log_path := OS.get_environment("LABYRINTH_GODOT_LOG_PATH")
	var before := FileAccess.get_file_as_string(log_path).length()
	_key(KEY_ESCAPE)
	await process_frame
	var log_tail := FileAccess.get_file_as_string(log_path).substr(before)
	var error := log_tail.contains("ERROR:")
	_report("6 close with locked hover popup", popup_was_open and menu._starter_deck_picker == null and not error,
		"popup=%s returned=%s logged-errors=%s" % [popup_was_open, menu._starter_deck_picker == null, error])
	menu.queue_free()
	await process_frame

func _visible_chrome(menu: Control) -> Array[String]:
	var names: Array[String]
	for path: String in CHROME:
		if menu.get_node(path).is_visible_in_tree(): names.append(path)
	return names

func _mouse(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	_canvas.push_input(motion, true)

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	_canvas.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	_canvas.push_input(event, true)

func _report(label: String, passed: bool, details: String) -> void:
	if not passed: _failures += 1
	print("ORG-01 %s %s | %s" % [label, "PASS" if passed else "FAIL", details])
