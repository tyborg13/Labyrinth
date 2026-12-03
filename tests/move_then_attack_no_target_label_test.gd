extends "res://tools/fel82/driver.gd"

const MoveAttackHover = preload("res://scripts/move_attack_hover.gd")
const Cards = preload("res://scripts/game_data.gd")
const KeyboardTarget = preload("res://scripts/movement_target_keyboard.gd")
const ContactTrap := Vector2i(4, 5)
const ContactRouteWall := Vector2i(3, 4)
const ContactTrapDamage := 1
const TestGridSize := 9
const ScoutOrigin := Vector2i(2, 4)
const ScoutPath := Vector2i(4, 4)
const AirTrapTile := Vector2i(3, 4)
const ScoutLanding := Vector2i(5, 4)
const LitEnemy := Vector2i(6, 4)
const FarEnemy := Vector2i(7, 7)
const FocusedTrap := Vector2i(3, 2)
const PuppetTile := Vector2i(4, 6)
const PuppetHealth := 5
const LockDamage := 1

func _run() -> void:
	if not _card_ids():
		await _finish("card inventory")
		return
	var base: Dictionary = await _start()
	if base.is_empty():
		await _finish("fixture setup")
		return
	for sample: Dictionary in CASES:
		if not await _mouse_branches(base, sample):
			await _finish(sample["card"])
			return
	var checks: Array[Callable] = [
		_other_inputs, _keyboard_focus_boundaries, _retaliate, _contact_and_umbra,
		_concealed_route, _other_legal_targets, _follow_through, _immobilized_receipt,
	]
	for check_case: Callable in checks:
		if not await check_case.call(base):
			await _finish(str(check_case.get_method()))
			return
	print("FEL82 NO TARGET RULES: PASS")
	await _finish("")

func _card_ids() -> bool:
	var ids: Dictionary = {}
	for card: String in MoveAttackHover.CARDS:
		if not _check(not Cards.card_def(card).is_empty() and not ids.has(card), "shipped card id " + card): return false
		ids[card] = true
	if not _check(ids.size() == 18, "all 18 cards have unique shipped IDs"): return false
	print("FEL82 RULES PASS 18 shipped card IDs")
	return true

func _mouse_branches(base: Dictionary, sample: Dictionary) -> bool:
	var card: String = sample["card"]
	var near: Vector2i = sample["near"]
	if not await _select(base, card): return false
	var start_events: int = _card_events().size()
	_hover(Fixture.FAR)
	await _settle()
	# This is the first assertion that fails on release.
	if not _check(_hint_visible() and _hint().get("text") == "No target", card + " missing No target on a legal empty destination"): return false
	_hover(near)
	if not _check(not _hint_visible(), card + " label hides on leaving the empty destination"): return false
	await _settle()
	if not _check(not _hint_visible(), card + " reachable attack suppresses label"): return false
	_hover(Fixture.ENEMY)
	await _settle()
	if not _check(not _hint_visible(), card + " shortcut suppresses label"): return false
	_hover(ILLEGAL_TILE)
	await _settle()
	if not _check(not scene._pending_target_tiles.has(ILLEGAL_TILE) and not _hint_visible(), card + " illegal tile suppresses label"): return false
	_hover(Fixture.FAR)
	await _settle()
	await scene._on_board_cancel_requested()
	if not _check(scene._selected_card_index < 0 and not _hint_visible() and _card_events().size() == start_events, card + " deselect hides label and hovering emits no play"): return false

	for tile: Vector2i in [near, Fixture.FAR, Fixture.ENEMY]:
		if not await _select(base, card): return false
		if tile == Fixture.ENEMY: _hover(near)
		_hover(tile)
		await _settle()
		var events: int = _card_events().size()
		_commit(tile)
		if not _check(not _hint_visible(), card + " commit hides label immediately"): return false
		if not await _wait(_play_has_finished): return false
		if not _receipt(events, tile, near): return false
	print("FEL82 RULES PASS %s hover, mouse outcomes and analytics" % card)
	return true

func _other_inputs(base: Dictionary) -> bool:
	var card: String = CASES[0]["card"]
	var near: Vector2i = CASES[0]["near"]
	var router: Node = root.get_node("InputRouter")
	var accept := InputEventJoypadButton.new()
	accept.button_index = JOY_BUTTON_A
	accept.pressed = true
	var keyboard_accept := InputEventAction.new()
	keyboard_accept.action = "ui_accept"
	keyboard_accept.pressed = true
	for tile: Vector2i in [near, Fixture.FAR, Fixture.ENEMY]:
		var empty: bool = tile == Fixture.FAR
		router.set_modality("controller")
		if not await _select(base, card): return false
		scene._controller_region = "board"
		scene._controller_set_board_tile(near)
		scene._controller_set_board_tile(tile)
		await _settle()
		if not _check(scene._hovered_board_tile == tile and _hint_visible() == empty, "controller label on " + str(tile)): return false
		var events: int = _card_events().size()
		await scene._input(accept)
		if not _receipt(events, tile, near): return false

		router.set_modality("pointer")
		if not await _select(base, card): return false
		# Enter the release keyboard focus path with a direction before the
		# focused board tile is confirmed through the real input handler.
		var direction := InputEventAction.new()
		direction.action = "ui_right"
		direction.pressed = true
		await scene._input(direction)
		scene._controller_set_board_tile(near)
		scene._controller_set_board_tile(tile)
		await _settle()
		if not _check(KeyboardTarget.active(scene) and scene._hovered_board_tile == tile and _hint_visible() == empty, "keyboard label on " + str(tile)): return false
		await scene._input(keyboard_accept)
		if not _receipt(events + 1, tile, near): return false

		if not await _load(base, card): return false
		await scene._on_card_drag_started(0, scene._hand_card_global_rect(0).get_center())
		if tile == Fixture.ENEMY: await scene._update_card_drag(_board_point(near))
		await scene._update_card_drag(_board_point(tile))
		if not _check(scene._hovered_board_tile == tile and _hint_visible() == empty, "drag label on " + str(tile)): return false
		await scene._commit_drag_drop("play", _board_point(tile))
		if not _receipt(events + 2, tile, near): return false
		print("FEL82 RULES PASS controller, keyboard and drag %s" % _aim_for(tile))
	return true

func _receipt(previous_events: int, tile: Vector2i, near: Vector2i, check_targets: bool = true) -> bool:
	var rows: Array[Dictionary] = _card_events()
	var payload: Dictionary = rows.back().get("payload", {}) if rows.size() == previous_events + 1 else {}
	var strike: bool = tile == Fixture.ENEMY
	var move: Vector2i = near if strike else tile
	var attack: Vector2i = tile if strike else NO_TILE
	return _check(
		payload.get("move_attack_aim") == _aim_for(tile) and payload.get("move_decision_tile") == _tile_payload(move)
		and int(payload.get("target_decision_count", 0)) == 1 and payload.get("target_decision_tile") == _tile_payload(tile)
		and (not check_targets or payload.get("selected_targets") == [_tile_payload(move), _tile_payload(attack)])
		and (int(payload.get("enemy_hp_damage", 0)) > 0 if strike else payload.get("enemy_hp_damage") == 0)
		and int(payload.get("card_plays_spent", 0)) == 1 and scene._selected_card_index < 0
		and scene._combat_state["player"]["pos"] == move and not _hint_visible(),
		"receipt %s with %d events, aim %s, move %s, decision %s, damage %s" % [
			_aim_for(tile), rows.size() - previous_events, payload.get("move_attack_aim"),
			payload.get("move_decision_tile"), payload.get("target_decision_tile"), payload.get("enemy_hp_damage"),
		]
	)

func _aim_for(tile: Vector2i) -> String:
	if tile == Fixture.ENEMY: return "enemy"
	return "ground_no_target" if tile == Fixture.FAR else "ground_target_in_reach"

func _tile_payload(tile: Vector2i) -> Dictionary:
	return {"x": float(tile.x), "y": float(tile.y)}

func _play_has_finished() -> bool:
	return play_finished

func _retaliate(base: Dictionary) -> bool:
	if not await _select(base, "riposte_lunge"): return false
	var before: int = int(scene._combat_state.get("retaliate", {}).get("amount", 0))
	var events: int = _card_events().size()
	var near: Vector2i = CASES[0]["near"]
	_hover(near)
	await scene._on_board_tile_clicked(near)
	if not _receipt(events, near, near, false): return false
	if not _check(int(scene._combat_state.get("retaliate", {}).get("amount", 0)) > before, "Riposte Lunge applies Retaliate on the move-only branch"): return false
	print("FEL82 RULES PASS riposte_lunge automatic Retaliate")
	return true

func _contact_and_umbra(base: Dictionary) -> bool:
	var near: Vector2i = CASES[0]["near"]
	var card: String = CASES[0]["card"]
	var contact: Dictionary = base.duplicate(true)
	contact["combat_state"]["grid"][ContactRouteWall.y][ContactRouteWall.x] = "wall"
	contact["combat_state"]["traps"].append({"id": "contact_fire", "pos": ContactTrap, "element": "fire", "damage": ContactTrapDamage})
	if not await _select(contact, card): return false
	var hp: int = int(scene._combat_state["player"]["hp"])
	var events: int = _card_events().size()
	_hover(near)
	await _settle()
	if not _check(not _hint_visible(), "attack remains reachable after contact"): return false
	await scene._on_board_tile_clicked(near)
	if not _receipt(events, near, near): return false
	if not _check(int(scene._combat_state["player"]["hp"]) < hp and scene._combat_state["traps"].is_empty(), "movement commits actual trap contact"): return false

	var concealed: Dictionary = base.duplicate(true)
	concealed["combat_state"]["umbra"] = scene._combat_engine._initial_umbra_state({"umbra_stage": "heart"})
	if not await _select(concealed, card): return false
	if not _check(not scene._combat_engine.is_tile_visible_to_player(scene._combat_state, Fixture.ENEMY), "Umbra fixture starts with the enemy concealed"): return false
	_hover(near)
	await _settle()
	if not _check(_hint_visible(), "concealed enemy does not suppress the label"): return false
	await scene._on_board_tile_clicked(near)
	var rows: Array[Dictionary] = _card_events()
	var payload: Dictionary = rows.back().get("payload", {})
	if not _check(payload.get("move_attack_aim") == "ground_no_target" and payload.get("move_decision_tile") == _tile_payload(near), "Umbra receipt uses pre-commit visibility"): return false
	print("FEL82 RULES PASS real contact and committed Umbra visibility")
	return true

func _follow_through(base: Dictionary) -> bool:
	var card: String = CASES[0]["card"]
	if not await _load(base, card): return false
	var lead_index: int = scene._combat_state["deck"]["hand"].find("guarded_step")
	await scene._on_card_pressed(lead_index)
	_hover(Fixture.HERO)
	var events: int = _card_events().size()
	_commit(Fixture.HERO)
	if not _check(await _wait(scene._card_follow_through_open), "previous card opens follow-through"): return false
	await scene._on_card_pressed(scene._combat_state["deck"]["hand"].find(card))
	_hover(Fixture.FAR)
	scene._refresh_board_hover_presentation()
	if not _check(scene._card_follow_through_open() and _hint_visible(), "next card shows No target during follow-through"): return false
	var hit_stop: Node = scene._combat_pacing.hit_stop
	var began: bool = hit_stop.request(LockDamage)
	var hidden_during_lock: bool = scene._hero_input_blocked() and not _hint_visible()
	hit_stop.cancel()
	if not _check(began and hidden_during_lock, "hit-stop hides the hint immediately without a stage refresh"): return false
	scene._refresh_stage_view()
	if not _check(not _hint_visible(), "unlock and stage refresh do not restore a stale hint"): return false
	_hover(CASES[0]["near"])
	_hover(Fixture.FAR)
	scene._refresh_board_hover_presentation()
	if not _check(_hint_visible(), "fresh legal hover restores the label after the lock"): return false
	await scene._on_board_tile_clicked(Fixture.FAR)
	if not _check(scene._card_follow_through.commit.get("kind") == "card" and not _hint_visible(), "buffered click hides label immediately"): return false
	scene._refresh_stage_view()
	if not _check(not _hint_visible(), "buffered click keeps label hidden through a stage refresh"): return false
	if not await _wait(_follow_play_finished.bind(events)): return false
	if not _receipt(events + 1, Fixture.FAR, CASES[0]["near"]): return false
	print("FEL82 RULES PASS follow-through lock, fresh hover, buffered hide and replay")
	return true

func _follow_play_finished(events: int) -> bool:
	return not scene._animation_lock and _card_events().size() == events + 2

func _open_fixture(base: Dictionary, hero: Vector2i, enemy: Vector2i, stage: String) -> Dictionary:
	var run: Dictionary = base.duplicate(true)
	var state: Dictionary = run["combat_state"]
	var grid: Array = []
	for _y: int in range(TestGridSize):
		var row: Array = []
		row.resize(TestGridSize)
		row.fill("floor")
		grid.append(row)
	state["grid"] = grid
	state["player"]["pos"] = hero
	state["enemies"][0]["pos"] = enemy
	state["umbra"] = scene._combat_engine._initial_umbra_state({"umbra_stage": stage})
	return run

func _concealed_route(base: Dictionary) -> bool:
	var clear_route: Dictionary = _open_fixture(base, ScoutOrigin, LitEnemy, "eclipse")
	clear_route["combat_state"]["umbra"]["light_sources"].append({"pos": LitEnemy, "radius": 0, "remaining_activations": 1})
	for hidden_tile: Vector2i in [NO_TILE, ScoutPath, ScoutLanding]:
		var run: Dictionary = clear_route.duplicate(true)
		var state: Dictionary = run["combat_state"]
		if hidden_tile.x >= 0:
			var follower: Dictionary = state["enemies"][0].duplicate(true)
			follower["id"] = int(follower["id"]) + 1
			follower["pos"] = hidden_tile
			state["enemies"].append(follower)
		if not await _select(run, "iron_wheel"): return false
		var engine: RefCounted = scene._combat_engine
		if hidden_tile.x >= 0 and not _check(not engine.is_enemy_visible_to_player(scene._combat_state, scene._combat_state["enemies"][1]),
			"route witness is concealed " + str(hidden_tile)): return false
		var combat_before: Dictionary = scene._combat_state.duplicate(true)
		_hover(ScoutLanding)
		await _settle()
		if not _check(scene._pending_target_tiles.has(ScoutLanding) and not _hint_visible() and scene._combat_state == combat_before,
			"hidden route and landing bodies do not change the visible follow-up hint " + str(hidden_tile)): return false
	print("FEL82 RULES PASS concealed path and landing privacy")
	return true

func _other_legal_targets(base: Dictionary) -> bool:
	var run: Dictionary = _open_fixture(base, Fixture.HERO, FarEnemy, "heart")
	if not await _select(run, "hearth_rush"): return false
	_hover(Fixture.FAR)
	await _settle()
	if not _check(scene._pending_target_tiles.has(Fixture.FAR) and not _hint_visible(), "Heart Umbra surface placement is a legal follow-up"): return false
	var events: int = _card_events().size()
	await scene._on_board_tile_clicked(Fixture.FAR)
	var payload: Dictionary = _card_events().back().get("payload", {})
	if not _check(_card_events().size() == events + 1 and payload.get("move_attack_aim") == "ground_target_in_reach", "surface follow-up counts in analytics"): return false

	var with_puppet: Dictionary = run.duplicate(true)
	with_puppet["relics"] = ["hollow_puppet"]
	with_puppet["combat_state"]["relics"] = ["hollow_puppet"]
	with_puppet["combat_state"]["illusions"] = [{"id": 1, "pos": PuppetTile, "hp": PuppetHealth, "max_hp": PuppetHealth}]
	if not await _select(with_puppet, "shield_charge"): return false
	_hover(Fixture.FAR)
	await _settle()
	if not _check(scene._pending_target_tiles.has(Fixture.FAR) and not _hint_visible(), "visible Hollow Puppet ally is a legal follow-up"): return false
	var displaced: Dictionary = _open_fixture(base, ScoutOrigin, ScoutPath, "heart")
	displaced["combat_state"]["traps"].append({"id": "contact_air", "pos": AirTrapTile, "element": "air", "damage": ContactTrapDamage})
	if not await _select(displaced, "gust_step"): return false
	var engine: RefCounted = scene._combat_engine
	var after: Dictionary = engine.apply_player_action(scene._preview_combat_state, scene._pending_actions[0], AirTrapTile)
	if not _check(engine.is_enemy_visible_to_player(scene._combat_state, scene._combat_state["enemies"][0])
		and after["enemies"][0]["pos"] == ScoutLanding
		and not engine.is_tile_visible_to_player(scene._combat_state, ScoutLanding), "Air trap moves a known enemy to a previously unseen tile"): return false
	_hover(AirTrapTile)
	await _settle()
	if not _check(scene._pending_target_tiles.has(AirTrapTile) and not _hint_visible(), "known enemy's displaced tile counts as a legal follow-up"): return false
	print("FEL82 RULES PASS Heart Umbra floor, Hollow Puppet and displaced targets")
	return true

func _keyboard_focus_boundaries(base: Dictionary) -> bool:
	var card: String = CASES[0]["card"]
	if not await _select(base, card): return false
	await _focus_for_keyboard(Fixture.ENEMY)
	if not _check(scene._focused_move_attack_shortcut_tile() == Fixture.ENEMY, "live keyboard enemy focus offers the shortcut"): return false
	var motion := InputEventMouseMotion.new()
	motion.position = _board_point(Fixture.FAR)
	await scene._input(motion)
	_hover(Fixture.FAR)
	await _settle()
	if not _check(not KeyboardTarget.active(scene) and scene._focused_move_attack_shortcut_tile() == NO_TILE and _hint_visible(),
		"mouse takeover clears keyboard shortcut focus and shows the floor hint"): return false
	var events: int = _card_events().size()
	await _press_keyboard("ui_accept")
	if not _check(_ground_keyboard_receipt(events), "Enter after takeover follows release floor confirmation"): return false

	var trapped: Dictionary = _open_fixture(base, Fixture.HERO, FarEnemy, "clear")
	trapped["combat_state"]["traps"].append({"id": "focused_trap", "pos": FocusedTrap, "element": "fire", "damage": ContactTrapDamage})
	if not await _select(trapped, card): return false
	await _focus_for_keyboard(FocusedTrap)
	if not _check(scene._controller_board_tile == FocusedTrap and not scene._shortcut_plan_for_tile(scene._active_card_preview(), FocusedTrap).is_empty()
		and scene._focused_move_attack_shortcut_tile() == NO_TILE, "a focused trap has a pointer shortcut but no focused enemy shortcut"): return false
	events = _card_events().size()
	await _press_keyboard("ui_accept")
	if not _check(_ground_keyboard_receipt(events) and not scene._combat_state["traps"].is_empty(), "focused trap keeps the release keyboard confirmation"): return false
	var router: Node = root.get_node("InputRouter")
	router.set_modality("controller")
	if not await _select(trapped, card): return false
	scene._controller_region = "board"
	scene._controller_set_board_tile(FocusedTrap)
	if not _check(scene._controller_board_tile == FocusedTrap and scene._focused_move_attack_shortcut_tile() == NO_TILE,
		"controller focus also excludes traps from the enemy-only shortcut"): return false
	var accept := InputEventJoypadButton.new()
	accept.button_index = JOY_BUTTON_A
	accept.pressed = true
	events = _card_events().size()
	await scene._input(accept)
	if not _check(_card_events().size() == events + 1 and scene._combat_state["traps"].is_empty(), "controller keeps the release trap action"): return false
	router.set_modality("pointer")
	print("FEL82 RULES PASS mouse takeover and focused trap confirmation")
	return true

func _focus_for_keyboard(tile: Vector2i) -> void:
	await _press_keyboard("ui_right")
	scene._controller_set_board_tile(tile)
	await _settle()

func _press_keyboard(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	await scene._input(event)

func _ground_keyboard_receipt(previous_events: int) -> bool:
	var rows: Array[Dictionary] = _card_events()
	if rows.size() != previous_events + 1: return false
	var payload: Dictionary = rows.back()["payload"]
	return payload.get("move_attack_aim") in ["ground_target_in_reach", "ground_no_target"] and payload.get("enemy_hp_damage") == 0

func _immobilized_receipt(base: Dictionary) -> bool:
	var target: Vector2i = Fixture.HERO + Vector2i.RIGHT
	var run: Dictionary = _open_fixture(base, Fixture.HERO, target, "clear")
	run["combat_state"]["player_turn_restrictions"]["immobilized"] = true
	if not await _select(run, "sidestep_slash"): return false
	if not _check(scene._pending_action_index > 0 and scene._pending_target_tiles.has(target), "Immobilized skips Move and offers the strike"): return false
	var events: int = _card_events().size()
	_hover(target)
	await scene._on_board_tile_clicked(target)
	var rows: Array[Dictionary] = _card_events()
	if not _check(rows.size() == events + 1, "Immobilized strike emits exactly one receipt"): return false
	var payload: Dictionary = rows.back()["payload"]
	if not _check(payload.get("move_attack_aim") == "enemy" and payload.get("move_decision_tile") == _tile_payload(Fixture.HERO)
		and payload.get("target_decision_tile") == _tile_payload(target) and int(payload.get("target_decision_count", 0)) == 1
		and int(payload.get("enemy_hp_damage", 0)) > 0, "Immobilized receipt records the strike and the hero's tile"): return false
	print("FEL82 RULES PASS Immobilized strike receipt")
	return true
