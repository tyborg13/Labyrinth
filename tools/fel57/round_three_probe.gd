extends "res://tools/fel57/round_two_probe.gd"

const DrawOutcome = preload("res://tools/fel57/draw_outcome_fixture.gd")
const NARROW_VIEWPORT := Vector2i(1600, 900)
const FOLLOWUP_FRAMES: int = 90
const LIFE_CASES := ["draw_victory", "draw_defeat", "draw_room_load", "draw_adopt", "draw_second"]
const FOCUS_CASES := ["resize_then_hover", "direct_handoff", "controller_clear", "controller_cycle"]

func _run() -> void:
	_configure_window(DESKTOP)
	var replay: Callable = func() -> void: RenderingServer.frame_post_draw.emit()
	process_frame.connect(replay)
	var group: String = _arg("--group")
	var selected: String = _arg("--case")
	if group in ["", "life"]:
		for label: String in LIFE_CASES:
			if selected.is_empty() or selected == label:
				await _life(label)
	if group in ["", "focus"]:
		for label: String in FOCUS_CASES:
			if selected.is_empty() or selected == label:
				if label == "direct_handoff":
					var queued: Dictionary = await _focus_motion(label, true)
					var unqueued: Dictionary = await _focus_motion(label)
					_row(label, queued["passed"] and unqueued["passed"],
						"queued={%s} unqueued={%s}" % [queued["details"], unqueued["details"]])
				else:
					var motion: Dictionary = await _focus_motion(label)
					_row(label, motion["passed"], motion["details"])
	if group in ["", "drag"]:
		await _cancel_resize(0.9)
		await _cancel_resize(REVIEW_SCALE)
		await _held_resize()
	process_frame.disconnect(replay)
	quit(1 if _failed else 0)

func _life(label: String) -> void:
	var control: Dictionary = await _life_trial(label, false)
	var actual: Dictionary = await _life_trial(label, true)
	var clean: bool = not actual["shadow"] and actual["old_alive"] == 0 and actual["proxies"] == 0
	var same_view: bool = actual["view"] == control["view"]
	var passed: bool = control["ok"] and actual["ok"] and clean and same_view and actual["second_released"]
	_row(label, passed, "branch_values=%s control_values=%s" % [JSON.stringify(actual), JSON.stringify(control)])

func _life_trial(label: String, resize: bool) -> Dictionary:
	var ending_combat: bool = label in ["draw_victory", "draw_defeat"]
	var scene: Node = await _fresh(5 if ending_combat else 2)
	var before: Dictionary = scene.get("_combat_state")
	var run: Dictionary = scene.get("_run_state")
	var original: Array[Control]
	var observed: bool = false
	var second_released: bool = true
	if ending_combat:
		var victory: bool = label == "draw_victory"
		DrawOutcome.prepare(scene, victory, REVIEW_HAND.slice(0, 5))
		await _settle(scene)
		DrawOutcome.play(scene)
		for frame: int in range(DrawOutcome.WAIT_FRAMES):
			await process_frame
			var staged: Array[Control] = scene.get("_draw_hand_transition_proxies")
			if not observed and not staged.is_empty():
				observed = true
				original.append_array(staged)
				if resize:
					root.size = WIDER_VIEWPORT
			if observed and run.get("mode") != "combat":
				break
			run = scene.get("_run_state")
		observed = observed and scene.get("_run_state").get("mode") == ("reward" if victory else "defeat")
	else:
		var loaded: Dictionary = run.duplicate(true)
		loaded["combat_state"] = before.duplicate(true)
		var after: Dictionary = before.duplicate(true)
		for id: String in ["waning_pulse", "defend", "guarded_step"]:
			HandInstances.append(after["deck"], id)
		_stage_draw(scene, before, after)
		original.append_array(scene.get("_draw_hand_transition_proxies"))
		observed = original.size() == 5
		await _wait_frames(5)
		if resize:
			root.size = WIDER_VIEWPORT
			await process_frame
		else:
			await _wait_frames(TRACE_FRAMES * 3)
		match label:
			"draw_room_load":
				scene._load_run_state(loaded)
			"draw_adopt":
				var different: Dictionary = before.duplicate(true)
				HandInstances.append(different["deck"], "patch_up")
				run["combat_state"] = different
				scene._sync_combat_state_from_run()
				scene.set("_animation_lock", false)
				scene._refresh_hand_panel()
			"draw_second":
				var next: Dictionary = after.duplicate(true)
				HandInstances.append(next["deck"], "patch_up")
				_stage_draw(scene, after, next)
				await process_frame
				# The second animation has its own visible cards. The snapped
				# draw's original proxies and envelope have ended.
				second_released = not resize or (_alive_count(original) == 0 and scene.get("_staged_draw_fan") == null)
				await _wait_frames(TRACE_FRAMES * 2)
				run["combat_state"] = next
				scene._sync_combat_state_from_run()
				scene.set("_animation_lock", false)
				scene._refresh_hand_panel()
	await process_frame
	var first: Dictionary = _life_state(scene, original)
	await _wait_frames(FOLLOWUP_FRAMES)
	var later: Dictionary = _life_state(scene, original)
	later["ok"] = observed and first["view"] == later["view"] and first["proxies"] == later["proxies"] \
		and first["shadow"] == later["shadow"] and (not resize or first["old_alive"] == later["old_alive"])
	later["second_released"] = second_released
	await _free_scene(scene)
	return later

func _stage_draw(scene: Node, before: Dictionary, after: Dictionary) -> void:
	var transition: Dictionary = scene._draw_hand_transition_between_states(before, after)
	scene.set("_animation_lock", true)
	scene._animate_draw_cards_fx(transition["draw_entries"], Rect2(), 0, transition)

func _any_visible(proxies: Array[Control]) -> bool:
	for proxy: Variant in proxies:
		if is_instance_valid(proxy) and proxy.is_visible_in_tree():
			return true
	return false

func _alive_count(proxies: Array[Control]) -> int:
	var alive: int = 0
	for proxy: Variant in proxies:
		if is_instance_valid(proxy):
			alive += 1
	return alive

func _life_state(scene: Node, original: Array[Control]) -> Dictionary:
	var ids: Array[String]
	for index: int in range(scene.hand_box.get_child_count()):
		var card: CardWidget = scene._hand_card_control(index)
		ids.append(card.card_id)
	return {"shadow": scene.get("_staged_draw_fan") != null or scene.hand_tuck_margin.get_child_count() != 1,
		"proxies": scene.get("_draw_hand_transition_proxies").size(), "old_visible": _any_visible(original), "old_alive": _alive_count(original),
		"view": {"mode": scene.get("_run_state").get("mode"), "live": scene.hand_box.is_visible_in_tree(),
			"cards": ids, "minimum": str(scene.hand_tuck_margin.get_combined_minimum_size())}}

func _focus_motion(label: String, queued_recheck: bool = false) -> Dictionary:
	var scene: Node = await _fresh(10)
	var fan: HandFanContainer = scene.hand_box
	var router: Node = root.get_node("InputRouter")
	if label.begins_with("controller"):
		router.set_forced_state_for_test("controller", "")
		scene._refresh_controller_interface()
		scene.set("_controller_region", "hand")
		scene._controller_set_hand_focused(true)
		scene._controller_set_hand_index(0)
	elif label == "direct_handoff":
		# On the ten-card fan the second card owns this overlapping point.
		_move_pointer(_center(scene._hand_card_control(0)))
	await _settle(scene)
	var old_owner: int = fan.emphasized_index()
	if label == "resize_then_hover" or label == "controller_clear":
		_close_right(scene, false)
	if label == "resize_then_hover":
		await _wait_frames(3)
		root.size = WIDER_VIEWPORT
		await process_frame
	var origins: Array[Dictionary]
	var new_index: int = fan.get_child_count() - 1
	if label == "controller_clear":
		new_index = -1
		fan.slide_finished.connect(func() -> void:
			origins.append(_live_centers(scene))
			scene._controller_clear_hand_hover(), CONNECT_ONE_SHOT)
		for tick: int in range(TRACE_FRAMES):
			if not origins.is_empty():
				break
			await process_frame
	else:
		origins.append(_live_centers(scene))
		if label == "controller_cycle":
			var button := InputEventJoypadButton.new()
			button.button_index = JOY_BUTTON_LEFT_SHOULDER
			button.pressed = true
			root.push_input(button, true)
		else:
			if queued_recheck:
				scene._queue_hand_pointer_resolve(true)
			_move_pointer(_center(scene._hand_card_control(new_index)))
	var trace: Array[Dictionary]
	var corridors: Array[Dictionary]
	var no_empty: bool = true
	var first_owner: int = -1
	for tick: int in range(TRACE_FRAMES):
		await process_frame
		if tick == 0:
			first_owner = fan.emphasized_index()
		no_empty = no_empty and (label != "direct_handoff" or fan.emphasized_index() >= 0)
		trace.append(_live_centers(scene))
		corridors.append(_focus_corridor(scene))
	var origin: Dictionary = origins[0] if not origins.is_empty() else {}
	var previous: Dictionary = origin
	var peak_excess: float = 0.0
	var steps := Vector2.ZERO
	for index: int in range(trace.size()):
		var fraction: float = _remaining(index * STEP_SECONDS, Fan.EMPHASIS_TRANSITION_SECONDS) \
			- _remaining((index + 1) * STEP_SECONDS, Fan.EMPHASIS_TRANSITION_SECONDS)
		var excess: float = _step_excess(previous, trace[index], origin, trace.back(), fraction, corridors[index])
		if OS.get_cmdline_user_args().has("--trace"):
			print("FEL57 R3 TRACE %s tick=%d excess=%.3f poses=%s" % [label, index, excess, trace[index]])
		peak_excess = maxf(peak_excess, excess)
		for uid: int in trace[index]:
			if previous.has(uid):
				var delta: Vector2 = ((trace[index][uid] as Vector2) - (previous[uid] as Vector2)).abs()
				steps = Vector2(maxf(steps.x, delta.x), maxf(steps.y, delta.y))
		previous = trace[index]
	var passed: bool = not origin.is_empty() and fan.emphasized_index() == new_index and no_empty and peak_excess <= PIXEL_LIMIT
	passed = passed and (label != "direct_handoff" or (old_owner == 1 and first_owner == new_index))
	router.set_forced_state_for_test("", "")
	await _free_scene(scene)
	return {"passed": passed, "details": "max_x_px=%.2f max_y_px=%.2f excess_px=%.2f no_empty=%s old_owner=%d first_owner=%d" %
		[steps.x, steps.y, peak_excess, no_empty, old_owner, first_owner]}

func _cancel_resize(factor: float) -> void:
	var scene: Node = await _fresh(2)
	root.content_scale_factor = factor
	await _settle(scene)
	var source: Control = scene._hand_card_control(0)
	scene._on_card_drag_started(0, _center(source))
	await scene._update_card_drag(Vector2(650, 820))
	await _wait_frames(4)
	scene._animate_drag_cancel_to_source()
	await _wait_frames(3)
	var proxy: Control = scene.get("_drag_card_proxy")
	var landing: Array[Vector2]
	proxy.visibility_changed.connect(func() -> void:
		if not proxy.is_visible_in_tree():
			landing.append(_screen_pose(proxy).origin))
	root.size = WIDER_VIEWPORT
	await process_frame
	var first: Vector2 = landing[0] if not landing.is_empty() else _screen_pose(proxy).origin
	var released: bool = scene.get("_drag_card_proxy") == null
	await _settle(scene)
	var error: float = first.distance_to(_screen_pose(source).origin)
	_row("cancel_resize_90" if factor < 1.0 else "cancel_resize_125", released and error <= STOP_EPSILON_PX,
		"next_frame_error_px=%.3f return_ended=%s" % [error, released])
	await _free_scene(scene)

func _held_resize() -> void:
	var scene: Node = await _fresh(2)
	var source: Control = scene._hand_card_control(0)
	scene._on_card_drag_started(0, _center(source))
	var screen_pointer := Vector2(680, 845)
	await scene._update_card_drag(root.get_final_transform().affine_inverse() * screen_pointer)
	await _wait_frames(2)
	root.size = NARROW_VIEWPORT
	await process_frame
	var proxy: Control = scene.get("_drag_card_proxy")
	var grab: Vector2 = scene.get("_drag_card_grab_ratio")
	var local: Vector2 = root.get_final_transform().affine_inverse() * screen_pointer
	var actual: Vector2 = root.get_final_transform() * (proxy.get_global_transform() * (proxy.size * grab))
	var shift: float = screen_pointer.distance_to(actual)
	var zone_ok: bool = scene.get("_drag_hover_zone") == scene._drag_zone_at(local)
	_row("held_resize", shift <= 1.0 and zone_ok, "grab_error_px=%.2f drop_targets_current=%s" % [shift, zone_ok])
	scene._cancel_drag_play()
	await _free_scene(scene)

func _row(label: String, passed: bool, details: String) -> void:
	print("FEL57 R3 case=%s %s %s=%s" % [label, details,
		"base" if OS.get_cmdline_user_args().has("--baseline") else "branch", "PASS" if passed else "FAIL"])
	_check(passed, label)
