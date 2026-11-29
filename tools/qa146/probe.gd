extends "res://tools/fel18/probe.gd"

const Hover = preload("res://tools/qa144/hover_watch.gd")
const HOLD_FRAMES: int = Plan.FPS
const EDGE_INSET: float = 4.0
const HOLD_POINTS := ["centre", "left_edge", "right_edge", "screen_bottom"]
const NEIGHBOUR_SETTLE_FRAMES: int = 20


func _run_special() -> bool:
	if OS.get_environment("QA146_HOLDS") != "1":
		return false
	_case = {"fight": "07", "size": 7, "interaction": "holds"}
	if not await begin("holds"):
		return true
	var cases: Array[Dictionary]
	for direction: int in [1, -1]:
		for step: int in range(1, 7):
			var index: int = step if direction == 1 else 6 - step
			for location: String in HOLD_POINTS:
				var label := "%d-to-%d-%s" % [index - direction, index, location]
				await _prepare_hold(index - direction)
				point(_hold_point(index, "centre"))
				await tick()
				var handoff: int = _scene._hovered_card_index
				point(_hold_point(index, location))
				cases.append(await _hold(label, index, handoff))
	await _prepare_hold(0)
	point(_hold_point(4, "right_edge"))
	cases.append(await _hold("jump-0-to-4-right_edge", 4, 0))
	_json(_output.path_join("holds.json"), cases)
	return true


func _prepare_hold(from: int) -> void:
	_frames.clear()
	point(NO_POINTER)
	await tick(NEIGHBOUR_SETTLE_FRAMES)
	point(_hold_point(from, "centre"))
	await tick(NEIGHBOUR_SETTLE_FRAMES)
	if _scene._hovered_card_index != from:
		_abort("hold did not start from slot %d" % from)


func _hold(label: String, target: int, handoff: int) -> Dictionary:
	var after_motion: int = _scene._hovered_card_index
	_frames.clear()
	var fan: Control = _scene.hand_box
	var settle_frames: Array[int]
	var mark_settle: Callable = func() -> void: settle_frames.append(_frames.size())
	# Historical release snapshots may predate the settled-glide signal.
	var observes_settle: bool = fan.has_signal("motion_finished")
	if observes_settle:
		fan.connect("motion_finished", mark_settle)
	await tick(HOLD_FRAMES)
	if observes_settle:
		fan.disconnect("motion_finished", mark_settle)
	return {"case": label, "target": target, "handoff": handoff, "after_motion": after_motion,
		"settle_frames": settle_frames, "frames": _frames.duplicate()}


func _hold_point(index: int, location: String) -> Vector2:
	var card: Control = _scene._hand_card_control(index)
	var transform: Transform2D = card.get_global_transform_with_canvas()
	var local: Vector2 = card.size * 0.5
	match location:
		"left_edge": local.x = EDGE_INSET / transform.x.length()
		"right_edge": local.x = card.size.x - EDGE_INSET / transform.x.length()
	var point: Vector2 = transform * local
	if location == "screen_bottom":
		point.y = Plan.SIZE.y - EDGE_INSET
	return point
