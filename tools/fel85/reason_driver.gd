extends "fixture.gd"
## Shared real input and state staging for the focused checks and capture.

const Feedback = preload("res://scripts/target_click_feedback.gd")
const Resolver = preload("res://scripts/card_unplayable_reason.gd")
const EngineRules = preload("res://scripts/combat_engine.gd")
const HandInstances = preload("res://scripts/combat_hand_instances.gd")
const RANGED_CARD := "stormstring_shot"
const TARGET_CARD := "pale_spark"
const MOVE_CARD := "flowing_step"
const FAR_ENEMY := Vector2i(5, 1)
const ADJACENT_ENEMY := Vector2i(4, 5)
const FREEZE_ACTIVATIONS := 1
const DRAG_VECTOR := Vector2(0, -30)
const HOLD_MIDDLE_USEC := int((Feedback.IN_SECONDS + Feedback.HOLD_SECONDS * 0.5) * 1000000.0)

var feedback: CanvasLayer
var label: Control

func _prepare_feedback() -> void:
	feedback = scene._click_feedback()
	label = feedback.reason_label

func _reason_run(card: String, condition: String) -> Dictionary:
	var cards: Array = FULL_HAND.duplicate()
	cards[0] = card
	var run: Dictionary = _run_with_hand(cards)
	var state: Dictionary = run["combat_state"]
	match condition:
		"budget":
			state["cards_played_this_turn"] += scene._combat_engine.cards_remaining_this_turn(state)
		"shocked", "immobilized":
			state["player_turn_restrictions"][condition] = true
			if card == "sidestep_slash": state["enemies"][0]["pos"] = ADJACENT_ENEMY
		"out_of_range":
			state["enemies"][0]["pos"] = FAR_ENEMY
		"umbra":
			state["umbra"]["stage"] = EngineRules.UMBRA_STAGE_ECLIPSE
			state["umbra"]["vision_activations"] = 0
			state["umbra"]["stage_reduction"] = 0
			(state["umbra"]["light_sources"] as Array).clear()
	return run

func _load_reason(card: String, condition: String, reduced: bool = false) -> void:
	await _load(_reason_run(card, condition), reduced)
	if condition == "frozen":
		# Save normalization strips legacy Frozen. Stage a live activation instead.
		scene._combat_state["player"]["freeze"] = FREEZE_ACTIVATIONS
		scene._combat_state = scene._combat_engine.prepare_next_player_turn(scene._combat_state)
		scene._mark_combat_preview_state_changed()
		scene._refresh_hand_panel()
		await _settle()

func _mouse(index: int, dragging: bool = false) -> void:
	var point: Vector2 = _card_point(index)
	_motion(point)
	_button(point, true)
	if dragging:
		_motion(point + DRAG_VECTOR, point, true)
		point += DRAG_VECTOR
	_button(point, false)

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	canvas.push_input(event, true)
	event = event.duplicate() as InputEventKey
	event.pressed = false
	canvas.push_input(event, true)

func _joy(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		canvas.push_input(event, true)

func _focus_first_card() -> bool:
	root.get_node("InputRouter").set_modality("controller")
	await _settle()
	if scene._controller_region != "hand" or not scene._controller_hand_focused:
		_joy(JOY_BUTTON_X)
	for _card_index: int in range(scene.hand_box.get_child_count()):
		if _first_card_focused(): break
		_joy(JOY_BUTTON_RIGHT_SHOULDER)
	return await _wait(_first_card_focused)

func _first_card_focused() -> bool:
	return scene._controller_region == "hand" and scene._controller_hand_focused and scene._controller_hand_index == 0

func _in_middle_hold() -> bool:
	return label.visible and Clock.ticks_usec(false) - feedback.reason_started_usec >= HOLD_MIDDLE_USEC

func _matches_anchor(index: int) -> bool:
	var card: CardWidget = _card(index)
	var rect: Rect2 = card.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, card.size)
	var safe: Rect2 = canvas.get_visible_rect().grow(-Typography.SAFE_MARGIN)
	var ideal := Vector2(rect.get_center().x - label.size.x * 0.5, rect.position.y - label.size.y - Feedback.REASON_CARD_GAP)
	var expected: Vector2 = ideal.clamp(safe.position, safe.end - label.size)
	var panel: Control = scene.get("_combat_objective_hud")
	var clear_of_panel: bool = true
	if panel != null and panel.is_visible_in_tree():
		var blocked: Rect2 = (panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, panel.size)).grow(Feedback.REASON_CARD_GAP)
		if blocked.intersects(Rect2(expected, label.size)): expected.x = minf(blocked.end.x, safe.end.x - label.size.x)
		clear_of_panel = not blocked.grow(-1.0).intersects(label.get_rect())
	return label.position.is_equal_approx(expected) and clear_of_panel and safe.encloses(label.get_rect()) and feedback.layer > scene.get_node("UiLayer").layer
