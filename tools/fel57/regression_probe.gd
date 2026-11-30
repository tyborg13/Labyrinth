extends "res://tools/fel53/chain_probe.gd"
## The fel-53 combat fixture and cubic clock, with interruptions at the fan boundary.

const ACTION_ENTRIES := ["close_slide", "held_close_slide", "resume_close_slide", "staged_draw", "reflow", "configure_layout"]
const ACTION_TICKS := [1, 2, 3, 6, 10]
const ACTION_HANDS := [5, 7, 9]
const HELD_FRAMES: int = 3
const FOCUS_INPUTS := ["mouse", "keyboard", "controller"]
const KEYBOARD_FOCUS_INDEX: int = 4
const REDUCED_REFIT_FRAMES: int = 4
const MEASUREMENT_EPSILON: float = 0.002

func _run() -> void:
	_configure_window(DESKTOP)
	var group: String = _arg("--group")
	var actions: int = 0
	var reduced: int = 0
	var focus: int = 0
	if group.is_empty() or group == "action":
		for cards: int in ACTION_HANDS:
			for source: int in [0, cards - 1]:
				for entry: String in ACTION_ENTRIES:
					for tick: int in ACTION_TICKS:
						var label: String = "entry=%s tick=%d hand=%d side=%s" % [entry, tick, cards, "left" if source == 0 else "right"]
						if not _arg("--case").is_empty() and not label.contains(_arg("--case")):
							continue
						await _action_case(cards, source, entry, tick, label)
						actions += 1
	if group.is_empty() or group == "reduced":
		for queued: bool in [false, true]:
			await _reduced_case(queued)
			reduced += 1
	if group.is_empty() or group == "focus":
		for input: String in FOCUS_INPUTS:
			await _focus_case(input)
			focus += 1
		await _focus_case("keyboard", true)
	_check(actions + reduced + focus > 0, "selected at least one fel-57 case")
	print("FEL57 CHECK action=%d reduced=%d focus=%d %s" % [actions, reduced, focus, "FAIL" if _failed else "PASS"])
	quit(1 if _failed else 0)

func _action_case(cards: int, source: int, entry: String, tick: int, label: String) -> void:
	var scene: Node = await _drag(cards, source)
	var fan: HandFanContainer = scene.hand_box
	for frame: int in range(tick):
		await process_frame
	var before: Array[float] = _centers(fan)
	match entry:
		"reflow":
			_queue_refit(scene)
		"configure_layout":
			fan.configure_layout(fan.resting_gap(), true)
		"resume_close_slide":
			_start_action(scene, "held_close_slide")
			for frame: int in range(HELD_FRAMES):
				await process_frame
			_check(not fan.is_processing(), label + " stays held")
			_check(_furthest_step(before, _centers(fan)) <= PIXEL_LIMIT, label + " holds the drawn pose until resumed")
			fan.resume_close_slide()
		_:
			_start_action(scene, entry)
	fan.apply_layout_immediately()
	var immediate: Array[float] = _centers(fan)
	await process_frame
	var next: Array[float] = _centers(fan)
	if entry == "held_close_slide":
		_check(not fan.is_processing(), label + " stays held")
		fan.resume_close_slide()
	await _settle(scene)
	var end: Array[float] = _centers(fan)
	var max_jump: float = 0.0
	var allowance: float = 0.0
	var seconds: float = Fan.CLOSE_SLIDE_SECONDS if entry.ends_with("close_slide") else Fan.SPREAD_EASE_SECONDS
	var step_fraction: float = 1.0 - pow(1.0 - STEP_SECONDS / seconds, 3.0)
	for index: int in range(cards):
		if index == source:
			continue
		var jump: float = absf(immediate[index] - before[index])
		var step: float = absf(next[index] - immediate[index])
		var budget: float = absf(end[index] - immediate[index]) * step_fraction
		_check(jump <= PIXEL_LIMIT and step <= budget + PIXEL_LIMIT, "%s slot=%d jump=%.3f step=%.3f budget=%.3f" % [label, index, jump, step, budget])
		if jump > max_jump:
			max_jump = jump
			allowance = 0.0
		if step - budget > max_jump - allowance:
			max_jump = step
			allowance = budget
	print("FEL57 ACTION %s max_jump_px=%.2f allowance_px=%.2f" % [label, max_jump, allowance])
	_check(not fan.is_processing(), label + " settles")
	scene.queue_free()
	await process_frame

func _queue_refit(scene: Node) -> void:
	var key: Vector3 = scene.get("_hand_hud_fit_key")
	key.x += HUD_EDGE_CHANGE
	var fan: HandFanContainer = scene.hand_box
	scene._configure_combat_hand_layout(fan.get_child_count(), fan.get_child(0).custom_minimum_size, key)

func _reduced_case(queued: bool) -> void:
	var scene: Node = await _drag(DRAG_CAPTURE_CARDS)
	var fan: HandFanContainer = scene.hand_box
	await process_frame
	_check(not (fan.get("_hud_handoff_starts") as Dictionary).is_empty(), "Reduced Motion interrupts an active handoff")
	if queued:
		_queue_refit(scene)
		_check(fan.get("_layout_reflow_pending"), "a refit is queued before Settings changes")
	var panel: Control = scene.get("_settings_panel")
	var button: Button = panel.get("_controls")["reduced_motion"]
	button.button_pressed = true
	_check(scene._reduced_motion_enabled(), "the real Settings button applied the preference")
	await process_frame
	var off_target: float = 0.0
	for slot: Control in fan.get_children():
		off_target = maxf(off_target, absf(_center(slot).x - fan.resting_slot_rect(slot).get_center().x))
	var processing: bool = fan.is_processing()
	var restart: bool = false
	var snapped: Array[float] = _centers(fan)
	for frame: int in range(REDUCED_REFIT_FRAMES):
		await process_frame
		restart = restart or fan.is_processing() or _furthest_step(snapped, _centers(fan)) > MEASUREMENT_EPSILON
	print("FEL57 REDUCED path=settings_button frame1_off_target_px=%.2f processing=%s refit_restart=%s queued_refit=%s" % [off_target, processing, restart, queued])
	_check(off_target <= MEASUREMENT_EPSILON and not processing and not restart, "Reduced Motion snaps and stays idle")
	button.button_pressed = false
	await process_frame
	_check(not fan.is_processing() and _furthest_step(snapped, _centers(fan)) <= MEASUREMENT_EPSILON, "re-enabling motion leaves the hand still")
	scene.queue_free()
	await process_frame

func _focus_case(input: String, clearance_priority: bool = false) -> void:
	var scene: Node = await _drag(DRAG_CAPTURE_CARDS)
	var fan: HandFanContainer = scene.hand_box
	await process_frame
	scene._cancel_drag_play()
	fan.apply_layout_immediately()
	_check(not (fan.get("_hud_handoff_starts") as Dictionary).is_empty(), "focus interrupts the drag-cancel handoff")
	var right: int = fan.get_child_count() - 1
	var focus_index: int = KEYBOARD_FOCUS_INDEX if input == "keyboard" and not clearance_priority else right
	var frames: Array[Array]
	frames.append(_centers(fan))
	match input:
		"mouse":
			var card: CardWidget = scene._hand_card_control(right)
			_move_pointer(_center(card))
		"keyboard":
			var key := InputEventKey.new()
			key.keycode = KEY_1 + focus_index
			key.pressed = true
			root.push_input(key, true)
			_check(scene.get("_selected_card_index") == focus_index, "number key selected the focused card")
		"controller":
			scene.set("_controller_hand_index", 0)
			var button := InputEventJoypadButton.new()
			button.button_index = JOY_BUTTON_LEFT_SHOULDER
			button.pressed = true
			root.push_input(button, true)
			_check(scene.get("_controller_hand_index") == right, "controller cycled left from the first to the last card")
	scene._flush_hand_hover_emphasis(scene.get("_board_hover_refresh_generation"))
	fan.apply_layout_immediately()
	frames.append(_centers(fan))
	var intrusion: float = _clearance_intrusion(fan)
	var emphasized: bool = fan.emphasized_index() == focus_index
	for frame: int in range(TRACE_FRAMES):
		await process_frame
		frames.append(_centers(fan))
		intrusion = maxf(intrusion, _clearance_intrusion(fan))
		emphasized = emphasized or fan.emphasized_index() == focus_index
	var peak: float = _focus_step_excess(frames)
	var proof: String = "CLEARANCE_PRIORITY" if clearance_priority else "FOCUS"
	print("FEL57 %s input=%s max_step_over_allowance_px=%.2f hud_clearance_intrusion_px=%.2f" % [proof, input, peak, intrusion])
	_check(emphasized and fan.emphasized_index() == focus_index, input + " emphasized the requested card")
	_check(intrusion <= MEASUREMENT_EPSILON, input + " focus stays inside HUD clearance")
	if not clearance_priority:
		_check(peak <= MEASUREMENT_EPSILON, input + " focus stays inside the cubic step budget")
	if input == "keyboard":
		scene._cancel_card_selection()
	root.get_node("InputRouter").set_forced_state_for_test("", "")
	scene.queue_free()
	await process_frame

func _focus_step_excess(frames: Array[Array]) -> float:
	var peak: float = 0.0
	var start: Array = frames.front()
	var end: Array = frames.back()
	for frame: int in range(1, frames.size()):
		for index: int in range(start.size()):
			var ticks: int = frame - 2
			var allowance: float = absf(end[index] - start[index]) * (_ease_left(ticks) - _ease_left(ticks + 1)) if ticks >= 0 else 0.0
			var step: float = absf(frames[frame][index] - frames[frame - 1][index])
			peak = maxf(peak, step - allowance)
	return peak

func _clearance_intrusion(fan: HandFanContainer) -> float:
	var active: int = fan.emphasized_index()
	if active < 0:
		return 0.0
	var limits: Vector2 = fan.get("_cleared_hud_columns")
	var span: Vector2 = fan._drawn_card_span(fan.get_child(active))
	return maxf(0.0, maxf(limits.x - span.x, span.y - limits.y))

func _centers(fan: HandFanContainer) -> Array[float]:
	var centers: Array[float]
	for slot: Control in fan.get_children():
		centers.append(_center(slot).x)
	return centers

func _furthest_step(before: Array[float], after: Array[float]) -> float:
	var maximum: float = 0.0
	for index: int in range(before.size()):
		maximum = maxf(maximum, absf(after[index] - before[index]))
	return maximum
