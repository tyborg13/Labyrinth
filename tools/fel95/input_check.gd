extends SceneTree
## Exercises actual owner handoffs that the exhaustive tile replay bypasses.

const Host = preload("res://tools/fel90/scene.gd")
const Capture = preload("res://tools/fel95/capture.gd")
const Isolation = preload("res://scripts/board_threat_isolation.gd")
const MovementKeys = preload("res://scripts/movement_target_keyboard.gd")
const Style = preload("res://scripts/threat_connector_style.gd")
const REFERENCE_RANK := 5
const WITNESS_SHOT_INTENT := "manacle_pin"
const MOVEMENT_CARD := "guarded_step"
const ATTACK_CARD := "icebound_chains"
const INVALID_TILE := Vector2i(-1, -1)
const SETTLE_MARGIN_SECONDS := 0.05

var _host := Host.new()
var _failures: int

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var file := FileAccess.open_compressed("res://tools/fel90/cases.bin", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var bundle: Array = file.get_var()
	file.close()
	var entry: Dictionary = bundle[REFERENCE_RANK - 1]
	# Keep the recorded cards and attack actions. Give the focused source a
	# shot presentation in this input fixture so the existing fade is visible.
	entry["turn"]["enemies"][0]["intent"]["id"] = WITNESS_SHOT_INTENT
	if not await _host.mount(self, entry["run"]) or not await _host.install(entry["run"], entry["turn"], true):
		_expect(false, "could not install case")
	else:
		await _check_inputs(entry["turn"])
		await _host.clear()
	print("FEL95 INPUT %s failures=%d" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(int(_failures != 0))

func _check_inputs(state: Dictionary) -> void:
	var scene: Node = _host.scene
	var board: Control = _host.board
	var hero: Vector2i = state["player"]["pos"]
	var attacker: String = "enemy_1"
	_expect(board._threat_connectors.parts_by_key.keys() == [attacker], "the fixture retains one shot arc")
	var source := INVALID_TILE
	for enemy: Dictionary in state["enemies"]:
		if scene._enemy_key(enemy) == attacker: source = enemy["pos"]
	_expect(source != INVALID_TILE, "fixture has a live attacker")
	var motion := InputEventMouseMotion.new()
	motion.position = board.world_position_for_tile(source)
	motion.global_position = board.get_global_transform_with_canvas() * motion.position
	board._gui_input(motion)
	scene._refresh_stage_view()
	var fade: Tween = board._threat_connectors._tweens.get(attacker)
	if _expect_fade(fade):
		fade.custom_step(Style.ISOLATION_SECONDS / 2.0)
		var alpha: float = board._threat_connectors._isolation[attacker]
		_expect(alpha > Style.ISOLATED_OUT_ALPHA and alpha < Style.FOCUSED_ALPHA, "ordinary motion has an intermediate alpha")
	await create_timer(Style.ISOLATION_SECONDS + SETTLE_MARGIN_SECONDS).timeout
	_alpha([attacker], "mouse enemy")
	await _host.hover_tile(INVALID_TILE)
	await create_timer(Style.ISOLATION_SECONDS + SETTLE_MARGIN_SECONDS).timeout
	_alpha([], "pointer exit")
	scene._settings["reduced_motion"] = true
	scene._refresh_stage_view()

	await _host.hover_tile(hero)
	_alpha(Isolation.marked_keys(scene, state, hero, {}, board.presentation), "mouse hero, reduced motion")
	await _host.hover_tile(INVALID_TILE)
	_expect(_rail_slot(attacker) != null, "fixture attacker has a visible rail slot")
	var slot: Control = _rail_slot(attacker)
	if slot != null:
		slot.mouse_entered.emit()
		_alpha([attacker], "rail pointer enter")
		slot.mouse_exited.emit()
		_alpha([], "rail pointer exit")
		slot.focus_entered.emit()
		_alpha([attacker], "rail focus enter")
		slot.focus_exited.emit()
		_alpha([], "rail focus exit")
	print("FEL95 INPUT pointer=board-and-rail rail_gui_focus=checked reduced_motion=checked")

	var router: Node = root.get_node("InputRouter")
	router.set_forced_state_for_test("controller", "xbox")
	await _host._settle_frames()
	scene._controller_enter_board(false)
	scene._controller_set_board_tile(source)
	await _host._settle_frames()
	_expect(board._controller_focus_tile == source, "controller cursor reached attacker")
	_alpha([attacker], "controller enemy")
	scene._controller_set_board_tile(hero)
	await _host._settle_frames()
	_expect(board._controller_focus_tile == hero, "controller cursor reached hero")
	_alpha(Isolation.marked_keys(scene, state, hero, {}, board.presentation), "controller hero")

	scene._begin_player_movement_selection()
	var destination: Vector2i = scene._player_movement_target_tiles.front()
	scene._controller_set_board_tile(destination)
	await _host._settle_frames()
	_expect(board._controller_focus_tile == destination, "controller cursor reached free movement destination")
	var movement_keys: Array = Capture.live_keys(board, destination, state)
	_expect(not movement_keys.is_empty(), "controller free movement witness is threatened")
	_alpha(movement_keys, "controller free movement")
	scene._cancel_player_movement_selection()
	router.set_forced_state_for_test("pointer", "xbox")
	await _host._settle_frames()

	var hand: Array = state["deck"]["hand"]
	scene._on_card_pressed(hand.find(MOVEMENT_CARD))
	_press_key(KEY_LEFT)
	await _host._settle_frames()
	destination = board._controller_focus_tile
	_expect(MovementKeys.active(scene) and scene._pending_target_tiles.has(destination), "arrow key reached a live card destination")
	var card_keys: Array = Capture.live_keys(board, destination, state)
	_expect(not card_keys.is_empty(), "keyboard card movement witness is threatened")
	_alpha(card_keys, "keyboard card movement")
	_expect(board.presentation["isolated_enemy_actor_keys"].is_empty(), "card movement only isolates connector paint")
	scene._animation_lock = true
	scene._render_board_state(state, {})
	_alpha([], "locked movement playback")
	scene._animation_lock = false
	scene._cancel_card_selection()
	await _host.hover_tile(INVALID_TILE)

	scene._on_card_pressed(hand.find(ATTACK_CARD))
	_expect(scene._targeted_card_aiming_active(), "fixture attacking card is aiming")
	await _host.hover_tile(hero)
	_alpha([], "non-movement aim on hero")
	await _host.hover_tile(source)
	_alpha([attacker], "non-movement aim on attacker")
	scene._cancel_card_selection()
	await _host.hover_tile(INVALID_TILE)
	print("FEL95 INPUT controller=enemy,hero,movement keyboard=movement-card non_movement_aim=checked")

	_press_key(KEY_I)
	await _host._settle_frames()
	_expect(scene._show_all_enemy_intents, "Details shortcut toggles on")
	_alpha(board._threat_connectors.parts_by_key.keys(), "all intents shortcut")
	scene._animation_lock = true
	scene._render_board_state(state, {})
	_alpha(board._threat_connectors.parts_by_key.keys(), "all intents during playback")
	scene._animation_lock = false
	scene._refresh_stage_view()
	scene._on_enemy_intent_toggle_toggled(false)
	_alpha([], "Details button toggles off")
	var enemy_turn: Dictionary = state.duplicate(false)
	enemy_turn["current_actor"] = {"kind": "enemy", "id": 1}
	scene._combat_state = enemy_turn
	scene._on_board_tile_hovered(source)
	scene._refresh_stage_view()
	_alpha([], "enemy turn")
	scene._set_show_all_enemy_intents(true)
	_alpha(board._threat_connectors.parts_by_key.keys(), "all intents during enemy turn")
	print("FEL95 INPUT details=button,shortcut playback=checked enemy_turn=checked")

func _rail_slot(key: String) -> Control:
	for slot: Control in _host.scene._turn_order_bar.get_children():
		var entry: Array = slot.get_meta("rail_hover_entry", [])
		if not entry.is_empty() and entry[1] == key: return slot
	return null

func _press_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	_host.canvas.push_input(event)

func _alpha(expected: Array, context: String) -> void:
	var cache: RefCounted = _host.board._threat_connectors
	_expect(_host.board.find_children("ThreatConnectorFloor", "", true, false).is_empty(), context + " has no floor connector canvas")
	for parts: Array in cache.parts_by_key.values():
		_expect(parts.all(func(part: Dictionary) -> bool: return part["kind"] in Style.CONNECTOR_KINDS),
			context + " has only airborne connector parts")
	for key: String in cache.parts_by_key:
		var alpha: float = Style.FOCUSED_ALPHA if expected.has(key) else Style.ISOLATED_OUT_ALPHA
		_expect(cache._paint_alpha.get(key) == alpha, "%s: %s expected %s, alpha=%s" % [context, key, alpha, cache._paint_alpha.get(key)])

func _expect(condition: bool, message: String) -> void:
	if condition: return
	_failures += 1
	push_error("FEL95 INPUT " + message)

func _expect_fade(fade: Tween) -> bool:
	var running: bool = fade != null and fade.is_running()
	_expect(running, "ordinary motion starts the retained fade")
	return running
