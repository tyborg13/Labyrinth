extends SceneTree

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Decks = preload("res://scripts/starter_deck_rules.gd")
const Chronicle = preload("res://scripts/chronicle_rules.gd")
const Menu = preload("res://scenes/main_menu.tscn")
const RunScene = preload("res://scenes/run_scene.tscn")
const Run = preload("res://scripts/run_engine.gd")
const DeathFixture = preload("res://tests/helpers/chronicle_death_fixture.gd")

const DESKTOP := Vector2i(1920, 1080)
const STEAM_DECK := Vector2i(1280, 800)
const PROOF_DEPTH := 3
const PROOF_RUN_INDEX := 7
const PROOF_SEED := 90101
const PROOF_UNLOCK_RUN_ID := "org01-probe-first-vyraketh"
const SETTLE_FRAMES := 4
const CHRONICLE_SETTLE_SECONDS := 0.35
const OUTPUT_DIR := "user://probes/org-01"

var _dry_run: bool
var _errors: Array[String]
var _viewport := SubViewport.new()
var _menu: Control
var _picker: Control

func _initialize() -> void:
	Runtime.apply_from_environment()
	_dry_run = OS.get_cmdline_user_args().has("--validate-only")
	_run.call_deferred()

func _run() -> void:
	Store.set_storage_path("user://org01-probe-profile.json")
	Store.set_run_storage_path("user://org01-probe-run.save")
	Settings.set_storage_path("user://org01-probe-settings.json")
	var settings := Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	# Settle each focus state on the production reduced-motion path.
	settings["reduced_motion"] = true
	Settings.save_settings(settings)
	Settings.apply_settings(settings, root, false)
	root.mode = Window.MODE_WINDOWED
	root.size = DESKTOP
	_viewport.size = DESKTOP
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	var fresh := Store.default_data()
	fresh[Store.UMBRA_DEPTH_UNLOCKED_KEY] = PROOF_DEPTH
	fresh[Store.UMBRA_DEPTH_SELECTED_KEY] = PROOF_DEPTH
	# Steel-only profiles bypass the picker. Mount the empty-unlock appearance
	# through its presentation entry point for the original capture.
	await _open_picker(fresh, true)
	_expect_focus("steel", false)
	_expect_geometry(DESKTOP)
	_expect(_picker._dialogue.body.text == Decks.deck("steel")["dialogue"], "Steel voice line is visible")
	await _capture("1920x1080/00_steel.png")
	_send_key(KEY_ESCAPE)
	_expect(_menu._starter_deck_picker == null and _menu._new_descent_panel.selected_depth == PROOF_DEPTH, "Escape restores the same New Descent panel and depth")
	_menu.queue_free()
	await process_frame

	var unlocked := fresh.duplicate(true)
	unlocked["run_counter"] = PROOF_RUN_INDEX
	unlocked[Decks.UNLOCKED_KEY] = ["steel", "fire", "earth"]
	unlocked[Decks.LAST_RUN_KEY] = {"run_index": PROOF_RUN_INDEX, Decks.STATE_KEY: "fire"}
	await _open_picker(unlocked)
	_expect_focus("fire", false)
	_expect(_picker._dialogue.body.text == Decks.deck("fire")["dialogue"], "Fire voice line is visible")
	await _capture("1920x1080/01_fire.png")
	_send_key(KEY_RIGHT)
	_expect_focus("lightning", true)
	_send_key(KEY_ENTER)
	_expect(_menu._starter_deck_picker == _picker, "Enter on a locked deck cannot descend")
	_send_key(KEY_DOWN)
	await process_frame
	_expect(_picker.find_child("StarterDeckCardPopup", true, false) != null, "Locked card shows the standard preview on focus")
	_send_key(KEY_UP)
	await process_frame
	_expect(_picker.find_child("StarterDeckCardPopup", true, false) == null, "Leaving card focus closes its preview")
	await _capture("1920x1080/02_locked.png")
	_send_joy_button(JOY_BUTTON_DPAD_LEFT)
	_expect_focus("fire", false)
	_viewport.size = STEAM_DECK
	await _settle()
	_expect_geometry(STEAM_DECK)
	await _capture("1280x800/05_fire_steam_deck.png")
	_send_joy_button(JOY_BUTTON_B)
	_expect(_menu._starter_deck_picker == null and _menu._new_descent_panel.visible, "Controller B returns to New Descent")
	_menu.queue_free()
	await process_frame
	_viewport.size = DESKTOP
	await _capture_recap(fresh)
	await _capture_chronicle(unlocked)
	await _capture_direct_picker(unlocked)
	for failure: String in _errors: push_error(failure)
	print("Starter decks %s: %d failures" % ["headless probe validation" if _dry_run else "native capture", _errors.size()])
	quit(0 if _errors.is_empty() else 1)

func _open_picker(profile: Dictionary, steel_only_fixture: bool = false) -> void:
	_expect(Store.save_data(profile), "Fixture profile saved")
	_menu = Menu.instantiate()
	_viewport.add_child(_menu)
	await _settle()
	_menu._on_start_button_pressed()
	var descent: Control = _menu._new_descent_panel
	_expect(is_instance_valid(descent), "New Game presents New Descent")
	if steel_only_fixture:
		_menu._open_starter_deck_picker()
	else:
		_send_key(KEY_ENTER)
	_picker = _menu._starter_deck_picker
	_expect(is_instance_valid(_picker) and not descent.visible, "Picker covers New Descent")
	_expect_picker_chrome()
	await _settle()

func _capture_direct_picker(profile: Dictionary) -> void:
	var direct := profile.duplicate(true)
	direct[Store.UMBRA_DEPTH_UNLOCKED_KEY] = 0
	direct[Store.UMBRA_DEPTH_SELECTED_KEY] = 0
	direct[Decks.UNLOCKED_KEY] = ["steel", "fire"]
	_expect(Store.clear_saved_run() and Store.save_data(direct), "Depth 0 Fire fixture saved")
	_menu = Menu.instantiate()
	_viewport.add_child(_menu)
	await _settle()
	_menu._on_start_button_pressed()
	_picker = _menu._starter_deck_picker
	_expect(is_instance_valid(_picker) and _menu._new_descent_panel == null, "Fire unlock opens the picker straight from New Game")
	if is_instance_valid(_picker):
		_expect_focus("fire", false)
		_expect_picker_chrome()
		await _capture("1920x1080/06_new_game_picker.png")
	_menu.queue_free()
	await _settle()

func _expect_picker_chrome() -> void:
	for path: String in ["Title", "TitleShadow", "TitleRim", "TitleFaceBlend", "MenuColumn", "ProfileBlock", "BuildLabel"]:
		_expect(not _menu.get_node(path).is_visible_in_tree(), "Picker hides " + path)
	_expect(_menu.get_node("MenuArt").is_visible_in_tree(), "Picker keeps the background painting")

func _expect_geometry(resolution: Vector2i) -> void:
	var row: Control = _picker.find_child("StarterDeckRow", true, false)
	var bounds := Rect2(Vector2.ZERO, Vector2(resolution))
	_expect(bounds.encloses(row.get_global_rect()), "Six-panel row fits the target viewport")
	_expect(bounds.encloses(_picker._descend.get_global_rect()) and bounds.encloses(_picker._back.get_global_rect()), "Footer fits the target viewport")
	var ids: Array[String]
	for plate: Control in row.get_children():
		ids.append(plate.deck_id)
	_expect(ids == ["steel", "fire", "lightning", "air", "earth", "ice"], "Deck order matches design")
	if resolution == DESKTOP:
		_expect(row.get_global_rect() == Rect2(104, 150, 1712, 520), "Desktop row matches exact authored bounds")
		_expect((row.get_child(0) as Control).size == Vector2(272, 520) and (row.get_child(1) as Control).position.x == 288.0, "Desktop plates are 272×520 with a 16 px gap")

func _expect_focus(id: String, disabled: bool) -> void:
	var focused: Control = _viewport.gui_get_focus_owner()
	_expect(focused != null and focused.name == "StarterDeck_" + id, "%s plate receives focus" % id)
	_expect(_picker._descend.disabled == disabled, "Descend availability matches %s" % id)

func _capture_recap(profile: Dictionary) -> void:
	_expect(Store.save_data(profile), "Recap fixture starts with Steel only")
	var scene := RunScene.instantiate()
	_viewport.add_child(scene)
	await _settle()
	var state := DeathFixture.terminal_run()
	state["analytics"] = {"run_id": PROOF_UNLOCK_RUN_ID}
	state["run_stats"]["dragons_slain"] = ["vyraketh"]
	var progression := _vyraketh_kill_profile(profile)
	state["progression"] = progression
	scene.set("_progression", progression)
	scene.call("_load_run_state", state)
	await _settle()
	var recap: Control = scene.get("_run_end_recap")
	recap.skip_presentation()
	var caption: Control = recap.find_child("StarterDeckUnlock_fire", true, false)
	_expect(is_instance_valid(caption) and caption.get_node("DeckName").text == "Fire deck unlocked", "First Vyraketh kill appears as the exact recap line")
	if is_instance_valid(caption):
		var previous: Node = caption.get_parent().get_child(caption.get_index() - 1)
		_expect(previous.get_node("ScoreLabel").text == "Dragons slain", "Unlock line sits under the dragon feat")
		_expect(caption.get_node("DeckIcon").texture != null, "Unlock line includes the Fire icon")
	await _capture("1920x1080/03_recap_unlock.png")
	scene.queue_free()
	await _settle()

func _vyraketh_kill_profile(profile: Dictionary) -> Dictionary:
	var engine := Run.new()
	var state := engine.create_new_run(PROOF_SEED, profile)
	state["analytics"] = {"run_id": PROOF_UNLOCK_RUN_ID}
	for room: Dictionary in state["rooms"].values():
		if room.get("type") != "boss" or room.get("boss_id") != "vyraketh": continue
		state["mode"] = "combat"
		state["current_room"] = room["coord"]
		var layout: Dictionary = engine._combat_layout_for_room(room, Vector2i(1, 0), state)
		var combat: Dictionary = engine._combat_engine.create_combat(PROOF_SEED, layout, engine._player_snapshot(state))
		for enemy: Dictionary in combat["enemies"]: enemy["hp"] = 0
		var won: Dictionary = engine.finish_combat(state, combat)
		var progression: Dictionary = won["progression"]
		_expect(Decks.unlocked_this_run(progression, won) == ["fire"], "Production boss victory unlocks only Fire for this run")
		return progression
	_expect(false, "Proof seed contains Vyraketh")
	return profile

func _capture_chronicle(profile: Dictionary) -> void:
	var engine := Run.new()
	var state := engine.create_new_run(PROOF_SEED, profile, true, PROOF_DEPTH, {}, "fire")
	var record := Chronicle.build_record(state, "defeat", Chronicle.Score.score(state, "defeat"))
	var legacy := record.duplicate(true)
	legacy.erase(Decks.STATE_KEY)
	legacy["run_id"] = "org01-legacy-proof"
	_expect(Store.save_data(Store.record_chronicle(Store.record_chronicle(profile, legacy), record)), "Chronicle fixture saved")
	_menu = Menu.instantiate()
	_viewport.add_child(_menu)
	await _settle()
	_menu._on_chronicle_button_pressed()
	var chronicle: Control = _menu.get_node("ChroniclePanel")
	chronicle.select_record(1)
	_expect(chronicle.find_child("ChronicleStarterDeck", true, false).get_node("DeckName").text == "Steel", "Legacy Chronicle detail displays Steel")
	chronicle.select_record(0)
	var deck: Control = chronicle.find_child("ChronicleStarterDeck", true, false)
	_expect(deck.get_node("DeckName").text == "Fire" and deck.get_node("DeckIcon").texture != null, "Chronicle detail shows the selected deck and icon")
	await create_timer(CHRONICLE_SETTLE_SECONDS).timeout
	_expect(not chronicle.has_node("ScreenCrossfade"), "Chronicle capture waits for its title crossfade")
	await _capture("1920x1080/04_chronicle.png")
	_menu.queue_free()
	await _settle()

func _send_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	_viewport.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	_viewport.push_input(event, true)

func _send_joy_button(index: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = true
	_viewport.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	_viewport.push_input(event, true)

func _settle() -> void:
	for _frame: int in range(SETTLE_FRAMES): await process_frame

func _capture(file: String) -> void:
	await _settle()
	if _dry_run: return
	RenderingServer.force_draw()
	await RenderingServer.frame_post_draw
	var path := OUTPUT_DIR.path_join(file)
	var image := _viewport.get_texture().get_image()
	_expect(image != null and image.get_size() == _viewport.size, "Renderer produced " + file)
	if image == null: return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	_expect(image.save_png(path) == OK, "Captured " + file)
	print(ProjectSettings.globalize_path(path))

func _expect(ok: bool, message: String) -> void:
	if not ok: _errors.append(message)
