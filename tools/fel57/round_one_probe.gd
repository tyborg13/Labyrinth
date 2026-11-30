extends "res://tools/fel57/regression_probe.gd"

const PLAY_WAIT_FRAMES: int = 1800
const IDLE_FRAMES: int = 60
const DRAW_COUNTS := [1, 3]
const DRAW_CARDS := ["guarded_step", "waning_pulse", "defend"]
const STOP_EPSILON_PX: float = 0.005

func _run() -> void:
	_configure_window(DESKTOP)
	var group: String = _arg("--group")
	if group.is_empty() or group == "refit":
		await _refit_close(false, 6)
		await _refit_close(true, 1)
	if group.is_empty() or group == "discard":
		for count: int in ACTION_HANDS:
			await _cancel_discard(count)
		if not OS.get_cmdline_user_args().has("--baseline"):
			await _cancel_return()
	if group.is_empty() or group == "hover":
		await _hover_close()
	if group.is_empty() or group == "draw":
		for count: int in DRAW_COUNTS:
			await _staged_draw(count, false)
			await _staged_draw(count, true)
	if group.is_empty() or group == "idle":
		await _idle()
	quit(1 if _failed else 0)

func _refit_close(held: bool, tick: int) -> void:
	var scene: Node = await _drag(DRAG_CAPTURE_CARDS)
	var fan: HandFanContainer = scene.hand_box
	await process_frame
	scene._cancel_drag_play()
	fan.apply_layout_immediately()
	var close: Dictionary = scene._hand_close_slide_origins(scene.get("_combat_state")["deck"]["hand"], 0)
	_discard(scene, 0)
	scene._begin_hand_close_slide(close, held)
	await _wait_frames(tick)
	var origin: Dictionary = _live_centers(scene)
	var elapsed: float = fan.get("_slide_elapsed")
	# Viewport changes now snap. Keep the round-one continuity regression
	# on an in-play HUD refit, scoring against the target of that fit.
	_queue_refit(scene)
	await process_frame
	var first: Dictionary = _live_centers(scene)
	var target: Dictionary = {}
	for index: int in range(fan.get_child_count()):
		var card: CardWidget = scene._hand_card_control(index)
		target[card.hand_uid] = fan.resting_slot_rect(fan.get_child(index)).get_center()
	_check(not held or not fan.is_processing(), "refit kept the close held")
	if held:
		fan.resume_close_slide()
	await _wait_frames(TRACE_FRAMES)
	var fraction: float = 0.0 if held else 1.0 - _remaining(STEP_SECONDS, Fan.CLOSE_SLIDE_SECONDS - elapsed)
	var excess: float = _step_excess(origin, first, origin, target, fraction)
	_result("refit_held" if held else "refit_close", excess)
	await _free_scene(scene)

func _cancel_discard(count: int) -> void:
	var peak: float = 0.0
	for side: int in [0, count - 1]:
		var scene: Node = await _drag(count, side)
		await _wait_frames(10)
		scene._cancel_drag_play()
		await process_frame
		var origin: Dictionary = _live_centers(scene)
		_discard(scene, count / 2)
		var immediate: Dictionary = _live_centers(scene)
		await process_frame
		var first: Dictionary = _live_centers(scene)
		await _wait_frames(TRACE_FRAMES)
		var target: Dictionary = _live_centers(scene)
		peak = maxf(peak, _step_excess(origin, immediate, origin, target, 0.0))
		peak = maxf(peak, _step_excess(origin, first, origin, target, 1.0 - _ease_left(1)))
		await _free_scene(scene)
	_result("cancel_discard_%d" % count, peak)

func _cancel_return() -> void:
	var scene: Node = await _drag(DISCARD_CAPTURE_CARDS)
	await _wait_frames(DISCARD_CANCEL_TICK)
	scene._animate_drag_cancel_to_source()
	await process_frame
	var returning: Control = scene.get("_drag_card_proxy")
	var origin: Vector2 = _center(returning)
	_discard_captured_slot(scene, DISCARD_CAPTURE_CARDS / 2)
	var first: float = origin.distance_to(_center(scene._hand_card_control(0)))
	await _wait_frames(TRACE_FRAMES)
	print("FEL57 R1 CANCEL_RETURN handoff_px=%.2f" % first)
	_check(first <= STOP_EPSILON_PX, "discard close picks up the returning proxy pose")
	await _free_scene(scene)

func _hover_close() -> void:
	var count: int = DRAG_CAPTURE_CARDS
	var scene: Node = await DragFixture._live_instance(self, _check, "quick_stab", REVIEW_ENEMY, REVIEW_SEED)
	var hand: Array[String] = REVIEW_HAND.slice(0, count)
	hand[count - 1] = "quick_stab"
	hand[count / 2] = "quick_stab"
	_replace_hand(scene, hand)
	await _settle(scene)
	scene._set_hand_emphasized_index(count - 1, false)
	var fan: HandFanContainer = scene.hand_box
	fan.apply_layout_immediately()
	await _settle(scene)
	scene._on_card_drag_started(count - 1, _center(scene._hand_card_control(count - 1)))
	await process_frame
	var target: Vector2 = DragFixture._tile_global_position(scene, REVIEW_ENEMY)
	await scene._update_card_drag(target)
	scene._commit_drag_drop("play", target)
	var started: bool = false
	for frame: int in range(PLAY_WAIT_FRAMES):
		await process_frame
		if fan.get_child_count() == count - 1 and fan.is_sliding() and float(fan.get("_slide_elapsed")) > 0.0:
			started = true
			break
	_check(started, "Quick Stab reached the running close slide")
	if not started:
		await _free_scene(scene)
		return
	var origin: Dictionary = _live_centers(scene)
	_move_pointer(_center(scene._hand_card_control(0)))
	scene._flush_hand_hover_emphasis(scene.get("_board_hover_refresh_generation"))
	fan.apply_layout_immediately()
	var trace: Array[Dictionary]
	var corridors: Array[Dictionary]
	trace.append(_live_centers(scene))
	corridors.append(_focus_corridor(scene))
	var clearance: float = _clearance_intrusion(fan)
	for frame: int in range(TRACE_FRAMES):
		await process_frame
		trace.append(_live_centers(scene))
		corridors.append(_focus_corridor(scene))
		clearance = maxf(clearance, _clearance_intrusion(fan))
	_check(fan.emphasized_index() == 0, "pointer raised the left edge")
	var duration: float = maxf(Fan.EMPHASIS_TRANSITION_SECONDS, Fan.CLOSE_SLIDE_SECONDS - STEP_SECONDS)
	var raw_first: float = _step_excess(origin, trace[0], origin, trace.back(), 0.0)
	var peak: float = _step_excess(origin, trace[0], origin, trace.back(), 0.0, corridors[0])
	for frame: int in range(1, trace.size()):
		var fraction: float = _remaining((frame - 1) * STEP_SECONDS, duration) - _remaining(frame * STEP_SECONDS, duration)
		var excess: float = _step_excess(trace[frame - 1], trace[frame], trace.front(), trace.back(), fraction, corridors[frame])
		if OS.get_cmdline_user_args().has("--trace") and excess > MEASUREMENT_EPSILON:
			print("HOVER_TRACE frame=%d excess=%.3f previous=%s current=%s target=%s origin=%s" % [frame, excess, trace[frame - 1], trace[frame], trace.back(), origin])
		peak = maxf(peak, excess)
	print("FEL57 R1 HOVER_FIRST raw_px=%.2f clearance_priority_px=%.2f" % [raw_first, raw_first - _step_excess(origin, trace[0], origin, trace.back(), 0.0, corridors[0])])
	_result("hover_close", peak, clearance)
	await _free_scene(scene)

func _staged_draw(count: int, reduced: bool) -> void:
	var scene: Node = await _drag(DRAG_CAPTURE_CARDS - 1)
	var fan: HandFanContainer = scene.hand_box
	await process_frame
	scene._cancel_drag_play()
	fan.apply_layout_immediately()
	var combat: Dictionary = scene.get("_combat_state")
	var old: Dictionary = combat.duplicate(true)
	for index: int in range(count):
		HandInstances.append(combat["deck"], DRAW_CARDS[index])
	var transition: Dictionary = scene._draw_hand_transition_between_states(old, combat)
	var old_centers: Array[Vector2]
	for index: int in range(fan.get_child_count()):
		old_centers.append(_center(scene._hand_card_control(index)))
	scene.set("_animation_lock", true)
	var total: int = combat["deck"]["hand"].size()
	var target: Vector2 = scene._hand_receive_rect(total - 1, total, scene._hand_card_size(total, false)).get_center()
	scene._animate_staged_draw_hand_fx(transition["draw_entries"], scene._pile_global_rect("draw"), transition)
	var proxies: Array[Control] = (scene.get("_draw_hand_transition_proxies") as Array[Control]).duplicate()
	var tweens: Array[Tween]
	var handoff_steps: Array[float]
	for index: int in range(proxies.size()):
		var proxy: Control = proxies[index]
		tweens.append(proxy.get_meta("active_card_proxy_tween") as Tween)
		proxy.visibility_changed.connect(_sample_draw_handoff.bind(scene, proxy, index, handoff_steps))
	await process_frame
	var first: float = 0.0
	for index: int in range(old_centers.size()):
		first = maxf(first, _center(proxies[index]).distance_to(old_centers[index]))
	await process_frame
	var button: Button = scene.get("_settings_panel").get("_controls")["reduced_motion"]
	if reduced:
		scene._open_menu_overlay()
		scene._open_settings_overlay()
		_check(button.is_visible_in_tree(), "Settings exposes its real Reduced Motion toggle")
		button.button_pressed = true
	await process_frame
	if reduced:
		var running: bool = tweens.any(func(tween: Tween) -> bool: return tween != null and tween.is_running())
		var live: bool = fan.is_visible_in_tree() and fan.modulate.a == 1.0 and fan.get_child_count() == proxies.size()
		var handoff: float = handoff_steps.max() if live and not handoff_steps.is_empty() else absf(_center(proxies.back()).x - target.x)
		print("FEL57 R1 DRAW_STATE count=%d running=%s live=%s handoff_px=%.2f" % [count, running, live, handoff])
		_result("reduced_draw_%d" % count, handoff, 0.0, not running and live and handoff_steps.size() == total, STOP_EPSILON_PX)
		button.button_pressed = false
	else:
		_result("draw_centre_%d" % count, first)
	scene.set("_animation_lock", false)
	scene._close_menu_overlay()
	await _wait_frames(TRACE_FRAMES * 2)
	await _free_scene(scene)

func _sample_draw_handoff(scene: Node, proxy: Control, index: int, handoff_steps: Array[float]) -> void:
	if proxy.visible or not scene.hand_box.is_visible_in_tree():
		return
	var card: Control = scene._hand_card_control(index)
	if card != null:
		handoff_steps.append(_center(proxy).distance_to(_center(card)))

func _idle() -> void:
	var scene: Node = await _drag(DRAG_CAPTURE_CARDS)
	var fan: HandFanContainer = scene.hand_box
	await process_frame
	scene._cancel_drag_play()
	var empty: Array[String]
	_replace_hand(scene, empty)
	await process_frame
	_replace_hand(scene, REVIEW_HAND.slice(0, DRAG_CAPTURE_CARDS))
	await _settle(scene)
	var layouts: Array[int]
	layouts.append(0)
	fan.layout_applied.connect(func() -> void: layouts[0] += 1)
	await _wait_frames(IDLE_FRAMES)
	print("FEL57 R1 IDLE frames=%d layouts=%d" % [IDLE_FRAMES, layouts[0]])
	_check(layouts[0] == 0 and not fan.is_processing(), "settled fan stays idle")
	await _free_scene(scene)

func _discard(scene: Node, index: int) -> void:
	var deck: Dictionary = scene.get("_combat_state")["deck"]
	(deck["discard"] as Array).append(deck["hand"][index])
	HandInstances.remove_at(deck, index)
	scene._mark_combat_preview_state_changed()
	scene._refresh_ui()

func _live_centers(scene: Node) -> Dictionary:
	var centers: Dictionary = {}
	for index: int in range(scene.hand_box.get_child_count()):
		var slot: Control = scene.hand_box.get_child(index)
		if slot.is_visible_in_tree():
			var card: CardWidget = scene._hand_card_control(index)
			centers[card.hand_uid] = _center(slot)
	return centers

func _focus_corridor(scene: Node) -> Dictionary:
	var fan: HandFanContainer = scene.hand_box
	var active: int = fan.emphasized_index()
	if active < 0:
		return {}
	var slot: Control = fan.get_child(active)
	var card: CardWidget = scene._hand_card_control(active)
	var span: Vector2 = fan._drawn_card_span(slot)
	var limits: Vector2 = fan.get("_cleared_hud_columns")
	return {card.hand_uid: limits - span + Vector2.ONE * _center(slot).x}

func _step_excess(before: Dictionary, after: Dictionary, origin: Dictionary, target: Dictionary, fraction: float, corridors: Dictionary = {}) -> float:
	var peak: float = 0.0
	for uid: int in after:
		if before.has(uid) and origin.has(uid) and target.has(uid):
			var step: Vector2 = (after[uid] as Vector2) - (before[uid] as Vector2)
			var budget: Vector2 = ((target[uid] as Vector2) - (origin[uid] as Vector2)).abs() * fraction
			if corridors.has(uid):
				var range_x: Vector2 = corridors[uid]
				var previous_x: float = (before[uid] as Vector2).x
				var correction: float = clampf(previous_x, range_x.x, range_x.y) - previous_x
				if step.x * correction > 0.0:
					budget.x = maxf(budget.x, absf(correction))
			peak = maxf(peak, maxf(absf(step.x) - budget.x, absf(step.y) - budget.y))
	return peak

func _remaining(elapsed: float, duration: float) -> float:
	return pow(1.0 - clampf(elapsed / duration, 0.0, 1.0), 3.0)

func _result(label: String, motion: float, clearance: float = 0.0, state_ok: bool = true, limit: float = PIXEL_LIMIT) -> void:
	var passed: bool = state_ok and motion <= limit and clearance <= STOP_EPSILON_PX
	print("FEL57 R1 case=%s max_excess_px=%.2f clearance_excess_px=%.2f %s=%s" % [
		label, motion, clearance, "base" if OS.get_cmdline_user_args().has("--baseline") else "branch", "PASS" if passed else "FAIL",
	])
	_check(passed, label)

func _wait_frames(count: int) -> void:
	for frame: int in range(count):
		await process_frame

func _free_scene(scene: Node) -> void:
	scene.queue_free()
	await process_frame
