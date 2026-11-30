extends "res://tools/fel57/round_one_probe.gd"

const REVIEW_SCALE: float = 1.25
const DRAW_INTERRUPT_TICK: int = 6
const DAYBREAK_WAIT_FRAMES: int = 1800
const TRANSFORM_EPSILON: float = 0.00001

func _run() -> void:
	_configure_window(DESKTOP)
	var group: String = _arg("--group")
	if group in ["", "close"]:
		await _held_close_resize()
		await _scale_close(true)
		await _scale_close(false)
	if group in ["", "draw"]:
		var headless_draw: Callable = func() -> void: RenderingServer.frame_post_draw.emit()
		process_frame.connect(headless_draw)
		await _daybreak(true)
		await _daybreak(false)
		process_frame.disconnect(headless_draw)
	if group in ["", "hover"]:
		await _hover_loss()
	quit(1 if _failed else 0)

func _fresh(count: int) -> Node:
	root.size = DESKTOP
	root.content_scale_factor = 1.0
	var scene: Node = await DragFixture._live_instance(self, _check, "quick_stab", REVIEW_ENEMY, REVIEW_SEED)
	var hand: Array[String] = REVIEW_HAND.slice(0, count)
	while hand.size() < count:
		hand.append("quick_stab")
	_replace_hand(scene, hand)
	await _settle(scene)
	return scene

func _close_right(scene: Node, held: bool) -> void:
	var hand: Array = scene.get("_combat_state")["deck"]["hand"]
	var index: int = hand.size() - 1
	var close: Dictionary = scene._hand_close_slide_origins(hand, index)
	_discard(scene, index)
	scene._begin_hand_close_slide(close, held)

func _held_close_resize() -> void:
	var scene: Node = await _fresh(7)
	var fan: HandFanContainer = scene.hand_box
	_close_right(scene, true)
	var combat: Dictionary = scene.get("_combat_state")
	var before: Dictionary = combat.duplicate(true)
	HandInstances.append(combat["deck"], "waning_pulse")
	HandInstances.append(combat["deck"], "defend")
	var transition: Dictionary = scene._draw_hand_transition_between_states(before, combat)
	scene.set("_animation_lock", true)
	scene._animate_draw_cards_fx(transition["draw_entries"], Rect2(), 0, transition)
	var handoff: Array[float]
	_watch_handoff(scene, handoff)
	await _wait_frames(DRAW_INTERRUPT_TICK)
	root.size = WIDER_VIEWPORT
	await process_frame
	var first: Array[Transform2D] = _shown_poses(scene)
	var first_idle: bool = _motion_ended(scene)
	var offscreen: int = int(_offscreen(first))
	root.size = SECOND_DRAW_RESIZE
	await process_frame
	var second: Array[Transform2D] = _shown_poses(scene)
	var second_idle: bool = _motion_ended(scene)
	offscreen += int(_offscreen(second))
	for frame: int in range(TRACE_FRAMES * 2):
		await process_frame
		offscreen += int(_offscreen(_shown_poses(scene)))
	scene.set("_animation_lock", false)
	scene._refresh_hand_panel()
	scene._sort_targeting_hand_containers()
	var revealed: Array[Transform2D] = _shown_poses(scene)
	offscreen += int(_offscreen(revealed))
	if fan.is_sliding() and not fan.is_processing():
		fan.resume_close_slide()
	await _settle(scene)
	var target: Array[Transform2D] = _shown_poses(scene)
	var drift: float = _viewport_drift(first, second, target)
	var handoff_px: float = _handoff_max(handoff)
	_r2("held_close_resize", drift, offscreen, handoff_px, first_idle and second_idle and handoff.size() == 8)
	await _free_scene(scene)

func _scale_close(held: bool) -> void:
	var scene: Node = await _fresh(7)
	_move_pointer(Vector2(960, 400))
	var fan: HandFanContainer = scene.hand_box
	_close_right(scene, held)
	await _wait_frames(3)
	root.content_scale_factor = REVIEW_SCALE
	await process_frame
	var first: Array[Transform2D] = _shown_poses(scene)
	if OS.get_cmdline_user_args().has("--trace"):
		print("SCALE TRACE first=", first, " viewport=", root.get_visible_rect(), " ui=", scene.ui_root.size, " scroll=", scene.hand_scroll.get_global_rect(), " pending=", scene.get("_hand_viewport_snap_pending"))
	var ended: bool = _motion_ended(scene)
	var offscreen: int = int(_offscreen(first))
	if held and fan.is_sliding():
		fan.resume_close_slide()
	await _settle(scene)
	if OS.get_cmdline_user_args().has("--trace"):
		print("SCALE TRACE final=", _shown_poses(scene), " viewport=", root.get_visible_rect(), " ui=", scene.ui_root.size, " scroll=", scene.hand_scroll.get_global_rect())
	var drift: float = _pose_drift(first, _shown_poses(scene))
	_r2("ui_scale_held" if held else "ui_scale_running", drift, offscreen, 0.0, ended)
	await _free_scene(scene)

func _daybreak(resize: bool) -> void:
	var scene: Node = await _fresh(5)
	var hand: Array[String]
	hand.assign(["daybreak", "bone_dart", "patch_up", "sidestep_slash", "guarded_step"])
	_replace_hand(scene, hand)
	var draw: Array[String]
	draw.assign(["waning_pulse", "defend"])
	scene.get("_combat_state")["deck"]["draw"] = draw
	scene._mark_combat_preview_state_changed()
	await _settle(scene)
	_play_daybreak(scene)
	for frame: int in range(DAYBREAK_WAIT_FRAMES):
		if not (scene.get("_draw_hand_transition_proxies") as Array).is_empty():
			break
		await process_frame
	var handoff: Array[float]
	_watch_handoff(scene, handoff)
	if OS.get_cmdline_user_args().has("--trace"):
		print("DAYBREAK TRACE start ", scene.get("_draw_hand_transition_proxies").size(), " staged=", scene.get("_draw_hand_transition_cards"), " live=", scene._combat_hand_cards(scene.get("_combat_state")), " selected=", scene.get("_selected_card_index"), " locked=", scene.get("_animation_lock"))
	_check(_shown_poses(scene).size() == 6, "Daybreak staged six cards")
	await _wait_frames(DRAW_INTERRUPT_TICK - int(resize))
	var button: Button = scene.get("_settings_panel").get("_controls")["reduced_motion"]
	if resize:
		root.size = WIDER_VIEWPORT
	else:
		scene._open_menu_overlay()
		scene._open_settings_overlay()
		_check(button.is_visible_in_tree(), "the real Settings button is visible")
		button.button_pressed = true
	await process_frame
	var first: Array[Transform2D] = _shown_poses(scene)
	var ended: bool = _motion_ended(scene)
	var offscreen: int = int(_offscreen(first))
	var second: Array[Transform2D]
	if resize:
		root.size = SECOND_DRAW_RESIZE
		await process_frame
		second = _shown_poses(scene)
		ended = ended and _motion_ended(scene)
		offscreen += int(_offscreen(second))
	var last_proxy: Array[Transform2D] = _shown_poses(scene)
	var first_live: Array[Transform2D]
	for frame: int in range(DAYBREAK_WAIT_FRAMES):
		await process_frame
		var shown: Array[Transform2D] = _shown_poses(scene)
		offscreen += int(_offscreen(shown))
		if not (scene.get("_draw_hand_transition_proxies") as Array).is_empty():
			last_proxy = shown
		elif shown.size() == 6:
			if first_live.is_empty():
				first_live = shown
			if not scene.get("_animation_lock"):
				break
	await _settle(scene)
	var target: Array[Transform2D] = _shown_poses(scene)
	var drift: float = _viewport_drift(first, second, target) if resize else _pose_drift(first, target)
	var live_handoff: float = _pose_drift(last_proxy, first_live)
	_r2("draw_resize" if resize else "reduced_draw_6f", drift, offscreen, live_handoff,
		ended and not handoff.is_empty() and (scene.get("_draw_hand_transition_proxies") as Array).is_empty())
	if not resize:
		button.button_pressed = false
		scene._close_menu_overlay()
	await _free_scene(scene)

func _play_daybreak(scene: Node) -> void:
	await scene._on_card_pressed(0)
	var targets: Array = scene.get("_pending_target_tiles")
	if not scene._pending_card_requires_confirmation() and not targets.is_empty():
		await scene._on_board_tile_clicked(targets[0])
	await scene._on_confirm_card_play_pressed()

func _hover_loss() -> void:
	var scene: Node = await _fresh(10)
	var fan: HandFanContainer = scene.hand_box
	scene._on_card_drag_started(0, _center(scene._hand_card_control(0)))
	await _wait_frames(3)
	await scene._update_card_drag(Vector2(700, 850))
	scene._animate_drag_cancel_to_source()
	await _wait_frames(4)
	var proxy: Control = scene.get("_drag_card_proxy")
	_move_pointer(_center(proxy))
	_discard(scene, 9)
	var card: Control = scene._hand_card_control(0)
	_move_pointer(_center(card) + Vector2(-20, -40))
	if scene.get("_hovered_card_index") != 0:
		scene._on_card_hover_started(0, true, false)
	scene._flush_hand_hover_emphasis(scene.get("_board_hover_refresh_generation"))
	fan.apply_layout_immediately()
	if OS.get_cmdline_user_args().has("--trace"):
		print("HOVER TRACE raised=", fan.emphasized_index(), " hovered=", scene.get("_hovered_card_index"), " pointer_queued=", scene.get("_hand_pointer_resolve_queued"), " pointer=", scene.get("_hand_pointer_position"), " rect=", scene._hand_card_global_rect(0))
	_check(fan.emphasized_index() == 0, "returning card gained hover")
	var previous: Vector2 = _center(card)
	var origin: Vector2
	var trace: Array[Vector2]
	for frame: int in range(TRACE_FRAMES * 2):
		await process_frame
		var current: Vector2 = _center(card)
		if fan.emphasized_index() < 0:
			# Depending on signal order, the pointer recheck can retarget
			# after the motion tick. A frame still at the origin takes no step.
			if trace.is_empty() and absf(current.y - previous.y) <= STOP_EPSILON_PX:
				previous = current
				continue
			if trace.is_empty():
				origin = previous
			trace.append(current)
		previous = current
	var step: float = INF
	var excess: float = INF
	if not trace.is_empty():
		var final: Vector2 = trace.back()
		var prior: Vector2 = origin
		step = 0.0
		excess = 0.0
		for index: int in range(trace.size()):
			var moved: Vector2 = (trace[index] - prior).abs()
			var fraction: float = _remaining(index * STEP_SECONDS, Fan.EMPHASIS_TRANSITION_SECONDS) \
				- _remaining((index + 1) * STEP_SECONDS, Fan.EMPHASIS_TRANSITION_SECONDS)
			var allowance: Vector2 = (final - origin).abs() * fraction
			if OS.get_cmdline_user_args().has("--trace") and (moved.x > STOP_EPSILON_PX or moved.y > STOP_EPSILON_PX):
				print("LOSS TRACE index=", index, " moved=", moved, " allowance=", allowance, " prior=", prior, " current=", trace[index], " origin=", origin, " final=", final)
			step = maxf(step, maxf(moved.x, moved.y))
			excess = maxf(excess, maxf(moved.x - allowance.x, moved.y - allowance.y))
			prior = trace[index]
	_r2("hover_loss_close", step, 0, 0.0, excess <= PIXEL_LIMIT and not fan.is_processing(), INF)
	print("FEL57 R2 HOVER_LOSS max_excess_px=%.2f" % excess)
	await _free_scene(scene)

func _watch_handoff(scene: Node, steps: Array[float]) -> void:
	var proxies: Array[Control] = scene.get("_draw_hand_transition_proxies")
	for index: int in range(proxies.size()):
		var proxy: Control = proxies[index]
		proxy.visibility_changed.connect(_sample_draw_handoff.bind(scene, proxy, index, steps))

func _handoff_max(steps: Array[float]) -> float:
	return 0.0 if steps.is_empty() else steps.max()

func _shown_poses(scene: Node) -> Array[Transform2D]:
	var poses: Array[Transform2D]
	for proxy: Control in scene.get("_draw_hand_transition_proxies"):
		if is_instance_valid(proxy) and proxy.is_visible_in_tree():
			poses.append(_screen_pose(proxy))
	if poses.is_empty() and scene.hand_box.is_visible_in_tree() and scene.hand_box.modulate.a == 1.0:
		for index: int in range(scene.hand_box.get_child_count()):
			poses.append(_screen_pose(scene._hand_card_control(index)))
	return poses

func _screen_pose(card: Control) -> Transform2D:
	var transform: Transform2D = root.get_final_transform() * card.get_global_transform()
	transform.origin = transform * (card.size * 0.5)
	return transform

func _motion_ended(scene: Node) -> bool:
	if scene.hand_box.is_sliding() or scene.hand_box.is_processing():
		return false
	for proxy: Control in scene.get("_draw_hand_transition_proxies"):
		if proxy.has_meta("active_card_proxy_tween") and (proxy.get_meta("active_card_proxy_tween") as Tween).is_running():
			return false
	return true

func _offscreen(poses: Array[Transform2D]) -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(root.size))
	return poses.any(func(pose: Transform2D) -> bool: return not bounds.has_point(pose.origin))

func _viewport_drift(first: Array[Transform2D], second: Array[Transform2D], target: Array[Transform2D]) -> float:
	# Both width changes keep the same height and UI scale. The normal-fixture
	# fan translates by half the difference between these two viewport widths.
	var first_target: Array[Transform2D] = target.duplicate()
	var translation := Vector2((SECOND_DRAW_RESIZE.x - FIRST_DRAW_RESIZE.x) / 2.0, 0.0)
	for index: int in range(first_target.size()):
		first_target[index].origin -= translation
	return maxf(_pose_drift(first, first_target), _pose_drift(second, target))

func _pose_drift(actual: Array[Transform2D], target: Array[Transform2D]) -> float:
	if actual.is_empty() or actual.size() != target.size():
		return INF
	var peak: float = 0.0
	for index: int in range(target.size()):
		peak = maxf(peak, actual[index].origin.distance_to(target[index].origin))
		if actual[index].x.distance_to(target[index].x) > TRANSFORM_EPSILON or actual[index].y.distance_to(target[index].y) > TRANSFORM_EPSILON:
			peak = maxf(peak, Fan.CONTAINER_SNAP_ALLOWANCE)
	return peak

func _r2(label: String, step: float, offscreen: int, handoff: float, state_ok: bool, budget: float = STOP_EPSILON_PX) -> void:
	var passed: bool = state_ok and step <= budget and offscreen == 0 and handoff <= STOP_EPSILON_PX
	print("FEL57 R2 case=%s max_step_px=%.2f offscreen_frames=%d handoff_px=%.2f %s=%s" % [
		label, step, offscreen, handoff, "base" if OS.get_cmdline_user_args().has("--baseline") else "branch", "PASS" if passed else "FAIL",
	])
	_check(passed, label)
