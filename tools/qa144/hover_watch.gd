extends RefCounted

const BOARD_SIZE := Vector2i(1920, 1080)
const OUTSIDE_HAND := Vector2(960, 450)
const FULL_OPENING_HAND := 5
const SLOW_DWELL_FRAMES := 24
const FAST_DWELL_FRAMES := 1
const REST_FRAMES := 20
const TEST_POINTS := [Vector2(0.14, 0.2), Vector2(0.5, 0.12), Vector2(0.86, 0.2), Vector2(0.5, 0.5)]
const AIM_X := [0.2, 0.4, 0.6, 0.8]
const AIM_Y := [0.25, 0.4, 0.6, 0.75]
const REPRO_SWEEP := [Vector2(481.8537, 845.5821), Vector2(721.9374, 837.085), Vector2(818.8883, 832.4932)]
const REPRO_CLICK := Vector2(558.1792, 823.7743)

var _seen: Dictionary = {}
var _active: Dictionary = {}
var _last_pointer: Vector2 = OUTSIDE_HAND

func attach(_scene: Node) -> void:
	_active = {}
	_last_pointer = OUTSIDE_HAND

func can_start(scene: Node) -> bool:
	if not scene._hand_pointer_hover_allowed() or not scene.hand_box.is_visible_in_tree(): return false
	var count: int = scene.hand_box.get_child_count()
	var key := "%s:%s" % [scene._run_state.get("run_index"), count]
	return count >= FULL_OPENING_HAND and not _seen.has(key)

func sweep(hunt: SceneTree, capture: Callable = Callable()) -> void:
	var scene: Node = hunt.scene
	var total: int = scene.hand_box.get_child_count()
	_seen["%s:%s" % [scene._run_state.get("run_index"), total]] = true
	var rows: Array[Dictionary]
	if capture.is_valid(): await capture.call("hand-baseline")
	for dwell: int in [SLOW_DWELL_FRAMES, FAST_DWELL_FRAMES]:
		for direction: int in [1, -1]:
			for step: int in range(total):
				var index: int = step if direction > 0 else total - 1 - step
				var widget: Control = scene._hand_card_control(index)
				if widget == null: continue
				var point: Vector2 = _point_for(scene, index)
				_move(hunt.root, point)
				await hunt.process_frame
				var row: Dictionary = _geometry(scene)
				row.merge({"requested": index, "hover": scene._hovered_card_index, "dwell": dwell,
					"direction": direction, "point": str(point), "targetable": point != OUTSIDE_HAND})
				rows.append(row)
				if capture.is_valid() and rows.size() == 2: await capture.call("hand-transfer")
				for frame: int in range(dwell - 1): await hunt.process_frame
	_move(hunt.root, OUTSIDE_HAND)
	for frame: int in range(REST_FRAMES): await hunt.process_frame
	if capture.is_valid(): await capture.call("hand-exit")
	var result: Dictionary = _rest(scene)
	result.merge({"context": hunt._context(), "total": total, "rows": rows,
		"reduced": scene._reduced_motion_enabled(), "size": str(scene.get_viewport_rect().size)})
	hunt._emit("qa144_hover", result)

func during_action(hunt: SceneTree) -> void:
	var scene: Node = hunt.scene
	if scene._run_state.get("mode") != "combat":
		_active = {}
		return
	var draw: bool = scene._opening_hand_draw_in_progress or not scene._draw_hand_transition_proxies.is_empty()
	var play: bool = scene._animating_hand_card_index >= 0
	var phase: String = "draw" if draw else ("play" if play else "")
	var run: Variant = scene._run_state.get("run_index")
	var key := "%s:%s" % [run, phase]
	if not phase.is_empty() and not _seen.has(key):
		if _active.is_empty():
			_active = {"phase": phase, "run": run, "context": hunt._context(), "samples": 0, "draw_proxies": 0}
		if _active["phase"] != phase: return
		_active["draw_proxies"] = maxi(_active["draw_proxies"], scene._draw_hand_transition_proxies.size())
		var total: int = scene.hand_box.get_child_count()
		if total > 0:
			var span: int = maxi(1, (total - 1) * 2)
			var step: int = int(_active["samples"]) % span
			var index: int = mini(step, span - step)
			var widget: Control = scene._hand_card_control(index)
			if widget != null:
				_move(hunt.root, widget.get_global_transform_with_canvas() * (widget.size * Vector2(0.5, 0.24)))
				_active["samples"] += 1
	elif not _active.is_empty() and not scene._animation_lock:
		_move(hunt.root, OUTSIDE_HAND)
		_seen["%s:%s" % [run, _active["phase"]]] = true
		_active["geometry"] = _geometry(scene)
		hunt._emit("qa144_hover_overlap", _active)
		_active = {}

func _move(window: Window, point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.relative = point - _last_pointer
	_last_pointer = point
	window.push_input(event, true)

func _rest(scene: Node) -> Dictionary:
	var deviations: Array[Dictionary]
	for child: Control in scene.hand_box.get_children():
		if not child.is_visible_in_tree(): continue
		var resting: Rect2 = scene.hand_box.resting_slot_rect(child)
		var actual: Vector2 = child.get_global_transform_with_canvas() * (child.size * 0.5)
		var offset: Vector2 = actual - resting.get_center()
		if offset.length() > 1.0 or not child.scale.is_equal_approx(Vector2.ONE):
			deviations.append({"slot": child.get_index(), "offset": str(offset), "scale": str(child.scale)})
	return {"hover_at_rest": scene._hovered_card_index, "emphasis_at_rest": scene.hand_box.emphasized_index(),
		"sliding_at_rest": scene.hand_box.is_sliding(), "offsets_at_rest": deviations}

func _geometry(scene: Node) -> Dictionary:
	var mismatches: Array[Dictionary]
	var tested: int = 0
	var widgets: Array[Control]
	for index: int in range(scene.hand_box.get_child_count()):
		var widget: Control = scene._hand_card_control(index)
		widgets.append(widget if widget != null and widget.is_visible_in_tree() else null)
	for widget: Control in widgets:
		if widget == null: continue
		for fraction: Vector2 in TEST_POINTS:
			var point: Vector2 = widget.get_global_transform_with_canvas() * (widget.size * fraction)
			if not scene.get_viewport_rect().has_point(point): continue
			var drawn: int = _drawn_index(scene, point, widgets)
			var actual: int = scene.hand_box.card_index_at_point(point)
			tested += 1
			if actual != drawn:
				mismatches.append({"point": point, "drawn": drawn, "hit": actual})
	return {"tested": tested, "mismatches": mismatches}

func _point_for(scene: Node, index: int) -> Vector2:
	var widget: Control = scene._hand_card_control(index)
	var widgets: Array[Control]
	for slot: int in range(scene.hand_box.get_child_count()):
		widgets.append(scene._hand_card_control(slot))
	for y: float in AIM_Y:
		for x: float in AIM_X:
			var point: Vector2 = widget.get_global_transform_with_canvas() * (widget.size * Vector2(x, y))
			if scene.get_viewport_rect().has_point(point) and scene.hand_box.card_index_at_point(point) == index and _drawn_index(scene, point, widgets) == index:
				return point
	return OUTSIDE_HAND

static func drawn_index(scene: Node, point: Vector2, include_seals: bool = false) -> int:
	var widgets: Array[Control]
	for index: int in range(scene.hand_box.get_child_count()):
		widgets.append(scene._hand_card_control(index))
	return _drawn_index(scene, point, widgets, include_seals)

static func _drawn_index(scene: Node, point: Vector2, widgets: Array[Control], include_seals: bool = false) -> int:
	var drawn: int = -1
	var top: int = -2147483648
	for index: int in range(widgets.size()):
		var widget: Control = widgets[index]
		if widget == null or not widget.is_visible_in_tree(): continue
		var slot: Control = scene.hand_box.get_child(index)
		var z: int = slot.z_index
		if widget != slot:
			var scaler: Control = widget.get_parent()
			z += scaler.z_index + widget.z_index
		var watch: Control = widget.get_node_or_null("TimeCostBadge")
		var on_watch: bool = watch != null and watch.is_visible_in_tree() and watch.has_method("contains_painted_point") \
			and watch.contains_painted_point(watch.get_global_transform_with_canvas().affine_inverse() * point)
		var seal: Control = widget.get_node_or_null("EmpowerSeal") if include_seals else null
		var local: Vector2 = widget.get_global_transform_with_canvas().affine_inverse() * point
		var on_seal: bool = false
		if seal != null and seal.is_visible_in_tree():
			var seal_local: Vector2 = seal.get_global_transform_with_canvas().affine_inverse() * point
			on_seal = Rect2(Vector2.ZERO, seal.size).has_point(seal_local)
		if on_seal:
			z += seal.z_index
		elif on_watch:
			z += watch.z_index
		elif not Rect2(Vector2.ZERO, widget.size).has_point(local):
			continue
		if z < top: continue
		top = z
		drawn = index
	return drawn
