extends RefCounted

const Gear = preload("res://tools/fx34/cases.gd")
const PLAYER := Vector2i(4, 4)
const NEAR := Vector2i(5, 4)
const FAR := Vector2i(6, 4)
const LIGHT_TILE := Vector2i(4, 3)
const PASS_HIT := Vector2(135, 33)
const HAND := "quick_stab,pale_spark,ember_rain,guarded_step,beacon"
const ROSTER := ["crawler", "ash_hound", "crawler", "ash_hound", "crawler", "ash_hound", "crawler", "ash_hound"]
const POSITIONS := ["5:4", "6:4", "5:3", "5:5", "6:3", "6:5", "4:3", "4:5"]
const STATUS_ID := "expose"
const STATUS_STACKS := 2
const CRAWLER_ACTION := "skitter_strike"
const CRAWLER_CAPTION := "Skitter Strike"

static func run(t) -> void:
	await player(t)
	if t._failed: return
	await fog_and_rail(t)
	if t._failed: return
	await enemy(t)
	if t._failed: return
	await rewards(t)

static func fixture(t, count: int = 3, stage: String = "clear") -> Dictionary:
	var state: Dictionary = t.run_fixture("combat", {
		"enemy_types": ",".join(ROSTER.slice(0, count)),
		"enemy_positions": ",".join(POSITIONS.slice(0, count)),
		"player_position": "4:4",
		"umbra_stage": stage,
		"hand": HAND
	})
	state["combat_state"]["objective"] = {"type": "kill_all"}
	return state

static func player(t) -> void:
	t.begin("combat_idle", "Player turn, full hand", "Resume a fresh-profile combat checkpoint with five legal cards and a generated room.")
	if not await t.resume(fixture(t)): return
	var scene: Control = t.scene
	if not await t.wait_for(func() -> bool: return not scene._animation_lock and not t.shown(scene._turn_banner)):
		t.require_state(false, "Initial combat handoff did not settle.")
		return
	if not await t.frame(t._combat_engine.is_player_turn(scene._combat_state) and hand(scene).size() == int(scene._combat_state["hand_size"])): return

	t.begin("combat_card_hover", "Card hover", "Hover Quick Stab through the hand widget's production hover handler.")
	var hover_index: int = hand(scene).find("quick_stab")
	var card: Control = scene._hand_card_control(hover_index)
	if not t.require_state(t.shown(card), "Quick Stab has no visible hand control."): return
	t.pointer(card.get_global_rect().get_center())
	await t.process_frame
	if scene._hovered_card_index != hover_index: scene._on_card_hover_started(hover_index)
	await t.settle()
	if not await t.frame(scene._hovered_card_index == hover_index): return
	t.pointer(t.POINTER_REST)
	scene._on_card_hover_ended(hover_index)

	for aim: Array in [
		["combat_aim_melee", "Melee aim", "quick_stab", "melee", NEAR],
		["combat_aim_ranged", "Ranged aim", "pale_spark", "ranged", FAR],
		["combat_aim_area", "Area aim", "ember_rain", "aoe", NEAR]
	]:
		t.begin(aim[0], aim[1], "Select %s in the hand and hover a legal board target via RunScene's card and board handlers." % aim[2])
		if not await select_and_aim(t, aim[2], aim[4]): return
		await t.settle()
		if not await t.frame(scene._pending_actions[scene._pending_action_index]["type"] == aim[3] and scene._hovered_board_tile == aim[4]): return
		scene._cancel_card_selection()

	t.begin("combat_move_preview", "Move preview", "Select the hero on the board, then hover a legal destination.")
	scene._on_board_tile_clicked(PLAYER)
	var moves: Array = scene._player_movement_target_tiles
	if not t.require_state(not moves.is_empty(), "Expected legal movement destinations."): return
	var destination: Vector2i = moves[0]
	point_at_tile(t, destination)
	await t.settle()
	if not await t.frame(scene._player_movement_selected and scene._hovered_board_tile == destination): return
	scene._cancel_player_movement_selection()

	t.begin("combat_pass_forecast", "PASS forecast", "Move the pointer onto the live PASS hit area and wait for the forecast to appear.")
	var pass_button: Button = scene._selected_card_forecast_chip()
	if not t.require_state(pass_button != null and not pass_button.disabled, "Missing active PASS button."): return
	t.pointer(t.POINTER_REST)
	await t.process_frame
	var point: Vector2 = pass_button.get_global_transform_with_canvas() * PASS_HIT
	t.pointer(point)
	await t.process_frame
	if not pass_button.get_meta("pass_pointer_hover", false):
		if not t.require_state(pass_button._has_point(PASS_HIT), "Probe point missed the PASS hit shape."): return
		pass_button.mouse_entered.emit()
	if not await t.wait_for(func() -> bool:
		var forecast := pass_button.get_node_or_null("PassForecastFocusTooltip") as Control
		return t.shown(forecast) and forecast.modulate.a >= 0.99
	):
		t.require_state(false, "Live PASS hover did not open its forecast.")
		return
	if not await t.frame(bool(pass_button.get_meta("pass_pointer_hover", false))): return
	t.pointer(t.POINTER_REST)
	if pass_button.get_meta("pass_pointer_hover", false): pass_button.mouse_exited.emit()

	t.begin("combat_card_plays", "Card Plays after one play", "Play Quick Stab at the adjacent living foe, then wait for the Card Plays counter to settle.")
	if not await play(t, "quick_stab", NEAR): return
	if not t.require_state(await t.wait_for(func() -> bool: return not scene._animation_lock), "The card did not finish resolving."): return
	await t.settle()
	if not await t.frame(int(scene._combat_state.get("cards_played_this_turn", 0)) == 1): return

	t.begin("combat_map", "Combat map overlay", "Open the large map through its in-combat toolbar action.")
	scene._open_large_map(true)
	await t.settle()
	await t.frame(t.mode() == "combat" and t.shown(scene._large_map_scrim))

static func fog_and_rail(t) -> void:
	t.begin("combat_umbra", "Enemy hidden in the Umbra", "Resume a late-Umbra combat checkpoint and verify an alive enemy is absent from the visible enemy IDs.")
	if not await t.resume(fixture(t, 3, "eclipse")): return
	var scene: Control = t.scene
	var ids: Array[int] = t._combat_engine.visible_enemy_ids(scene._combat_state)
	if not await t.frame(ids.size() < scene._combat_state["enemies"].size()): return

	t.begin("combat_placed_light", "Placed Light", "Play Beacon on a legal floor tile, then check the actual light source after resolution.")
	if not await t.resume(fixture(t)): return
	scene = t.scene
	if not await play(t, "beacon", LIGHT_TILE): return
	if not t.require_state(await t.wait_for(func() -> bool: return not scene._animation_lock), "Beacon did not finish resolving."): return
	await t.settle()
	var light: bool = false
	for source: Dictionary in t._combat_engine.effective_light_sources(scene._combat_state):
		if source.get("pos") == LIGHT_TILE: light = true
	if not await t.frame(light): return

	for count: int in [3, 8]:
		t.begin("combat_rail_%d" % count, "Turn-order rail, %d enemies" % count, "Resume a combat checkpoint with %d enemies and verify their scheduled rail entries, including any native overflow." % count)
		if not await t.resume(fixture(t, count)): return
		var actors: Dictionary = {}
		for slot: Control in t.scene._turn_order_bar.get_children():
			if not t.shown(slot): continue
			var key: String = str(slot.get_meta("turn_order_actor_key", ""))
			if key.begins_with("enemy:"): actors[key] = true
		var scheduled: Dictionary = {}
		for entry: Dictionary in t.scene._turn_order_rendered_entries:
			if entry.get("kind") == "enemy": scheduled[entry.get("actor_key")] = true
		var overflow: Node = t.scene._turn_order_bar.get_node_or_null("TurnOrderOverflowEntry")
		var represented: bool = actors.size() == count or (actors.size() < count and t.shown(overflow) and int(overflow.get_meta("turn_order_overflow_count", 0)) >= count - actors.size())
		if not t.require_state(scheduled.size() == count and represented, "Rail expected %d distinct enemies, got %d scheduled and %d individual slots." % [count, scheduled.size(), actors.size()]): return
		if not await t.frame(true): return

	t.begin("combat_status_tooltip", "Status chip tooltip", "Hover the enemy's Expose chip at its live board hit rectangle and wait for the embedded production tooltip.")
	var status_state: Dictionary = fixture(t)
	status_state["combat_state"]["enemies"][0][STATUS_ID] = STATUS_STACKS
	if not await t.resume(status_state): return
	scene = t.scene
	var board: Control = scene.board_view
	var plates = board.plate_visibility
	var hovered: bool = false
	for unit: Dictionary in plates.actors():
		if unit.get("key") != "enemy_1": continue
		var center: Vector2 = board._tile_center(NEAR)
		t.pointer(board.get_global_transform_with_canvas() * center)
		plates.update_pointer(center, NEAR)
		await t.settle()
		for chip: Dictionary in plates.status_entries(unit):
			var words: String = chip.get("tooltip", "")
			if not words.contains("Expose"): continue
			var point: Vector2 = (chip["rect"] as Rect2).get_center()
			if not t.require_state(board._get_tooltip(point) == words, "Expected the Expose tooltip at its live chip rect."): return
			t.pointer(board.get_global_transform_with_canvas() * point)
			hovered = await t.wait_for(func() -> bool:
				for child: Node in board.get_children():
					if child is Window and child.visible and child.theme_type_variation == &"TooltipPanel": return true
				return false
			)
			break
		break
	if not t.require_state(hovered, "Expose chip did not present an embedded tooltip Window."): return
	if await t.frame(true):
		board.dismiss_tooltip_popups()
		await t.process_frame

static func enemy(t) -> void:
	t.begin("enemy_mid_action", "Enemy action caption", "Resume an adjacent Crawler with Skitter Strike announced, PASS, and sample during the visible action caption.")
	var state: Dictionary = gear_fixture(t)
	state["combat_state"]["loot"] = []
	Gear.Witness._intent(state["combat_state"]["enemies"][0], CRAWLER_ACTION)
	if not await t.resume(state): return
	var scene: Control = t.scene
	scene._on_pass_turn_pressed()
	if not t.require_state(await t.wait_for(func() -> bool: return t.shown(scene.action_banner) and scene.action_banner.text.contains(CRAWLER_CAPTION)), "No visible enemy action caption."): return
	if not await t.frame(scene._animation_lock): return

	t.begin("enemy_your_turn", "YOUR TURN banner", "Let the same enemy phase finish and sample the next live YOUR TURN banner after its fade-in.")
	var banner: Control = scene._turn_banner
	if not t.require_state(await t.wait_for(func() -> bool: return t.shown(banner) and banner._label.text == "YOUR TURN" and banner.modulate.a >= 0.99), "No visible handoff banner."): return
	await t.frame(t._combat_engine.is_player_turn(scene._combat_state))

static func rewards(t) -> void:
	t.begin("reward_cards", "Card reward", "Finish the nearby 1-Health Crawler with Quick Stab and let the production card offer settle.")
	var state: Dictionary = gear_fixture(t)
	state["combat_state"]["loot"] = []
	if not await t.resume(state) or not await play(t, "quick_stab", Gear.Witness.TICK): return
	if not await reward_ready(t): return
	await t.settle()
	await t.frame(not t.scene._run_state["pending_reward"].get("cards", []).is_empty())

static func gear_fixture(t) -> Dictionary:
	var state: Dictionary = t.run_fixture("combat", Gear.options("missed", t.SEED))
	Gear.configure("missed", state["combat_state"])
	return state

static func reward_ready(t) -> bool:
	return t.require_state(await t.wait_for(func() -> bool: return t.mode() == "reward" and not t.scene._animation_lock and not t.scene._reward_intro_pending()), "Post-combat offer did not finish its reveal.")

static func hand(scene: Control) -> Array:
	return scene._combat_state["deck"]["hand"]

static func select_and_aim(t, card: String, tile: Vector2i) -> bool:
	var scene: Control = t.scene
	var index: int = hand(scene).find(card)
	if not t.require_state(index >= 0, "Fixture hand is missing " + card): return false
	scene._on_card_pressed(index)
	if not t.require_state(await t.wait_for(func() -> bool: return scene._selected_card_index == index and scene._pending_target_tiles.has(tile)), "%s did not open a legal aim at %s (legal %s)." % [card, tile, scene._pending_target_tiles]): return false
	point_at_tile(t, tile)
	return true

static func point_at_tile(t, tile: Vector2i) -> void:
	var board: Control = t.scene.board_view
	t.pointer(board.get_global_transform_with_canvas() * (board.world_position_for_tile(tile) as Vector2))
	if t.scene._hovered_board_tile != tile: t.scene._on_board_tile_hovered(tile)

static func play(t, card: String, tile: Vector2i) -> bool:
	if not await select_and_aim(t, card, tile): return false
	t.scene._on_board_tile_clicked(tile)
	return true
