extends RefCounted
class_name ControllerNavigation

const InputRouter = preload("res://scripts/input_router.gd")
const EmpowerUi = preload("res://scripts/card_empower_controller.gd")
const SectionMapPanel = preload("res://scripts/section_map_panel.gd")
const GrimoirePanelScript = preload("res://scripts/grimoire_panel.gd")

const DIRECTION_THRESHOLD: float = 0.48
const DIRECTION_DOMINANCE: float = 1.25
const CURSOR_DEADZONE: float = 0.24
const REPEAT_ENTER_THRESHOLD: float = 0.54
const REPEAT_RELEASE_THRESHOLD: float = 0.30
const REPEAT_INITIAL_DELAY_MSEC: int = 400
const REPEAT_INTERVAL_MSEC: int = 120

static func direction_from_event(event: InputEvent) -> Vector2:
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_LEFT:
				return Vector2.LEFT
			JOY_BUTTON_DPAD_RIGHT:
				return Vector2.RIGHT
			JOY_BUTTON_DPAD_UP:
				return Vector2.UP
			JOY_BUTTON_DPAD_DOWN:
				return Vector2.DOWN
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if absf(motion.axis_value) < DIRECTION_THRESHOLD:
			return Vector2.ZERO
		match motion.axis:
			JOY_AXIS_LEFT_X:
				return Vector2(signf(motion.axis_value), 0.0)
			JOY_AXIS_LEFT_Y:
				return Vector2(0.0, signf(motion.axis_value))
	return Vector2.ZERO

static func best_candidate_in_direction(origin: Vector2, direction: Vector2, candidates: Array[Dictionary], current_key: String = "") -> Dictionary:
	if direction.length_squared() <= 0.001:
		return {}
	var normalized_direction: Vector2 = direction.normalized()
	var best: Dictionary = {}
	var best_score: float = INF
	for candidate: Dictionary in candidates:
		if str(candidate.get("key", "")) == current_key:
			continue
		var point: Vector2 = candidate.get("point", origin)
		var delta: Vector2 = point - origin
		var distance: float = delta.length()
		if distance <= 0.01:
			continue
		var alignment: float = delta.normalized().dot(normalized_direction)
		if alignment < 0.34:
			continue
		var lateral_penalty: float = absf(delta.normalized().cross(normalized_direction))
		var score: float = distance * (1.0 + lateral_penalty * 2.8) + (1.0 - alignment) * 420.0
		if score < best_score:
			best_score = score
			best = candidate
	return best

static func nearest_candidate(point: Vector2, candidates: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = {}
	var best_distance_squared: float = INF
	for candidate: Dictionary in candidates:
		var candidate_point: Vector2 = candidate.get("point", point)
		var distance_squared: float = point.distance_squared_to(candidate_point)
		if distance_squared < best_distance_squared:
			best_distance_squared = distance_squared
			best = candidate
	return best

static func first_room_candidate(origin: Vector2, direction: Vector2, candidates: Array[Dictionary]) -> Dictionary:
	# A room can inherit a free cursor directly over a door after travel.
	# Explicit directional input can acquire it while idle Accept stays unarmed.
	var nearby: Dictionary = nearest_candidate_within_radius(origin, candidates, 0.0)
	if not nearby.is_empty():
		return nearby
	var ahead: Dictionary = best_candidate_in_direction(origin, direction, candidates)
	return ahead if not ahead.is_empty() else nearest_candidate(origin, candidates)

static func nearest_candidate_within_radius(point: Vector2, candidates: Array[Dictionary], default_radius: float) -> Dictionary:
	var best: Dictionary = {}
	var best_distance_squared: float = INF
	for candidate: Dictionary in candidates:
		var candidate_point: Vector2 = candidate.get("point", point)
		var radius: float = maxf(0.0, float(candidate.get("snap_radius", default_radius)))
		var distance_squared: float = point.distance_squared_to(candidate_point)
		if distance_squared > radius * radius or distance_squared >= best_distance_squared:
			continue
		best_distance_squared = distance_squared
		best = candidate
	return best

static func cursor_velocity(stick: Vector2, deadzone: float = CURSOR_DEADZONE) -> Vector2:
	var magnitude: float = stick.length()
	if magnitude <= deadzone:
		return Vector2.ZERO
	var scaled_magnitude: float = clampf((magnitude - deadzone) / maxf(0.001, 1.0 - deadzone), 0.0, 1.0)
	return stick.normalized() * scaled_magnitude

static func dominant_direction(stick: Vector2, threshold: float = REPEAT_ENTER_THRESHOLD) -> Vector2:
	if stick.length() < threshold:
		return Vector2.ZERO
	if absf(stick.x) >= absf(stick.y):
		return Vector2(signf(stick.x), 0.0)
	return Vector2(0.0, signf(stick.y))

static func repeat_step(stick: Vector2, previous_direction: Vector2, next_repeat_msec: int, now_msec: int) -> Dictionary:
	var direction: Vector2 = Vector2.ZERO
	if previous_direction != Vector2.ZERO:
		if stick.length() >= REPEAT_RELEASE_THRESHOLD:
			direction = previous_direction
	else:
		direction = dominant_direction(stick, REPEAT_ENTER_THRESHOLD)
	if direction == Vector2.ZERO:
		return {
			"direction": Vector2.ZERO,
			"next_repeat_msec": 0,
			"step": Vector2.ZERO,
		}
	if previous_direction == Vector2.ZERO or direction != previous_direction:
		return {
			"direction": direction,
			"next_repeat_msec": now_msec + REPEAT_INITIAL_DELAY_MSEC,
			"step": direction,
		}
	if now_msec >= next_repeat_msec:
		return {
			"direction": direction,
			"next_repeat_msec": next_repeat_msec + REPEAT_INTERVAL_MSEC,
			"step": direction,
		}
	return {
		"direction": direction,
		"next_repeat_msec": next_repeat_msec,
		"step": Vector2.ZERO,
	}

static func wrapped_index(current_index: int, direction: int, count: int) -> int:
	if count <= 0:
		return -1
	if current_index < 0 or current_index >= count:
		return 0 if direction >= 0 else count - 1
	return posmod(current_index + (1 if direction >= 0 else -1), count)

static func gui_action(event: InputEvent) -> StringName:
	for action: StringName in [&"ui_focus_next", &"ui_focus_prev", &"ui_left", &"ui_right", &"ui_up", &"ui_down"]:
		if event.is_action_pressed(action, true, true): return action
	return &""

static func gui_destination(current: Control, action: StringName) -> Control:
	match action:
		&"ui_focus_next": return current.find_next_valid_focus()
		&"ui_focus_prev": return current.find_prev_valid_focus()
		&"ui_left": return current.find_valid_focus_neighbor(SIDE_LEFT)
		&"ui_right": return current.find_valid_focus_neighbor(SIDE_RIGHT)
		&"ui_up": return current.find_valid_focus_neighbor(SIDE_TOP)
		&"ui_down": return current.find_valid_focus_neighbor(SIDE_BOTTOM)
	return null

static func combat_activity(scene: Node, event: InputEvent) -> bool:
	if event is InputEventJoypadMotion:
		if event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			if scene._controller_uses_gui_focus(): return scene._combat_controller_gui_activity(event)
			# A live pointer drag already uses the router's threshold for cancellation.
			if scene._drag_card_index >= 0: return absf(event.axis_value) >= InputRouter.JOYSTICK_ACTIVITY_THRESHOLD
			return controller_stick_sample_moves(scene, event)
		if event.axis == JOY_AXIS_RIGHT_X and scene._visible_control(scene._large_map_scrim):
			return float(scene._large_map_view.get("_scroll_max")) > 0.0 and absf(event.axis_value) >= SectionMapPanel.SCROLL_STICK_DEADZONE
		if event.axis == JOY_AXIS_RIGHT_Y and scene._visible_control(scene._grimoire_scrim):
			return absf(event.axis_value) > GrimoirePanelScript.DETAIL_STICK_DEADZONE
		return false
	if not event is InputEventJoypadButton or not event.pressed: return false
	var accept: bool = event.is_action_pressed(InputRouter.ACTION_ACCEPT)
	if accept and (scene._combat_pacing.enemies_active or scene._guided_tutorial_requires_continue()): return true
	var bumper: bool = event.is_action_pressed(InputRouter.ACTION_HAND_PREVIOUS) or event.is_action_pressed(InputRouter.ACTION_HAND_NEXT)
	if bumper and scene._visible_control(scene._upgrade_scrim): return true
	if scene._controller_uses_gui_focus(): return scene._combat_controller_gui_activity(event)
	if bumper:
		return (scene._selected_card_index >= 0 and (scene._current_action_is_aimed_aoe() or scene._force_aim_rotation_available())) \
			or (scene._controller_region == "hand" and controller_can_cycle_hand(scene))
	if event.is_action_pressed(InputRouter.ACTION_EMPOWER):
		return EmpowerUi.can_attempt(scene, EmpowerUi.index_for_input(scene, true))
	if event.is_action_pressed(InputRouter.ACTION_PASS):
		return not scene._pending_umbra_commit_locked and not scene._pending_card_requires_confirmation() and scene._combat_engine.is_player_turn(scene._combat_state)
	if accept:
		if not scene._controller_focus_candidate.is_empty() or scene._controller_board_tile != scene.INVALID_TARGET_TILE: return true
		return scene._controller_region == "hand" and not (scene._combat_state.get("deck", {}).get("hand", []) as Array).is_empty()
	if event.is_action_pressed(InputRouter.ACTION_CANCEL):
		return scene._controller_hand_focused or scene._board_targeting_active() or scene._focused_intent_enemy_id >= 0 or scene._drag_card_index >= 0
	if event.is_action_pressed(InputRouter.ACTION_HAND_TOGGLE):
		return not (scene._combat_state.get("deck", {}).get("hand", []) as Array).is_empty() or scene._guided_tutorial_hard_gate_active() or scene._controller_region == "hand"
	if event.is_action_pressed(InputRouter.ACTION_MENU) or event.is_action_pressed(InputRouter.ACTION_MAP): return true
	var direction: Vector2 = direction_from_event(event)
	return direction != Vector2.ZERO and (scene._controller_region == "board" or controller_hand_direction_moves(scene, direction))

static func controller_can_cycle_hand(scene: Node) -> bool:
	var hand: Array = scene._combat_state.get("deck", {}).get("hand", [])
	if hand.is_empty(): return false
	if scene._guided_tutorial_hard_gate_active() and scene._guided_tutorial_card_selection_phases().has(scene._guided_tutorial_phase_id):
		var indices: Array[int] = scene._guided_tutorial_playable_card_indices()
		return indices.size() > 1 or (not indices.is_empty() and not indices.has(scene._controller_hand_index))
	return hand.size() > 1 or scene._controller_hand_index < 0 or scene._selected_card_index >= 0

static func controller_hand_direction_moves(scene: Node, direction: Vector2) -> bool:
	if direction == Vector2.ZERO: return false
	return direction.y < 0.0 if absf(direction.y) > absf(direction.x) else controller_can_cycle_hand(scene)

static func controller_stick_sample_moves(scene: Node, event: InputEventJoypadMotion) -> bool:
	var next: Vector2 = scene._controller_stick
	if event.axis == JOY_AXIS_LEFT_X: next.x = event.axis_value
	else: next.y = event.axis_value
	if scene._controller_region == "board" or scene._board_targeting_active():
		return cursor_velocity(next) != Vector2.ZERO and not next.is_equal_approx(scene._controller_stick)
	var direction: Vector2 = dominant_direction(next)
	return controller_hand_direction_moves(scene, direction) and not next.is_equal_approx(scene._controller_stick)
