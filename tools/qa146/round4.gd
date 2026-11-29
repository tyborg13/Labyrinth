extends "res://tools/qa146/round2.gd"

const HandInstances = preload("res://scripts/combat_hand_instances.gd")
const Bindings = preload("res://scripts/key_bindings.gd")
const PATCH_UP := "patch_up"
const HELD_SLOT: int = 0
const PLAY_TIMEOUT_MS: int = 5000
const RECHECK_SHIFT := Vector2(180.0, 0.0)
const UNHELD_MOTION := Vector2(14.0, 0.0)
const BADGE_SAMPLE := Vector2(0.33, 0.85)


func _run_special() -> bool:
	_case = {"fight": FIGHT, "size": HAND_SIZE, "interaction": "round4"}
	var findings: Dictionary = {}
	if not await begin("stuck-press"): return true
	findings["STUCK_PRESS"] = await _stuck_press()
	if not await begin("settle-recheck"): return true
	findings["SETTLE_RECHECK"] = await _settle_recheck()
	if not await begin("badge-press"): return true
	findings["BADGE_PRESS"] = await _badge_press()
	if not await begin("duplicate-copy"): return true
	findings["DUPLICATE_COPY"] = await _duplicate_copy()
	var passed: int = 0
	for finding: String in findings:
		var result: Dictionary = findings[finding]
		passed += int(result["passed"])
		print("QA146R4 %s %s %s" % [finding, result["evidence"], "PASS" if result["passed"] else "FAIL"])
	_json(_output.path_join("round4.json"), findings)
	if passed != findings.size():
		_abort("QA-146 preservation proof passed %d/%d findings" % [passed, findings.size()])
	else:
		print("QA146R4 PASS findings=%d" % passed)
	return true


func _stuck_press() -> Dictionary:
	var index: int = _hand().find(PATCH_UP)
	var card: Card = _card(HELD_SLOT)
	var fan: Control = _scene.hand_box
	point(_world_point(card, Vector2(0.5, 0.5)))
	await tick(SETTLE)
	point(_world_point(card, Vector2(0.5, 0.5)))
	button(MOUSE_BUTTON_LEFT, true)
	var captured: bool = fan.pointer_press_card == card
	var number: Key = (KEY_1 + index) as Key
	key(number, true)
	key(number, false)
	await tick()
	key(number, true)
	key(number, false)
	var deadline: int = Time.get_ticks_msec() + PLAY_TIMEOUT_MS
	while not _scene._animation_lock and _hand().has(PATCH_UP) and Time.get_ticks_msec() < deadline:
		await process_frame
	var released_during_play: bool = _scene._animation_lock
	button(MOUSE_BUTTON_LEFT, false)
	var released: bool = fan.pointer_press_card == null
	while _scene._animation_lock and Time.get_ticks_msec() < deadline:
		await process_frame
	var played: bool = not _scene._animation_lock and not _hand().has(PATCH_UP)
	await tick(SETTLE)
	point(_world_point(_card(HELD_SLOT), Vector2(0.5, 0.5)))
	point(_pointer + UNHELD_MOTION)
	var dragged: bool = _scene._drag_card_index >= 0
	button(MOUSE_BUTTON_LEFT, true)
	var next_press_ok: bool = fan.pointer_press_card == _card(HELD_SLOT)
	button(MOUSE_BUTTON_LEFT, false)
	return {"passed": captured and released_during_play and released and played and next_press_ok and not dragged,
		"evidence": "captured=%s released_during_play=%s released=%s number_played=%s next_press_ok=%s drag_without_button=%s"
			% [captured, released_during_play, released, played, next_press_ok, dragged]}


func _settle_recheck() -> Dictionary:
	var cards: Array[String]
	cards.assign([PATCH_UP, "quick_stab"])
	HandInstances.replace_all(_scene._combat_state["deck"], cards)
	_refresh_hand()
	await tick(SETTLE)
	var fan: Control = _scene.hand_box
	var origins: Array[Dictionary] = fan.close_slide_origins()
	var starts: Dictionary = {}
	for index: int in range(origins.size()):
		origins[index]["center"] += RECHECK_SHIFT
		starts[fan.get_child(index)] = origins[index]
	fan.begin_close_slide(starts)
	point(_trailing_point(_card(1)))
	var moving_owner: int = _scene._hovered_card_index
	await tick(SETTLE)
	var resting_owner: int = _scene._hovered_card_index
	return {"passed": moving_owner == 1 and resting_owner == -1 and fan.emphasized_index() == -1,
		"evidence": "moving_owner=%d rested_owner=%d" % [moving_owner, resting_owner]}


func _badge_press() -> Dictionary:
	var deck: Dictionary = _scene._combat_state["deck"]
	HandInstances.replace_at(deck, 0, EMPOWER_CARD)
	_refresh_hand()
	await tick(SETTLE)
	var card: Card = _card(0)
	point(_world_point(card, Vector2(0.5, 0.5)))
	await tick(SETTLE)
	var seal: Control = card.get_node("EmpowerSeal")
	var saved: Dictionary = Bindings.defaults()
	var bindings: Dictionary = saved.duplicate()
	bindings[Bindings.EMPOWER] = KEY_F12
	Bindings.apply(bindings)
	Empower.sync_widgets(_scene)
	var endpoint: Vector2 = seal.get_global_transform_with_canvas() * (seal.size * BADGE_SAMPLE)
	var fan: Control = _scene.hand_box
	point(endpoint)
	var target: Control = fan.surface_at_point(endpoint)
	button(MOUSE_BUTTON_LEFT, true)
	var armed: bool = card._hand_pressed_seal == seal
	var charged_on_press: bool = _scene._hand_card_empowered(0)
	button(MOUSE_BUTTON_LEFT, false)
	Bindings.apply(saved)
	var charged_on_release: bool = _scene._hand_card_empowered(0)
	var played: bool = _scene._selected_card_index >= 0 or not _hand().has(EMPOWER_CARD)
	return {"passed": target == seal and armed and not charged_on_press and charged_on_release and not played,
		"evidence": "target=%s armed=%s charged_on_press=%s charged_on_release=%s played=%s"
			% [target.name if target != null else "none", armed, charged_on_press, charged_on_release, played]}


func _duplicate_copy() -> Dictionary:
	var cards: Array[String]
	cards.assign([EMPOWER_CARD, EMPOWER_CARD])
	var deck: Dictionary = _scene._combat_state["deck"]
	HandInstances.replace_all(deck, cards)
	_refresh_hand()
	await tick(SETTLE)
	var left: Card = _card(0)
	var right: Card = _card(1)
	point(_world_point(left, Vector2(0.3, 0.5)))
	button(MOUSE_BUTTON_LEFT, true)
	var left_captured: bool = _scene.hand_box.pointer_press_card == left
	HandInstances.remove_at(deck, 0)
	_refresh_hand()
	button(MOUSE_BUTTON_LEFT, false)
	var dropped: bool = _scene.hand_box.pointer_press_card == null and _scene._selected_card_index == -1 and _card(0) == right

	point(NO_POINTER)
	HandInstances.append(deck, EMPOWER_CARD)
	_refresh_hand()
	await tick(SETTLE)
	right = _card(1)
	point(_world_point(right, Vector2(0.7, 0.5)))
	await tick(SETTLE)
	var seal: Control = right.get_node("EmpowerSeal")
	point(_world_point(seal, Vector2(0.5, 0.5)))
	button(MOUSE_BUTTON_LEFT, true)
	var right_captured: bool = _scene.hand_box.pointer_press_card == right and right._hand_pressed_seal == seal
	HandInstances.remove_at(deck, 0)
	_refresh_hand()
	var retained: bool = _card(0) == right and _scene.hand_box.pointer_press_card == right
	button(MOUSE_BUTTON_LEFT, false)
	var toggled: bool = _scene._hand_card_empowered(0)
	return {"passed": left_captured and dropped and right_captured and retained and toggled,
		"evidence": "left_captured=%s left_dropped=%s right_captured=%s right_retained=%s right_toggled=%s"
			% [left_captured, dropped, right_captured, retained, toggled]}
