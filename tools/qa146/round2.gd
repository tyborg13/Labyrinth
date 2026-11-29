extends "res://tools/fel18/probe.gd"

const Hover = preload("res://tools/qa144/hover_watch.gd")
const Empower = preload("res://scripts/card_empower_controller.gd")
const Card = preload("res://scripts/card_widget.gd")
const FIGHT := "05"
const HAND_SIZE: int = 5
const LOWERING_SLOT: int = 2
const SETTLE: int = 48
const HOLD_SECONDS: int = 3
const BOTTOM_SETTLE_FRAMES: int = 12
const PRESS_INTERVAL: int = 3
const BODY_SEAL_CROSSING: int = 8
const WATCH_HANDOFF_WINDOW: int = 8
const BOTTOM_INSET: float = 6.0
const TRAILING_INSET: float = 4.0
const SLIDE_SHIFT := Vector2(84.0, 0.0)
const SHAPE_EPSILON: float = 0.0001
const DIAL_SAMPLES := [0.35, 0.50, 0.65]
const EMPOWER_CARD := "overclock"


func _run_special() -> bool:
	_case = {"fight": FIGHT, "size": HAND_SIZE, "interaction": "round2"}
	var results: Dictionary = {}
	if not await begin("lowering-draw"): return true
	results["lowering-draw"] = await _lowering_draw()
	if not await begin("vacated-strip"): return true
	results["vacated-strip"] = await _vacated_strip()
	if not await begin("body-press"): return true
	results["body-press"] = await _trailing_body()
	if not await begin("seal-still"): return true
	var still: Dictionary = await _trailing_seal(false)
	if not await begin("seal-moved"): return true
	var moved: Dictionary = await _trailing_seal(true)
	if not await begin("seal-body-press"): return true
	var body: Dictionary = await _press_body_under_future_seal()
	results["seal-press"] = {"passed": still.get("passed", false) and moved.get("passed", false) and body.get("passed", false),
		"result": "still_%s+move_%s" % [still.get("result", "missing"), moved.get("result", "missing")],
		"still": still, "moved": moved, "body": body}
	if not await begin("time-watch"): return true
	results["time-watch"] = await _time_watch()
	_json(_output.path_join("round2.json"), results)
	return true


func _card(index: int) -> Card:
	return _scene._hand_card_control(index)


func _hand() -> Array:
	return _scene._combat_state["deck"]["hand"]


func _refresh_hand() -> void:
	_scene._mark_combat_preview_state_changed()
	_scene._refresh_ui()


func _world_point(control: Control, fraction: Vector2) -> Vector2:
	return control.get_global_transform_with_canvas() * (control.size * fraction)


func _rect_contains(control: Control, endpoint: Vector2) -> bool:
	var local: Vector2 = control.get_global_transform_with_canvas().affine_inverse() * endpoint
	return Rect2(Vector2.ZERO, control.size).has_point(local)


func _lowering_draw() -> Dictionary:
	var index: int = LOWERING_SLOT
	point(_world_point(_card(index), Vector2(0.5, 0.5)))
	await tick(SETTLE)
	if _scene._hovered_card_index != index:
		return {"passed": false, "result": "fixture_failed"}
	point(NO_POINTER)
	await tick()
	var hand: Control = _scene.hand_box
	var slot: Control = hand.get_child(index)
	var scale_before: float = slot.scale.x
	var deck: Dictionary = _scene._combat_state["deck"]
	deck["hand"].append(deck["draw"].pop_front())
	_refresh_hand()
	var scale_after: float = slot.scale.x
	point(_world_point(_card(0), Vector2(0.5, 0.5)))
	var early: int = 0
	var rose: bool = false
	var samples: Array[Dictionary]
	var previous: float = scale_after
	for frame: int in range(SETTLE):
		await tick()
		var scale_now: float = slot.scale.x
		var moving: bool = scale_now > 1.0 + SHAPE_EPSILON
		rose = rose or (moving and scale_now > previous + SHAPE_EPSILON and early == 0)
		if moving and not _scene._hand_relayout_hover_pending:
			early += 1
		samples.append({"frame": frame, "scale": scale_now, "pending": _scene._hand_relayout_hover_pending,
			"hover": _scene._hovered_card_index})
		previous = scale_now
	var smooth: bool = scale_before > 1.0 + SHAPE_EPSILON and is_equal_approx(scale_before, scale_after) and not rose
	return {"passed": early == 0 and smooth and is_equal_approx(slot.scale.x, 1.0),
		"result": "early_%d+smooth_%s" % [early, smooth], "samples": samples}


func _vacated_strip() -> Dictionary:
	var hand: Array = _hand()
	hand.resize(1)
	_refresh_hand()
	await tick(SETTLE)
	var card: Card = _card(0)
	var transform: Transform2D = card.get_global_transform_with_canvas()
	var endpoint: Vector2 = transform * Vector2(card.size.x * 0.5, card.size.y - BOTTOM_INSET / transform.y.length())
	if not Rect2(Vector2.ZERO, Vector2(Plan.SIZE)).has_point(endpoint):
		return {"passed": false, "result": "fixture_point_offscreen", "point": Observe.xy(endpoint)}
	point(endpoint)
	_frames.clear()
	await tick(HOLD_SECONDS * Plan.FPS)
	var changes: int = 0
	var last: int = 0
	var previous_scale: float = _frames[0]["cards"][0]["scale"][0]
	var lower_steps: int = 0
	var after_settle: int = 0
	for frame: int in range(_frames.size()):
		var row: Dictionary = _frames[frame]
		var emph: int = row["emphasis_index"]
		if emph != last:
			changes += 1
			last = emph
		var scale_now: float = row["cards"][0]["scale"][0]
		var step: float = scale_now - previous_scale
		if step < -SHAPE_EPSILON:
			lower_steps += 1
		if frame >= BOTTOM_SETTLE_FRAMES and absf(step) > SHAPE_EPSILON:
			after_settle += 1
		previous_scale = scale_now
	var vacated: bool = not _rect_contains(card, endpoint)
	var accepted: Array[int]
	card.activated.connect(func() -> void: accepted.append(0), CONNECT_ONE_SHOT)
	button(MOUSE_BUTTON_LEFT, true)
	button(MOUSE_BUTTON_LEFT, false)
	var stable: bool = changes == 0 and lower_steps == 0 and after_settle == 0
	return {"passed": stable and vacated and accepted == [0] and _scene._selected_card_index == 0,
		"result": "changes_%d+click_%d" % [changes, accepted.size()], "vacated": vacated,
		"lower_steps": lower_steps, "lift_changes_after_settle": after_settle, "frames": _frames.duplicate()}


func _begin_trailing_slide() -> void:
	var hand: Control = _scene.hand_box
	var origins: Array[Dictionary] = hand.close_slide_origins()
	var starts: Dictionary = {}
	for index: int in range(origins.size()):
		origins[index]["center"] += SLIDE_SHIFT
		starts[hand.get_child(index)] = origins[index]
	_scene._queue_hand_pointer_resolve()
	hand.begin_close_slide(starts)


func _trailing_point(control: Control) -> Vector2:
	var transform: Transform2D = control.get_global_transform_with_canvas()
	return transform * Vector2(control.size.x - TRAILING_INSET / transform.x.length(), control.size.y * 0.5)


func _trailing_body() -> Dictionary:
	var index: int = _hand().size() - 1
	var card: Card = _card(index)
	_begin_trailing_slide()
	var endpoint: Vector2 = _trailing_point(card)
	var drawn: int = Hover.drawn_index(_scene, endpoint)
	var accepted: Array[int]
	card.activated.connect(func() -> void: accepted.append(index), CONNECT_ONE_SHOT)
	point(endpoint)
	button(MOUSE_BUTTON_LEFT, true)
	await tick(PRESS_INTERVAL)
	var slid_away: bool = not _rect_contains(card, endpoint)
	button(MOUSE_BUTTON_LEFT, false)
	return {"passed": drawn == index and slid_away and accepted == [index] and _scene._selected_card_index == index,
		"result": "activated_%d" % accepted.size(), "card": card.card_id,
		"press_owner": drawn, "slid_away": slid_away, "point": Observe.xy(endpoint)}


func _charge_last_seal(index: int) -> Control:
	var hand: Array = _hand()
	hand[index] = EMPOWER_CARD
	_refresh_hand()
	await tick(SETTLE)
	await Empower.toggle(_scene, index, "keyboard")
	await tick(SETTLE)
	return _card(index).get_node_or_null("EmpowerSeal")


func _trailing_seal(move: bool) -> Dictionary:
	var index: int = _hand().size() - 1
	var seal: Control = await _charge_last_seal(index)
	if seal == null or not _scene._hand_card_empowered(index):
		return {"passed": false, "result": "fixture_failed"}
	_begin_trailing_slide()
	var endpoint: Vector2 = _trailing_point(seal)
	var press_point: Vector2 = endpoint
	point(endpoint)
	button(MOUSE_BUTTON_LEFT, true)
	if move:
		await tick(PRESS_INTERVAL)
		endpoint = _trailing_point(seal)
		point(endpoint)
	await tick(PRESS_INTERVAL)
	var slid_away: bool = not _rect_contains(seal, endpoint)
	button(MOUSE_BUTTON_LEFT, false)
	var toggled: bool = not _scene._hand_card_empowered(index)
	var distance: float = press_point.distance_to(endpoint)
	return {"passed": slid_away and (distance >= Card.DRAG_THRESHOLD) == move
		and toggled != move and _scene._selected_card_index == -1,
		"result": "toggle_%d" % int(toggled), "distance": distance, "slid_away": slid_away}

func _press_body_under_future_seal() -> Dictionary:
	var index: int = _hand().size() - 1
	var seal: Control = await _charge_last_seal(index)
	if seal == null or not _scene._hand_card_empowered(index):
		return {"passed": false, "result": "fixture_failed"}
	var endpoint: Vector2 = _world_point(seal, Vector2(0.5, 0.5))
	_begin_trailing_slide()
	var card: Card = _card(index)
	var pressed_body: bool = (
		not _rect_contains(seal, endpoint) and _rect_contains(card, endpoint)
		and Hover.drawn_index(_scene, endpoint, true) == index
	)
	var accepted: Array[int]
	card.activated.connect(func() -> void: accepted.append(index), CONNECT_ONE_SHOT)
	point(endpoint)
	button(MOUSE_BUTTON_LEFT, true)
	await tick(BODY_SEAL_CROSSING)
	var released_on_seal: bool = _rect_contains(seal, endpoint)
	button(MOUSE_BUTTON_LEFT, false)
	var charged: bool = _scene._hand_card_empowered(index)
	return {"passed": pressed_body and released_on_seal and charged and accepted == [index],
		"pressed_body": pressed_body, "released_on_seal": released_on_seal, "charged": charged,
		"activated": accepted.size()}


func _time_watch() -> Dictionary:
	for left: int in range(_hand().size() - 1):
		var right: int = left + 1
		var outgoing: Card = _card(right)
		var incoming: Card = _card(left)
		point(_world_point(outgoing, Vector2(0.5, 0.5)))
		await tick(SETTLE)
		point(_world_point(incoming, Vector2(0.5, 0.5)))
		for frame: int in range(WATCH_HANDOFF_WINDOW):
			await tick()
			if _scene._hovered_card_index != left:
				continue
			var watch: Control = outgoing.get_node("TimeCostBadge")
			if int(Observe.paint(watch)["order"][1]) <= int(Observe.paint(incoming)["order"][1]):
				continue
			for y: float in DIAL_SAMPLES:
				for x: float in DIAL_SAMPLES:
					var endpoint: Vector2 = _world_point(watch, Vector2(x, y))
					if not _rect_contains(incoming, endpoint):
						continue
					var accepted: Array[int]
					incoming.activated.connect(func() -> void: accepted.append(left), CONNECT_ONE_SHOT)
					outgoing.activated.connect(func() -> void: accepted.append(right), CONNECT_ONE_SHOT)
					point(endpoint)
					button(MOUSE_BUTTON_LEFT, true)
					button(MOUSE_BUTTON_LEFT, false)
					var actual: String = _hand()[accepted[0]] if accepted.size() == 1 else "none"
					return {"passed": accepted == [right], "result": actual,
						"expected": outgoing.card_id, "point": Observe.xy(endpoint), "frame": frame}
	return {"passed": false, "result": "fixture_no_overlap"}
