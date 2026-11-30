extends "res://tests/pre_battle_fixture.gd"
## Real RunScene fixture shared by the headless checks and renderer capture.

const Combat = preload("res://scripts/combat_engine.gd")
const Grimoire = preload("res://scripts/grimoire_library.gd")
const Notifications = preload("res://scripts/run_notification_queue.gd")
const Boons = preload("res://scripts/opening_boon_rules.gd")
const OpeningFixture = preload("res://tests/helpers/opening_boon_fixture.gd")

const SEED: int = 126065
const SEED_SEARCH_LIMIT: int = 64
const FIXTURE_HP: int = 100
const FIXTURE_PLAYS: int = 8
const GRID_SIZE := Vector2i(10, 9)
const HERO := Vector2i(2, 3)
const FOE := Vector2i(7, 5)
const WALK := Vector2i(4, 3)
const BLINK := Vector2i(4, 5)
const NO_TARGET := Vector2i(-1, -1)
const HAND := ["brace", "crank_reload", "gathering_rhythm", "dust_skip"]
const DRAW_PILE := ["brace", "brace", "brace"]
const GEAR: String = "ward_kite"
const ROOM_DISCOVERIES := ["enemy:lightning_wisp", "enemy:wick_shade", "enemy:veilbound_acolyte", "enemy:storm_cantor"]
const LEGACY_NOTICE: String = "Added 4 entries to the Grimoire."
const ROOM_NOTICE: String = "Unclaimed gear crumbles into dust."
const RUN_PATH: String = "user://fel49_run.save"
const FPS: int = 20
const TICK: float = 1.0 / FPS
const FIRST_SAMPLE: float = 0.5
const LATE_SAMPLE: float = 3.5
const BADGE_MAX: int = 9
const TEXT_CASES := ["move", "blink", "card_plays_1", "card_plays_2"]

var _engine := RunEngine.new()
var _combat := Combat.new()
var _scene: Node
var _clock: Node
var _output_dir: String = ""
var _baseline: bool = false
var _legacy_saved: bool = false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_setup()
	ProgressionStore.set_run_storage_path(RUN_PATH)
	Settings.set_storage_path("user://fel49_settings.json")
	preload("res://scripts/analytics_store.gd").set_storage_dir("user://fel49_analytics")
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = "windowed"
	settings["ui_scale"] = 1.0
	settings["reduced_motion"] = false
	Settings.save_settings(settings)
	Settings.apply_settings(settings, null, false)
	root.mode = Window.MODE_WINDOWED
	root.size = PROBE_VIEWPORT
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_baseline = "--baseline" in args
	var parity_index: int = args.find("--parity")
	var native_index: int = args.find("--native")
	if parity_index >= 0:
		await load(args[parity_index + 1]).new(self).run()
	else:
		if native_index >= 0:
			_output_dir = args[native_index + 1]
			if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(_output_dir) != OK:
				_expect(false, "Native proof requires a renderer and a writable output directory")
				quit(1)
				return
		await _movement_and_card_plays()
		await _room_badge()
		await _combat_badge()
		await _save_load()
	await _retire()
	_viewport.queue_free()
	await process_frame
	quit(1 if _failed else 0)

func _base_run(seed: int = SEED, unfamiliar: Array = []) -> Dictionary:
	var profile: Dictionary = OpeningFixture.unlocked_profile()
	var known: Array[String]
	for entry: Dictionary in Grimoire.entries():
		var id: String = str(entry["id"])
		if _baseline or id not in unfamiliar: known.append(id)
	profile[Grimoire.UNLOCKED_KEY] = known
	profile[Grimoire.UNREAD_KEY] = []
	var state: Dictionary = _engine.create_new_run(seed, profile)
	if state.has(Boons.STATE_KEY): state[Boons.STATE_KEY]["resolved"] = true
	state[RunEngine.MAP_INTRO_SECTIONS_KEY] = [0]
	return state

func _battle(unfamiliar: Array = [], loot: Array = []) -> Dictionary:
	var state: Dictionary = _pre_battle(unfamiliar)
	if state.is_empty(): return {}
	state = _engine.begin_pre_battle_combat(state)
	var grid: Array = []
	for y: int in range(GRID_SIZE.y):
		var row: Array[String]
		for x: int in range(GRID_SIZE.x):
			row.append("wall" if x in [0, GRID_SIZE.x - 1] or y in [0, GRID_SIZE.y - 1] else "stone")
		grid.append(row)
	var layout := {
		"name": "Notice Proof", "coord": state["current_room"], "type": "combat",
		"element": "none", "depth": 1, "umbra_stage": "clear", "grid": grid,
		"player_start": HERO, "terrain": [], "traps": [], "loot": loot,
		"enemies": [{"id": 1, "type": "crawler", "pos": FOE, "hp": FIXTURE_HP, "max_hp": FIXTURE_HP}]
	}
	var combat: Dictionary = _combat.create_combat(SEED, layout, {
		"hp": FIXTURE_HP, "max_hp": FIXTURE_HP, "deck_cards": HAND,
		"hand_size": HAND.size(), "cards_per_turn": FIXTURE_PLAYS
	})
	# Leave actual cards to draw for the actions that grant Card Plays.
	combat["deck"]["draw"] = DRAW_PILE.duplicate()
	state["mode"] = "combat"
	state["player_hp"] = FIXTURE_HP
	state["player_max_hp"] = FIXTURE_HP
	state["current_room_layout"] = layout
	state["combat_state"] = combat
	return state

func _pre_battle(unfamiliar: Array = []) -> Dictionary:
	for offset: int in range(SEED_SEARCH_LIMIT):
		var state: Dictionary = _base_run(SEED + offset, unfamiliar)
		for coord: Vector2i in _engine.available_moves(state):
			var next: Dictionary = _engine.move_to_pre_battle(state, coord)
			if next.get("mode") == RunEngine.MODE_PRE_BATTLE: return next
	return {}

func _forget(state: Dictionary, ids: Array) -> void:
	for data: Dictionary in [state, state["progression"]]:
		for id: String in ids:
			data[Grimoire.UNLOCKED_KEY].erase(id)

func _boot(state: Dictionary, covered: bool = false) -> bool:
	await _retire()
	if state.is_empty() or not ProgressionStore.save_data(state["progression"]) or not ProgressionStore.save_run_state(state):
		return false
	if state.get(Grimoire.NOTICE_KEY) == LEGACY_NOTICE:
		_legacy_saved = ProgressionStore.load_saved_run().get(Grimoire.NOTICE_KEY) == LEGACY_NOTICE
	root.set_meta("labyrinth_resume_saved_run", true)
	_scene = load("res://scenes/run_scene.tscn").instantiate()
	if covered: _scene.process_mode = Node.PROCESS_MODE_DISABLED
	_viewport.add_child(_scene)
	_clock = _scene.get_node_or_null(Notifications.NODE_NAME)
	if _clock != null: _clock.fixed_clock = _output_dir.is_empty()
	await process_frame
	_scene.call("_close_dialogue")
	await process_frame
	_scene.call("_close_large_map")
	await process_frame
	_clock = _scene.get_node_or_null(Notifications.NODE_NAME)
	if _clock != null:
		_clock.fixed_clock = _output_dir.is_empty()
	return _scene.has_installed_run() and _clock != null

func _retire() -> void:
	if is_instance_valid(_scene):
		_scene.queue_free()
		await process_frame
	_scene = null
	_clock = null

func _text() -> String:
	return str(_scene.get("log_label").text)

func _opacity() -> float:
	var item: CanvasItem = _scene.get("log_overlay")
	var alpha: float = item.self_modulate.a
	while item != null:
		alpha *= item.modulate.a
		item = item.get_parent() as CanvasItem
	return alpha

func _visible() -> bool:
	return _scene.get("log_overlay").is_visible_in_tree() and _opacity() >= 1.0

func _advance(seconds: float) -> void:
	if not _output_dir.is_empty():
		await create_timer(seconds).timeout
		return
	for frame: int in range(roundi(seconds * FPS)):
		await process_frame
		_clock.advance(TICK)

func _play(card: String, target: Vector2i = NO_TARGET) -> bool:
	var hand: Array = _scene._combat_state["deck"]["hand"].duplicate()
	var index: int = hand.find(card)
	if index < 0: return false
	await _scene.call("_on_card_pressed", index)
	if target != NO_TARGET:
		await _scene.call("_on_board_tile_clicked", target)
	if _scene.call("_pending_card_requires_confirmation"):
		await _scene.call("_on_confirm_card_play_pressed")
	return _scene._combat_state["deck"]["hand"].count(card) < hand.count(card)

func _player_tile() -> Vector2i:
	return _scene._combat_state["player"]["pos"]

func _walk() -> void:
	await _scene.call("_on_board_tile_clicked", _player_tile())
	await _scene.call("_on_board_tile_clicked", WALK)

func _movement_and_card_plays() -> void:
	if not await _boot(_battle()):
		for failure_case: String in TEXT_CASES:
			_text_sample(failure_case, "", false)
		return
	var prepared: bool = await _play("brace")
	await _walk()
	await _advance(FIRST_SAMPLE)
	var text: String = _text()
	_text_sample("move", text, prepared and _player_tile() == WALK and _is_clean_movement(text))
	var blinked: bool = await _play("dust_skip", BLINK)
	await _advance(FIRST_SAMPLE)
	text = _text()
	_text_sample("blink", text, blinked and _player_tile() == BLINK and _is_clean_movement(text))
	var played: bool = await _play("crank_reload")
	text = _text()
	_text_sample("card_plays_1", text, played and text == "Gained 6 Block.\nGained 1 Card Play.")
	played = await _play("gathering_rhythm", WALK)
	text = _text()
	_text_sample("card_plays_2", text, played and text == "Gained 1 Card Play.\nGained 2 Card Plays.")

func _is_clean_movement(text: String) -> bool:
	return text.contains("Gained 6 Block.") and not text.contains("(") and not text.contains("Moved") and not text.contains("Blinked")

func _text_sample(case_id: String, text: String, ok: bool) -> void:
	print('FEL49 TEXT case=%s text="%s" %s' % [case_id, text.replace("\n", "|"), "PASS" if ok else "FAIL"])
	_failed = _failed or not ok

func _box_has_grimoire() -> bool:
	return _text().contains("to the Grimoire.") or str(_scene.call("_log_text")).contains("to the Grimoire.")

func _room_badge() -> void:
	var state: Dictionary = _base_run(SEED, ROOM_DISCOVERIES)
	state["notice"] = ROOM_NOTICE
	if not await _boot(state):
		_badge_sample(0, [], true, false)
		return
	var added: Array = _scene.call("_unlock_grimoire_entries", ROOM_DISCOVERIES)
	_scene.call("_refresh_ui")
	await _advance(FIRST_SAMPLE)
	var had_notice: bool = _box_has_grimoire()
	await _advance(LATE_SAMPLE)
	var ok: bool = added.size() == ROOM_DISCOVERIES.size() and _text() == ROOM_NOTICE and _visible()
	_badge_sample(added.size(), ROOM_DISCOVERIES, had_notice or _box_has_grimoire(), ok)
	await _capture("room_discovery")
	_scene.call("_open_grimoire_overlay")
	await process_frame
	_scene.call("_close_grimoire_overlay")
	await process_frame
	_expect(not _scene._grimoire_badge.visible and (_scene._run_state[Grimoire.UNREAD_KEY] as Array).is_empty(), "Closing the Grimoire clears the badge")

func _combat_badge() -> void:
	var gear_entry: String = Grimoire.equipment_entry_id(GEAR)
	var loot: Array = [{"id": "fel49_gear", "kind": "equipment", "equipment_id": GEAR, "pos": WALK}]
	if not await _boot(_battle([gear_entry], loot)):
		_badge_sample(0, [], true, false)
		return
	var known_before: Array = (_scene._run_state[Grimoire.UNLOCKED_KEY] as Array).duplicate()
	await _walk()
	await _advance(FIRST_SAMPLE)
	var had_notice: bool = _box_has_grimoire()
	var known_after: Array = _scene._run_state[Grimoire.UNLOCKED_KEY]
	var added: Array = known_after.filter(func(id: String) -> bool: return id not in known_before)
	var ok: bool = _player_tile() == WALK and added == [gear_entry] and _text().contains("Found Ward-Kite.")
	_badge_sample(added.size(), [gear_entry], had_notice, ok)
	await _capture("combat_discovery")
	await _advance(LATE_SAMPLE)
	_expect(not _box_has_grimoire(), "Mid-fight discovery stays out of the notice box after the ordinary timer")

func _badge_sample(added: int, ids: Array, had_notice: bool, ok: bool) -> void:
	var unread: Array = _scene._run_state.get(Grimoire.UNREAD_KEY, []) if is_instance_valid(_scene) else []
	if ok:
		var profile_unread: Array = ProgressionStore.load_data().get(Grimoire.UNREAD_KEY, [])
		ok = unread.size() == ids.size() and ids.all(func(id: String) -> bool: return id in unread and id in profile_unread)
		ok = ok and _scene._grimoire_badge.is_visible_in_tree() and _scene._grimoire_badge_label.text == str(mini(BADGE_MAX, unread.size()))
	ok = ok and not had_notice
	print("FEL49 BADGE added=%d unread=%d box_has_grimoire=%s %s" % [added, unread.size(), str(had_notice), "PASS" if ok else "FAIL"])
	_failed = _failed or not ok

func _save_load() -> void:
	var loaded_all: bool = true
	var shown: bool = false
	for state: Dictionary in [_base_run(), _battle()]:
		state[Grimoire.NOTICE_KEY] = LEGACY_NOTICE
		state["notice"] = ROOM_NOTICE
		_legacy_saved = false
		var loaded: bool = await _boot(state)
		loaded_all = loaded_all and loaded and _legacy_saved
		if loaded:
			shown = shown or _box_has_grimoire()
			loaded_all = loaded_all and not _scene._run_state.has(Grimoire.NOTICE_KEY)
			loaded_all = loaded_all and str(_scene.call("_log_text")).ends_with(ROOM_NOTICE)
	var ok: bool = loaded_all and not shown
	print("FEL49 SAVE legacy_notice_loaded_shown=%s %s" % [str(shown), "PASS" if ok else "FAIL"])
	_failed = _failed or not ok

func _capture(case_id: String) -> void:
	if _output_dir.is_empty(): return
	await RenderingServer.frame_post_draw
	var image: Image = _viewport.get_texture().get_image()
	var path: String = _output_dir.path_join(case_id + ".png")
	_expect(image != null and image.get_size() == PROBE_VIEWPORT and image.save_png(path) == OK, "Save 1920×1080 notice proof: " + case_id)
	print(path)
