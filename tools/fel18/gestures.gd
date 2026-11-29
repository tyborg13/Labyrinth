extends RefCounted
## Input driver. All events enter the production SubViewport.

const Plan = preload("res://tools/fel18/plan.gd")
const Observe = preload("res://tools/fel18/observe.gd")
const Keys = preload("res://scripts/key_bindings.gd")
const CombatEngine = preload("res://scripts/combat_engine.gd")
const REPLAY_PLAY_TAIL_FRAMES := 480
const MOVIE_PASS_FRAMES := 72
const MOVIE_MIDDLE_DWELL_FRAMES := 24
const MOVIE_DRAG_SIDE_STEP := Vector2(32.0, 0.0)
const SWEEP_SPEEDS := [600, 2000]
const SWEEP_OFFSETS := [0.0, -40.0]
const SWEEP_MARGIN := 20.0
const AIM_FRAMES := 30
const HOVER_DWELL := 12
const TRAIL_FRAMES := 48
const ACTION_LIMIT := 3600
const DRAG_THRESHOLD_WITNESS := 18.0
const DRAG_PATH_STEPS := 12
const DPAD_INITIAL := 24 # 400 ms at 60 Hz, matching the production stick-repeat cadence.
const DPAD_INTERVAL := 7  # Rounded 120 ms.
const DPAD_HOLD_WITNESS := DPAD_INITIAL + 3 * DPAD_INTERVAL
const DPAD_REPEAT_EVENTS := 5

var session: SceneTree


func _init(driver: SceneTree) -> void:
	session = driver


func perform(interaction: String) -> void:
	match interaction:
		"movie":
			await _movie()
		"sweep":
			await _sweep()
		"select-aim":
			if await session.begin("targeted"): await _select_aim()
		"drag":
			for mode: String in ["play", "hand-release", "right-click", "escape"]:
				if not await session.begin(mode): return
				await _drag(mode)
		"untargeted":
			for kind: String in ["self", "area"]:
				if not await session.begin(kind): return
				await _untargeted(kind)
		"turn-edges":
			if not await session.begin("pass"): return
			await _pass()
			if not await session.begin("discard-then-pass"): return
			if await _untargeted("self"):
				await _pass()
		"controller":
			if await session.begin("steam-deck"): await _controller()


func _movie() -> void:
	if not await session.begin("movie"): return
	var hand: Control = session._scene.get("hand_box")
	var centers: Array[Vector2]
	for slot: Control in hand.get_children():
		centers.append(hand.resting_slot_rect(slot).get_center())
	var center: Vector2 = centers[centers.size() / 2]
	var left: float = hand.resting_slot_rect(hand.get_child(0)).position.x - SWEEP_MARGIN
	var right: float = hand.resting_slot_rect(hand.get_child(-1)).end.x + SWEEP_MARGIN
	await session.tick(session.EVIDENCE_LEAD)
	await _movie_leg(centers, left, center.x, MOVIE_PASS_FRAMES / 2)
	if session._scene.get("_hovered_card_index") != centers.size() / 2:
		session.issue("Movie sweep missed the middle card.")
	await session.tick(MOVIE_MIDDLE_DWELL_FRAMES)
	await _movie_leg(centers, center.x, right, MOVIE_PASS_FRAMES / 2)
	await _movie_leg(centers, right, left, MOVIE_PASS_FRAMES)
	var index: int = _index("attack")
	if index < 0:
		session.issue("Movie drag has no attack card.")
		return
	await _hover_card(index)
	var origin: Vector2 = session._pointer
	session.button(MOUSE_BUTTON_LEFT, true)
	await session.tick()
	var threshold := origin + Vector2(0.0, -DRAG_THRESHOLD_WITNESS)
	session.point(threshold)
	await session.tick()
	for step: int in range(1, DRAG_PATH_STEPS + 1):
		session.point(threshold + MOVIE_DRAG_SIDE_STEP * (float(step) / DRAG_PATH_STEPS))
		await session.tick()
	if session._scene.get("_drag_card_index") != index or session._scene.get("_drag_card_proxy") == null:
		session.issue("Movie drag did not stay in pointer-follow mode.")
	for step: int in range(1, DRAG_PATH_STEPS + 1):
		session.point((threshold + MOVIE_DRAG_SIDE_STEP).lerp(origin, float(step) / DRAG_PATH_STEPS))
		await session.tick()
	session.button(MOUSE_BUTTON_LEFT, false)
	await session.tick(TRAIL_FRAMES)
	if session._scene.get("_drag_card_index") >= 0 or _hand().size() != centers.size():
		session.issue("Movie cancel did not restore the five-card hand.")


func _movie_leg(centers: Array[Vector2], start: float, end: float, count: int) -> void:
	for frame: int in range(1, count + 1):
		var x: float = lerpf(start, end, float(frame) / count)
		session.point(Vector2(x, _line_y(centers, x)))
		await session.tick()


func _sweep() -> void:
	if not await session.begin("pointer"): return
	var hand: Control = session._scene.get("hand_box")
	var centers: Array[Vector2]
	var left: float = INF
	var right: float = -INF
	for slot: Control in hand.get_children():
		var bounds: Rect2 = hand.resting_slot_rect(slot)
		left = minf(left, bounds.position.x)
		right = maxf(right, bounds.end.x)
		centers.append(bounds.get_center())
	left = maxf(1.0, left - SWEEP_MARGIN)
	right = minf(Plan.SIZE.x - 1.0, right + SWEEP_MARGIN)
	await session.tick(session.EVIDENCE_LEAD)
	if session._case["size"] == 7 and session._case["fight"] in ["05", "12"]: _verify_greyed()
	for offset: float in SWEEP_OFFSETS:
		for speed: int in SWEEP_SPEEDS:
			for reverse: bool in [false, true]:
				var start: float = right if reverse else left
				var end: float = left if reverse else right
				await _sweep_pass(centers, start, end, offset, speed)
	if session._case["size"] == 7 and session._case["fight"] in ["02", "07"] \
		and OS.get_environment("FEL18_POINTER_SWEEP_ONLY") != "1":
		await _greyed_witness()


func _greyed_witness() -> void:
	if not await session.begin("greyed-witness"): return
	if session._case["fight"] == "02":
		# Setup only. Turn-edge sampling belongs to the 5- and 10-card cases.
		for count: int in range(Plan.GREYED_PASS_COUNT_02):
			var turn: int = session._scene.get("_combat_state")["turn"]
			var code: Key = Keys.physical_key(Keys.PASS)
			session.key(code, true)
			await RenderingServer.frame_post_draw
			session.key(code, false)
			for frame: int in range(ACTION_LIMIT):
				await RenderingServer.frame_post_draw
				if not session._scene.get("_animation_lock") and session._scene.get("_combat_state")["turn"] > turn:
					break
			if session._scene.get("_animation_lock") or session._scene.get("_combat_state")["turn"] <= turn:
				session.issue("Greyed-card setup could not advance a turn.")
				return
		for frame: int in range(TRAIL_FRAMES): await RenderingServer.frame_post_draw
	else:
		await session.tick(session.EVIDENCE_LEAD)
		await _walk(Plan.GREYED_WALK_07)
		session.point(session.NO_POINTER)
		await session.tick(TRAIL_FRAMES)
	session.rest()
	await session.tick(session.EVIDENCE_LEAD)
	_verify_greyed()
	await session.tick(session.EVIDENCE_LEAD)


func _sweep_pass(centers: Array[Vector2], start: float, end: float, offset: float, speed: int) -> void:
	var path: PackedVector2Array = PackedVector2Array()
	path.append(Vector2(start, _line_y(centers, start) + offset))
	var ordered: Array[Vector2] = centers.duplicate()
	if end < start: ordered.reverse()
	for center: Vector2 in ordered:
		if center.x > minf(start, end) and center.x < maxf(start, end):
			path.append(center + Vector2(0.0, offset))
	path.append(Vector2(end, _line_y(centers, end) + offset))
	var distances := PackedFloat64Array([0.0])
	for index: int in range(1, path.size()):
		distances.append(distances[index - 1] + path[index - 1].distance_to(path[index]))
	var step: float = float(speed) / Plan.FPS
	var length: float = distances[-1]
	session.point(path[0])
	await session.tick(TRAIL_FRAMES)
	session._sweep = "%d px/s, y%+.0f, %s" % [speed, offset, "right to left" if end < start else "left to right"]
	session.mark("sweep")
	var hand: Control = session._scene.get("hand_box")
	var previous_slot := -1
	var leg := 1
	for index: int in range(ceili(length / step) + 1):
		var distance: float = minf(length, index * step)
		while leg < path.size() - 1 and distances[leg] < distance:
			leg += 1
		var ratio: float = inverse_lerp(distances[leg - 1], distances[leg], distance)
		var point: Vector2 = path[leg - 1].lerp(path[leg], ratio)
		var slot: int = hand.card_index_at_point(point)
		if slot != previous_slot:
			session.mark("sweep hover" if slot >= 0 else "sweep exit", slot)
			previous_slot = slot
		session.point(point)
		await session.tick()
	session.mark("sweep end")
	session._sweep = ""
	session.point(session.NO_POINTER)
	await session.tick(TRAIL_FRAMES)


func _line_y(centers: Array[Vector2], x: float) -> float:
	for index: int in range(1, centers.size()):
		if x > centers[index].x: continue
		var a: Vector2 = centers[index - 1]
		var b: Vector2 = centers[index]
		return lerpf(a.y, b.y, inverse_lerp(a.x, b.x, clampf(x, a.x, b.x)))
	return centers.back().y

func _verify_greyed() -> void:
	var hand_cards: Array = session._frames.back()["cards"]
	var greyed: Array[String]
	for card: Dictionary in hand_cards:
		if card["kind"] == "hand" and not card["usable"]: greyed.append(card["id"])
	if greyed.is_empty():
		var detail: String = Plan.TODO_DESIGN_GREYED_CARD_FIGHT_02 if session._case["fight"] == "02" else "No greyed card observed."
		session.issue(detail)
	else:
		session.mark("greyed witness", -1, {"cards": greyed})


func _select_aim() -> void:
	var index: int = _index("attack")
	var options: Dictionary = _options(index)
	await session.tick(session.EVIDENCE_LEAD)
	if index < 0 or not options.get("playable", false):
		session.issue("No playable targeted attack.")
		return
	await _hover_card(index)
	await _click_card(index, "select")
	if session._scene.get("_selected_card_index") != index:
		session.issue("Pointer click did not select the attack.")
		await session.tick(TRAIL_FRAMES)
		return
	var targets: Array[Vector2i] = _targets(session._scene.get("_pending_target_tiles"))
	if targets.size() < 3: session.issue("Only %d distinct addressable legal aim targets." % targets.size())
	for tile: Vector2i in targets:
		session.mark("aim", index, {"tile": Observe.xy(tile)})
		session.point(_tile_point(tile))
		await session.tick(AIM_FRAMES)
		if session._scene.get("_hovered_board_tile") != tile:
			session.issue("Aim did not reach %s." % tile)
	if not targets.is_empty():
		var id: String = _hand()[index]
		await _click("confirm", index)
		await _after_play(id)


func _drag(mode: String) -> void:
	var index: int = _index("attack")
	var options: Dictionary = _options(index)
	await session.tick(session.EVIDENCE_LEAD)
	if index < 0 or not options.get("playable", false):
		session.issue("No playable targeted drag source.")
		return
	var targets: Array[Vector2i] = _targets(options.get("target_tiles", []))
	if targets.is_empty():
		session.issue("No addressable board target for drag.")
		return
	await _hover_card(index)
	var origin: Vector2 = session._pointer
	var id: String = _hand()[index]
	session.mark("drag press", index)
	session.button(MOUSE_BUTTON_LEFT, true)
	await session.tick()
	var threshold := origin + Vector2(0.0, -DRAG_THRESHOLD_WITNESS)
	session.mark("drag threshold", index)
	session.point(threshold)
	await session.tick()
	var target: Vector2 = _tile_point(targets.back())
	for step: int in range(1, DRAG_PATH_STEPS + 1):
		var point: Vector2 = threshold.lerp(target, float(step) / DRAG_PATH_STEPS)
		session.point(point)
		await session.tick()
	if session._scene.get("_drag_card_index") != index:
		session.issue("Pointer did not start a card drag.")
		session.button(MOUSE_BUTTON_LEFT, false)
		await session.tick(TRAIL_FRAMES)
		return
	match mode:
		"play":
			session.mark("release", index, {"tile": Observe.xy(targets.back())})
			session.button(MOUSE_BUTTON_LEFT, false)
			await _after_play(id)
		"hand-release":
			for step: int in range(1, DRAG_PATH_STEPS + 1):
				session.point(target.lerp(origin, float(step) / DRAG_PATH_STEPS))
				await session.tick()
			session.mark("cancel release", index)
			session.button(MOUSE_BUTTON_LEFT, false)
		"right-click":
			session.mark("cancel right-click", index)
			session.button(MOUSE_BUTTON_RIGHT, true)
			await session.tick()
			session.button(MOUSE_BUTTON_RIGHT, false)
		"escape":
			session.mark("cancel escape", index)
			session.key(KEY_ESCAPE, true)
			await session.tick()
			session.key(KEY_ESCAPE, false)
	if mode != "play":
		await session.tick(TRAIL_FRAMES)
		if session._left_down: session.button(MOUSE_BUTTON_LEFT, false)
		if session._scene.get("_drag_card_index") >= 0 or session._scene.get("_selected_card_index") >= 0 or not _hand().has(id):
			session.issue("Cancel did not restore the unplayed card.")


func _untargeted(kind: String) -> bool:
	var index: int = _index(kind)
	await session.tick(session.EVIDENCE_LEAD)
	if index < 0:
		session.issue("No %s card in this hand." % kind)
		return false
	var options: Dictionary = _options(index)
	if kind == "area" and not options.get("playable", false):
		var state: Dictionary = session._scene.get("_combat_state")
		var engine: RefCounted = session._scene.get("_combat_engine")
		for tile: Vector2i in engine.player_movement_targets(state):
			var predicted: Dictionary = engine.apply_player_movement(state, tile)
			if session._scene.call("_card_playability_for_state", predicted, index).get("printed_playable", false):
				if not await _walk(tile): break
				options = _options(index)
				break
	if not options.get("playable", false) or not options.get("complete", false):
		session.issue("%s card cannot be played without a target from this state." % kind)
		return false
	var id: String = _hand()[index]
	await _hover_card(index)
	await _click_card(index, "select")
	if session._scene.get("_selected_card_index") != index:
		session.issue("%s card did not enter confirmation." % kind)
		return false
	await _click_card(index, "confirm")
	return await _after_play(id)


func _walk(tile: Vector2i) -> bool:
	var state: Dictionary = session._scene.get("_combat_state")
	var origin: Vector2i = state["player"]["pos"]
	session.point(_tile_point(origin))
	await session.tick()
	await _click("setup walk start")
	if not session._scene.get("_player_movement_target_tiles").has(tile): return false
	session.point(_tile_point(tile))
	await session.tick()
	await _click("setup walk confirm", -1, {"tile": Observe.xy(tile)})
	await _wait_unlock()
	state = session._scene.get("_combat_state")
	return state.get("player", {}).get("pos") == tile


func _pass() -> void:
	await session.tick(session.EVIDENCE_LEAD)
	var before: Dictionary = session._frames.back()
	var code: Key = Keys.physical_key(Keys.PASS)
	session.mark("pass")
	session.key(code, true)
	await session.tick()
	session.key(code, false)
	await _wait_unlock()
	var after: Dictionary = session._frames.back()
	if int(after["turn"]) <= int(before["turn"]):
		session.issue("Pass did not reach the next player turn.")
		return
	var drew: bool = int(after["draw_revision"]) > int(before["draw_revision"])
	if not drew and session._subcase == "pass":
		var detail: String = "The fixture starts over the production hand cap of %d." % CombatEngine.MAX_HAND_SIZE if session._case["size"] == 10 else "No draw revision change after Pass."
		session.issue(detail)


func _controller() -> void:
	var router: Node = session.root.get_node("InputRouter")
	await session.tick(session.EVIDENCE_LEAD)
	router.set_forced_state_for_test("controller", "steam_deck")
	await session.tick(HOVER_DWELL)
	if session._scene.get("_controller_region") != "hand":
		await _joy_press(JOY_BUTTON_X, "focus hand")
	var index: int = _index("attack")
	if index < 0 or not _options(index).get("playable", false):
		session.issue("No playable targeted controller card.")
		return
	session.mark("d-pad press", _focus())
	session.joy(JOY_BUTTON_DPAD_RIGHT, true)
	await session.tick()
	var first: int = _focus()
	await session.tick(DPAD_INITIAL)
	session.mark("held d-pad repeat", first)
	await session.tick(DPAD_HOLD_WITNESS - DPAD_INITIAL)
	var repeats: int = 0
	var frames: Array = session._frames
	for i: int in range(frames.size() - DPAD_HOLD_WITNESS, frames.size()):
		if frames[i]["focus"] != frames[i - 1]["focus"]: repeats += 1
	session.joy(JOY_BUTTON_DPAD_RIGHT, false)
	await session.tick()
	if repeats == 0:
		session.issue("A held D-pad press did not repeat in the viewport (focus %d); sampling an explicit repeat-event stream." % first)
		session.mark("d-pad press", _focus())
		session.joy(JOY_BUTTON_DPAD_RIGHT, true)
		await session.tick(DPAD_INITIAL)
		for repeat: int in range(DPAD_REPEAT_EVENTS):
			session.mark("injected d-pad repeat", _focus())
			session.joy(JOY_BUTTON_DPAD_RIGHT, true)
			await session.tick(DPAD_INTERVAL)
		session.joy(JOY_BUTTON_DPAD_RIGHT, false)
		await session.tick()
	for attempt: int in range(_hand().size()):
		if _focus() == index: break
		await _joy_press(JOY_BUTTON_DPAD_RIGHT, "d-pad press", _focus())
	if _focus() != index:
		session.issue("D-pad did not acquire the attack card.")
		return
	var id: String = _hand()[index]
	await _joy_press(JOY_BUTTON_A, "select", index)
	await session.tick(HOVER_DWELL)
	if session._scene.get("_selected_card_index") != index:
		session.issue("Controller did not select the attack.")
		return
	var targets: Array = session._scene.get("_pending_target_tiles")
	if not targets.has(session._scene.get("_controller_board_tile")):
		session.issue("Controller hand-to-board focus did not acquire a legal target.")
		return
	await _joy_press(JOY_BUTTON_A, "confirm", index)
	await _after_play(id)


func _focus() -> int:
	return int(session._scene.get("_controller_hand_index"))


func _joy_press(button: JoyButton, kind: String, index: int = -1) -> void:
	session.mark(kind, index)
	session.joy(button, true)
	await session.tick()
	session.joy(button, false)
	await session.tick()


func _hover_card(index: int) -> void:
	session.mark("hover", index)
	session.point(_card_point(index))
	await session.tick(HOVER_DWELL)
	if session._scene.get("_hovered_card_index") != index:
		session.issue("Pointer did not hover slot %d." % index)


func _click_card(index: int, kind: String) -> void:
	session.point(_card_point(index))
	await session.tick()
	await _click(kind, index)


func _click(kind: String, index: int = -1, detail: Dictionary = {}) -> void:
	session.button(MOUSE_BUTTON_LEFT, true)
	await session.tick()
	session.mark(kind, index, detail)
	session.button(MOUSE_BUTTON_LEFT, false)
	await session.tick()


func _after_play(id: String) -> bool:
	# Drag confirmation yields to restore the source slot before it locks.
	await session.tick()
	if session._case["interaction"] == "drag" and OS.get_environment("FEL18_FIXED_DRAG_TAIL") == "1":
		await session.tick(REPLAY_PLAY_TAIL_FRAMES)
		if session._scene.get("_animation_lock"):
			session.issue("Drag play remained locked at the fixed replay horizon.")
	else:
		await _wait_unlock()
	if _hand().has(id):
		session.issue("Play did not remove %s from the hand." % id)
		return false
	return true


func _wait_unlock() -> void:
	for index: int in range(ACTION_LIMIT):
		if not session._scene.get("_animation_lock"): break
		await session.tick()
	if session._scene.get("_animation_lock"):
		session.issue("Animation still locked at the frame budget.")
	await session.tick(TRAIL_FRAMES)


func _hand() -> Array:
	var state: Dictionary = session._scene.get("_combat_state")
	return state.get("deck", {}).get("hand", [])


func _index(kind: String) -> int:
	var ids: Array = _hand()
	for index: int in range(ids.size()):
		var definition: Dictionary = session._scene.call("_card_def", ids[index], session._scene.get("_combat_state"))
		var actions: Array = definition.get("actions", [])
		if actions.is_empty(): continue
		var type: String = actions[0].get("type", "")
		if (kind == "attack" and type in ["ranged", "melee"]) or (kind == "self" and type == "block") or (kind == "area" and type == "aoe"):
			return index
	return -1


func _options(index: int) -> Dictionary:
	return {} if index < 0 else session._scene.call("_card_play_options_for_index", index).get("play", {})


func _card_point(index: int) -> Vector2:
	var widget: Control = session._scene.call("_hand_card_control", index)
	return widget.get_global_transform_with_canvas() * (widget.size * 0.5)


func _tile_point(tile: Vector2i) -> Vector2:
	var board: Control = session._scene.get("board_view")
	return board.get_global_transform_with_canvas() * (board.call("_tile_center", tile) as Vector2)


func _targets(raw: Array) -> Array[Vector2i]:
	var board: Control = session._scene.get("board_view")
	var targets: Array[Vector2i]
	for tile: Vector2i in raw:
		var point: Vector2 = _tile_point(tile)
		if Rect2(Vector2.ZERO, Plan.SIZE).has_point(point) and board.call("tile_at_global_position", point) == tile:
			targets.append(tile)
		if targets.size() == 3: break
	# Finish on the first legal target, generally an enemy before terrain.
	if targets.size() > 1: targets.push_back(targets.pop_front())
	return targets
