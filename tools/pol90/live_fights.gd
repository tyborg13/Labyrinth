extends RefCounted
## Drive the same production scenes with viewport input in native and dry modes.

const Checkpoint = preload("res://tools/fel01/checkpoint.gd")
const Policy = preload("res://tools/fel01/policy.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const BossMarks = preload("res://scripts/boss_area_marks.gd")
const TileTooltip = preload("res://scripts/board_tile_tooltip.gd")
const CardWidget = preload("res://scripts/card_widget.gd")
const BOSS_SAVE := "res://tools/fel01/fixtures/01-s0-seed1-0-4_0-t9"
const LIGHT_SAVE := "res://tools/fel10/fixtures/campaign-seed-000010-turn-000081"
const LIGHT_INPUTS := "light_placement.inputs"
const METEOR_SEED := 16
const METEOR_REWARD_ROOM := Vector2i(1, 1)
const ROUTE_WAIT_MS := 12000
const MAX_ROOM_INPUTS := 40
const MAX_FIGHT_INPUTS := 90
const MAX_DRAW_TURNS := 10
const POINTER_REST := Vector2(20, 110)
const HAND_SAMPLES := [0.5, 0.35, 0.65, 0.2, 0.8]
const METEOR_CARD := "meteorfall"
const DRAW_DEFENSE_CARDS := ["patch_up", "brace", "guarded_step"]
const INVALID := Vector2i(-999, -999)

var _proof: SceneTree
var _view: SubViewport
var _scene: Control
var _policy := Policy.new()
var _rng := RandomNumberGenerator.new()
var _witnesses: Dictionary = {}

func run(proof: SceneTree) -> bool:
	_proof = proof
	_view = proof._viewport
	var profile_path: String = Store._storage_path
	var run_path: String = Store._run_storage_path
	var settings_path: String = Settings._storage_path
	if DisplayServer.get_name() == "headless":
		_proof.process_frame.connect(_headless_draw)
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["combat_speed"] = Settings.COMBAT_FASTEST
	Settings.set_storage_path("user://pol90_native_settings.json")
	if not Settings.save_settings(settings): return _fail("Could not write isolated capture settings")
	_policy.rng = _rng
	_rng.seed = METEOR_SEED
	var boss_ok: bool = await _tharokh()
	var meteor_ok: bool = await _seeded_meteor()
	var light_ok: bool = await _light()
	await _retire()
	Store.set_storage_path(profile_path)
	Store.set_run_storage_path(run_path)
	Settings.set_storage_path(settings_path)
	if _proof.process_frame.is_connected(_headless_draw):
		_proof.process_frame.disconnect(_headless_draw)
	if not proof._capture_dir.is_empty():
		var file := FileAccess.open(proof._capture_dir.path_join("fight-states.json"), FileAccess.WRITE)
		if file == null: return _fail("Could not write fight witnesses")
		file.store_string(JSON.stringify(_witnesses, "\t") + "\n")
	return boss_ok and meteor_ok and light_ok

func _headless_draw() -> void:
	RenderingServer.frame_post_draw.emit()

func _boot(directory: String, seed: int = 0) -> bool:
	await _retire()
	if directory.is_empty():
		Store.set_run_storage_path("user://pol90_seeded_run.save")
		Store.set_storage_path("user://pol90_seeded_profile.json")
		Store.clear_saved_run()
		if not Store.save_data(Store.default_data()): return _fail("Could not write fresh profile")
		_proof.root.set_meta("labyrinth_performance_probe_seed", seed)
	else:
		var work: String = ProjectSettings.globalize_path("user://pol90-resume").path_join(directory.get_file())
		if not Checkpoint.stage(ProjectSettings.globalize_path(directory), work): return _fail("Could not stage " + directory)
		_proof.root.set_meta("labyrinth_resume_saved_run", true)
	_scene = load("res://scenes/run_scene.tscn").instantiate()
	_view.add_child(_scene)
	await _point(POINTER_REST)
	if not await _wait(_scene.initial_presentation_is_ready): return _fail("Run did not finish booting")
	if not directory.is_empty():
		var differences: Dictionary = Checkpoint.compare(_scene, directory)
		if not differences.is_empty(): return _fail("Continue changed %s in %s" % [differences.keys(), directory])
		print("POL90 REAL RESUME ", directory.get_file(), " witness=match")
	return true

func _retire() -> void:
	if not is_instance_valid(_scene): return
	_scene.queue_free()
	await _proof.process_frame
	await _proof.process_frame
	_scene = null

func _tharokh() -> bool:
	if not await _boot(BOSS_SAVE) or not await _wait(_player_ready): return _fail("Tharokh did not reach player input")
	var origin: Vector2i = _hero()
	for attempt: int in range(MAX_DRAW_TURNS):
		var battle: Dictionary = _battle()
		var enemy: Dictionary = battle["enemies"][0]
		if enemy["type"] != "tharokh": return _fail("Expected Tharokh in the 01 checkpoint")
		for group: Dictionary in BossMarks.groups(_board(), enemy):
			if str(group.get("move_text", "")).is_empty(): continue
			for tile: Vector2i in group["tiles"]:
				if tile == _hero() or not _engine().player_movement_targets(battle).has(tile): continue
				if not await _move(tile): return _fail("Input did not move onto the boss area")
				if await _standing("boss_area", "You are standing"): return true
		if not await _pass(): break
	return _fail("No reachable standing Tharokh area from " + str(origin))

func _light() -> bool:
	if not await _boot(LIGHT_SAVE) or not await _wait(_player_ready): return _fail("Light checkpoint did not reach player input")
	var file := FileAccess.open(LIGHT_SAVE.path_join(LIGHT_INPUTS), FileAccess.READ)
	if file == null: return _fail("Could not read the saved Light inputs")
	var inputs: Array = file.get_var(false)
	var before: Array = _engine().effective_light_sources(_battle())
	if not await _select(inputs[0]["card_id"]): return _fail("Could not select the saved Light-producing card")
	await _click(_tile_point(_hero()))
	if not await _wait(func() -> bool: return _player_ready() and _scene.get("_selected_card_index") < 0):
		return _fail("Could not confirm the saved Light-producing card")
	if not await _move(inputs[2]["tile"]): return _fail("Could not take the saved Light placement move")
	for source: Dictionary in _engine().effective_light_sources(_battle()):
		var tile: Vector2i = source["pos"]
		if before.any(func(source: Dictionary) -> bool: return source.get("pos") == tile): continue
		if tile == _hero() or _board()._pointer_on_unit(_board()._tile_center(tile)): continue
		await _point(POINTER_REST)
		await _point(_tile_point(tile))
		var popup: Window
		if not await _wait(func() -> bool: return _proof._tile_popup(_board()) != null): return _fail("No native popup over placed Light")
		popup = _proof._tile_popup(_board())
		return await _capture_light(popup, tile)
	return _fail("The saved input sequence did not leave unoccupied Light")

func _seeded_meteor() -> bool:
	if not await _boot("", METEOR_SEED) or not await _enter_fight(METEOR_REWARD_ROOM): return false
	if not await _win_reward_fight(): return false
	var reward := _find_card(_scene.find_child("RewardCardRow", true, false), METEOR_CARD)
	if reward == null: return _fail("Seeded reward did not offer Meteorfall")
	await _click_control(reward)
	if not await _wait(func() -> bool: return _run().get("deck_cards", []).has(METEOR_CARD) and _mode() != "reward"):
		return _fail("Claiming Meteorfall did not add it to the real deck")
	var target: Vector2i = _first_combat_destination()
	if target == INVALID or not await _enter_fight(target): return _fail("Could not enter the next fight")
	if not await _draw_card(METEOR_CARD): return _fail("Could not draw Meteorfall")
	return await _cast_meteor()

func _cast_meteor() -> bool:
	var engine: RefCounted = _engine()
	var reachable: Array = engine.player_movement_targets(_battle())
	if not await _select(METEOR_CARD): return _fail("Could not select drawn Meteorfall " + str(_hand()))
	for tile: Vector2i in reachable:
		if not _scene.get("_pending_target_tiles").has(tile): continue
		await _click(_tile_point(tile))
		if not await _wait(func() -> bool: return _player_ready() and engine.SurfaceCardRules.meteor_mark_tiles(engine, _battle()).has(tile)):
			return _fail("Meteorfall did not leave the targeted mark")
		if not await _move(tile): return _fail("Could not move onto the Meteorfall mark")
		return await _standing("meteorfall", "You are standing")
	return _fail("Meteorfall had no mark target within normal movement reach")

func _enter_fight(destination: Vector2i) -> bool:
	for step: int in range(MAX_ROOM_INPUTS):
		if _mode() == "combat":
			return await _wait(_player_ready)
		if _scene._animation_lock:
			await _tick()
			continue
		var skip: Button = _find_button(_scene, "Skip Tutorial")
		if skip != null:
			await _click_control(skip)
			await _tick()
			continue
		if _scene._dialogue_active:
			await _click_control(_scene.get("_dialogue_dialog"))
			await _tick()
			continue
		if _mode() == "pre_battle":
			var start: Button = _scene.find_child("PreBattleStartButton", true, false)
			if _visible(start) and not start.disabled: await _click_control(start)
			await _tick()
			continue
		if _visible(_scene.get("_large_map_scrim")):
			var map: Control = _scene.get("_large_map_view")
			if not await _wait(func() -> bool: return not map.intro_input_locked()):
				return _fail("Section map intro did not unlock")
			if not map.can_activate_room(destination):
				return _fail("Map destination unavailable " + str([destination, _engine_room_moves()]))
			map.activate_room(destination)
			await _tick()
			continue
		var overlay = _scene.get("_opening_boon_flow").overlay
		if _visible(overlay):
			await _click_control(overlay.find_child("DeclineOpeningBoon", true, false))
		else:
			var map_button: Control = _scene.get("_section_map_hud_button")
			if _visible(map_button): await _click_control(map_button)
		await _tick()
	return _fail("Room input budget expired " + str([_mode(), _scene._dialogue_active, destination]))

func _first_combat_destination() -> Vector2i:
	for coord: Vector2i in _engine_room_moves():
		if _scene._run_engine.room_metadata(_run(), coord)["type"] == "combat": return coord
	return INVALID

func _engine_room_moves() -> Array:
	return _scene._run_engine.available_moves(_run())

func _win_reward_fight() -> bool:
	for step: int in range(MAX_FIGHT_INPUTS):
		if _mode() == "reward":
			return await _wait(func() -> bool: return _visible(_scene.find_child("RewardCardRow", true, false)) and not _scene.get("_reward_intro_in_progress"))
		if _mode() != "combat": return _fail("First encounter ended in " + _mode())
		if not await _wait(func() -> bool: return _player_ready() or _mode() != "combat"): return _fail("First encounter did not return input")
		if _mode() != "combat": continue
		var choices: Array = _policy.offers(_scene)
		if choices.is_empty(): return _fail("First fight has no legal input")
		if not await _take_input(_policy.choose(_scene, choices)): return false
	return _fail("First fight exhausted its input budget")

func _take_input(offer: Dictionary) -> bool:
	var kind: String = offer.get("kind", "")
	print("POL90 SEED INPUT turn=", _battle().get("turn"), " ", kind, " ", offer.get("card_id", offer.get("tile", offer.get("args", ""))))
	if offer.has("control"):
		await _click_control(offer["control"])
	elif kind == "pass":
		if not await _pass(): return _fail("Pass did not progress the fight")
	elif kind == "card":
		if not await _select_index(int(offer["args"][0])): return _fail("Could not select " + str(offer.get("card_id")))
	elif kind == "confirm_card":
		await _click(_tile_point(_hero()))
	elif kind == "cancel_card":
		await _click(_tile_point(_hero()), MOUSE_BUTTON_RIGHT)
	elif offer.get("method") == "_on_board_tile_clicked":
		await _click(_tile_point(offer["args"][0]))
	elif offer.has("tile"):
		if not await _move(offer["tile"]): return _fail("Could not take legal movement")
	else:
		return _fail("Unmapped fight input " + str(offer))
	await _tick()
	return true

func _draw_card(id: String) -> bool:
	for attempt: int in range(MAX_FIGHT_INPUTS):
		if _mode() != "combat": return false
		if not await _wait(func() -> bool: return _player_ready() or _mode() != "combat"): return false
		if _mode() != "combat" or int(_battle()["turn"]) > MAX_DRAW_TURNS: return false
		if _hand().has(id) and _scene.get("_selected_card_index") < 0: return true
		var choices: Array = _policy.offers(_scene)
		if choices.is_empty(): return false
		var defense: Array = choices.filter(func(offer: Dictionary) -> bool: return DRAW_DEFENSE_CARDS.has(offer.get("card_id")))
		var cards: Array = choices.filter(func(offer: Dictionary) -> bool: return offer.get("kind") == "card")
		# Spend cards to make hand space so the normal turn draw can reach Meteorfall.
		var options: Array = defense if not defense.is_empty() else (cards if _hand().size() >= 5 and not cards.is_empty() else choices)
		if not await _take_input(_policy.choose(_scene, options)): return false
	return false

func _select(id: String) -> bool:
	return await _select_index(_hand().find(id))

func _select_index(index: int) -> bool:
	if index < 0: return false
	var card: Control = _scene._hand_card_control(index)
	var fan: Control = _scene.get("hand_box")
	if not _visible(card): return false
	var bounds: Rect2 = card.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, card.size)
	for y: float in HAND_SAMPLES:
		for x: float in HAND_SAMPLES:
			var point: Vector2 = bounds.position + bounds.size * Vector2(x, y)
			if not _view.get_visible_rect().has_point(point) or int(fan.card_index_at_point(point)) != index: continue
			await _click(point)
			return true
	return false

func _move(tile: Vector2i) -> bool:
	await _click(_tile_point(_hero()))
	if not await _wait(func() -> bool: return bool(_scene.get("_player_movement_selected"))): return false
	await _click(_tile_point(tile))
	return await _wait(func() -> bool: return _hero() == tile and _player_ready())

func _pass() -> bool:
	var turn: int = _battle().get("turn", 0)
	var art: Control = _pass_art()
	if not _visible(art): return false
	await _click_control(art)
	return await _wait(func() -> bool: return (_battle().get("turn", 0) > turn and _player_ready()) or _mode() != "combat")

func _standing(name: String, expected: String) -> bool:
	var tile: Vector2i = _hero()
	var board: Control = _board()
	var detail: String = TileTooltip.plain_text(TileTooltip.decode(board.controller_tooltip_for_tile(tile)))
	if not detail.contains(expected): return false
	if name == "meteorfall":
		var marked: String = "Marked\n" + _proof.METEOR_EXPECTED + "\n" + _proof.METEOR_STANDING
		if not detail.contains(marked): return _fail("Standing Meteorfall lacks the expected damage and ground")
	var standing: String = _proof.METEOR_STANDING if name == "meteorfall" or _proof._capture_before else "You are standing in the area."
	var frame_matches := func() -> bool:
		var cursor: Control = _scene.get("_controller_analog_cursor")
		var panel: Control = cursor.get("_detail_panel")
		return _hero() == tile and _visible(panel) and _rendered_text(panel).contains(standing) \
			and (name != "meteorfall" or _rendered_text(panel).contains(_proof.METEOR_EXPECTED))
	var captured: bool = await _proof._standing_still(name, _scene, tile, frame_matches)
	if captured: _record(name, tile)
	return captured

func _capture_light(popup: Window, tile: Vector2i) -> bool:
	var board: Control = _board()
	var snapshot: String = board.controller_tooltip_for_tile(tile)
	var text: String = _proof._entry_text(snapshot, "Light")
	var amount: String = "X tiles" if _proof._capture_before else "1 tile"
	var expected: String = "Light reveals within " + amount
	var frame_matches := func() -> bool:
		return _proof._tile_popup(board) == popup and board._get_tooltip(board._tile_center(tile)) == snapshot \
			and text.contains(expected) and _rendered_text(popup).contains(expected)
	if not await _proof._still("placed_light", Rect2(Vector2(popup.position), Vector2(popup.size)), frame_matches):
		return _fail("Placed Light popup lacked the expected radius at the draw boundary")
	_record("placed_light", tile)
	return true

func _rendered_text(node: Node) -> String:
	var text: String = _proof._labels_text(node)
	for label: RichTextLabel in node.find_children("*", "RichTextLabel", true, false):
		if label.is_visible_in_tree(): text += "\n" + label.get_parsed_text()
	return text

func _record(name: String, tile: Vector2i) -> void:
	var state: Dictionary = _battle()
	var roster: Array = state.get("enemies", []).map(func(enemy: Dictionary) -> Array:
		return [enemy["type"], str(enemy["pos"]), enemy["hp"], str(enemy.get("intent", {}).get("id", ""))]
	)
	var lights: Array = _engine().effective_light_sources(state).map(func(source: Dictionary) -> Array:
		return [str(source["pos"]), source.get("radius", 0)]
	)
	_witnesses[name] = {"seed": _run()["seed"], "room": str(_run()["current_room"]), "title": state["room_name"],
		"turn": state["turn"], "tile": str(tile), "hero": str(_hero()), "health": state["player"]["hp"],
		"max_health": state["player"]["max_hp"], "hand": _hand(), "enemies": roster, "lights": lights,
		"marks": str(_engine().SurfaceCardRules.meteor_mark_tiles(_engine(), state))}
	print("POL90 REAL FIGHT ", name, " ", JSON.stringify(_witnesses[name]))

func _pass_art() -> Control:
	return _scene.find_child("PassForecastFrameArtHost", true, false) as Control

func _find_card(node: Node, id: String) -> Control:
	if node == null: return null
	if node is CardWidget and node.card_id == id: return node
	for child: Node in node.get_children():
		var result: Control = _find_card(child, id)
		if result != null: return result
	return null

func _find_button(node: Node, caption: String) -> Button:
	for child: Node in node.find_children("*", "Button", true, false):
		var button: Button = child
		if button.text == caption and _visible(button) and not button.disabled: return button
	return null

func _run() -> Dictionary: return _scene.get("_run_state")
func _mode() -> String: return str(_run().get("mode", ""))
func _battle() -> Dictionary: return _scene.get("_combat_state")
func _engine() -> RefCounted: return _scene.get("_combat_engine")
func _hand() -> Array: return _battle().get("deck", {}).get("hand", [])
func _hero() -> Vector2i: return _battle().get("player", {}).get("pos", INVALID)
func _board() -> Control: return _scene.get("board_view")

func _player_ready() -> bool:
	var centering: Tween = _scene.get("_board_centering_tween")
	return (
		_mode() == "combat" and not _battle().is_empty() and not _scene._animation_lock and not _scene._dialogue_active
		and _engine().is_player_turn(_battle()) and not _hand().is_empty() and _visible(_pass_art())
		and (centering == null or not centering.is_running())
	)

func _tile_point(tile: Vector2i) -> Vector2:
	return _board().get_global_transform_with_canvas() * _board()._tile_center(tile)

func _visible(node: Variant) -> bool:
	return is_instance_valid(node) and node.is_visible_in_tree()

func _point(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.relative = point - _view.get_mouse_position()
	_view.push_input(event, true)
	await _proof.process_frame

func _click_control(control: Control) -> void:
	if _visible(control):
		await _click(control.get_global_transform_with_canvas() * (control.size * 0.5))

func _click(point: Vector2, button: int = MOUSE_BUTTON_LEFT) -> void:
	await _point(point)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = button
		event.pressed = pressed
		_view.push_input(event, true)
		await _proof.process_frame

func _tick() -> void:
	await _proof.create_timer(0.13).timeout
	await _proof.process_frame

func _wait(condition: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + ROUTE_WAIT_MS
	while not condition.call():
		if Time.get_ticks_msec() >= deadline: return false
		await _proof.process_frame
	return true

func _fail(reason: String) -> bool:
	printerr("POL90 REAL FIGHT FAIL ", reason)
	return false
