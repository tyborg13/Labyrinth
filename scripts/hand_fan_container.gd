extends Container
class_name HandFanContainer

const DEFAULT_ARCH_HEIGHT: float = 14.0
const DEFAULT_MAX_ROTATION_DEGREES: float = 3.0
const DEFAULT_BOTTOM_OVERFLOW_ALLOWANCE: float = 2.0
const DEFAULT_HORIZONTAL_OVERFLOW_ALLOWANCE: float = 92.0
const DEFAULT_CARD_OVERLAP_RATIO: float = 0.20
const DENSE_OVERLAP_START_COUNT: int = 5
const DENSE_OVERLAP_RATIO_STEP: float = 0.07
const MAX_CARD_OVERLAP_RATIO: float = 0.40
const DEFAULT_EMPHASIS_SCALE: float = 1.28
const DEFAULT_EMPHASIS_EXTRA_LIFT: float = 12.0
const TARGETING_EMPHASIS_SCALE: float = 1.10
const TARGETING_EMPHASIS_EXTRA_LIFT: float = 22.0
const DEFAULT_EMPHASIS_REMAINING_OVERLAP: float = 12.0
const DEFAULT_EMPHASIS_MAX_SIDE_SHIFT: float = 60.0
const DEFAULT_MIN_EXPOSED_CARD_WIDTH: float = 36.0
const EMPHASIS_Z_INDEX_BONUS: int = 100
const EMPHASIS_TRANSITION_SECONDS: float = 0.13
const DRAG_POSE_SECONDS: float = 0.08
const CLOSE_SLIDE_SECONDS: float = 0.18
const SPREAD_EASE_SECONDS: float = 0.12
const CONTAINER_SNAP_ALLOWANCE: float = 1.0

# Rotation weight, scale above rest, and lift above rest. A pose belongs to
# its slot so deleting or reordering the hand cannot transfer it to another card.
class EmphasisPose:
	var value := Vector3.ZERO
	var start := Vector3.ZERO
	var target := Vector3.ZERO
	var spread := Vector2.ZERO
	var spread_start := Vector2.ZERO
	var spread_target := Vector2.ZERO
	var elapsed: float = 0.0
	var seconds: float = 0.0
	var spread_seconds: float = 0.0
	var layout_spread: float = 0.0
	var lower_order: int = -1

	func retarget(next: Vector3, duration: float) -> void:
		if target == next and duration > 0.0:
			return
		start = value
		target = next
		elapsed = 0.0
		seconds = duration
		spread_start = spread
		spread_target = Vector2(next.x, next.y)
		spread_seconds = SPREAD_EASE_SECONDS if duration == DRAG_POSE_SECONDS else duration
		if duration == 0.0:
			value = next
			spread = spread_target

	func advancing() -> bool:
		return elapsed < maxf(seconds, spread_seconds)

	func advance(delta: float) -> void:
		if not advancing():
			return
		elapsed += delta
		value = target.lerp(start, _remaining(seconds))
		spread = spread_target.lerp(spread_start, _remaining(spread_seconds))

	func _remaining(duration: float) -> float:
		if elapsed >= duration:
			return 0.0
		var remaining: float = 1.0 - elapsed / duration
		return remaining * remaining * remaining

## The cards of a slide (a closing gap, or neighbours easing apart or back) reached their slots.
signal slide_finished
signal layout_applied
signal motion_finished

## False under reduced motion: neighbours then snap to a new spread, as before.
## Covers hover moving card to card as well as snapped (click, drag) changes.
var spread_ease_enabled: bool = true
var pointer_hover_card: Control
var pointer_press_card: Control
var _card_gap: float = 0.0
var _fan_adjustment := Vector2.ZERO
var _layout_reflow_pending: bool = false
var _combat_count: int = 0
var _fight_center_x: float = 0.0
var _last_layout_transform := Transform2D.IDENTITY
var _draw_handoff_poses: Array[Dictionary]
var _fan_enabled: bool = false
var _arch_height: float = DEFAULT_ARCH_HEIGHT
var _max_rotation_degrees: float = DEFAULT_MAX_ROTATION_DEGREES
var _bottom_overflow_allowance: float = DEFAULT_BOTTOM_OVERFLOW_ALLOWANCE
var _spread_index: int = -1
var _spread_strength: float = 0.0
var _spread_scale: float = DEFAULT_EMPHASIS_SCALE
var _snap_extra_lift: float = DEFAULT_EMPHASIS_EXTRA_LIFT
var _spread_tween: Tween
var _active_slot: Control
var _draw_poses: Dictionary = {}
var _lowering: Array[Control]
var _draw_motion: bool = false
var _spread_without_offset: bool = false
var _gliding_emphasis: bool = false
# A slide: child -> where it was on screen (center, rotation, size), and for a
# closing gap its tint, or for a spread ease the neighbour spread it eases into.
# Each card eases from there into its laid-out slot; a closing gap's tint eases to
# white. Hover and drag apply on top of the slide.
var _slide_starts: Dictionary = {}
var _slide_elapsed: float = 0.0
var _slide_seconds: float = CLOSE_SLIDE_SECONDS
# Each child's place at the last layout, without the emphasized card's own lift and
# size: center (local), rotation, size, its neighbour spread and its slide offset.
var _laid_out: Dictionary = {}
# A snapped emphasis change since the last layout; that layout eases the neighbours.
var _spread_ease_pending: bool = false
# Frames drawn when a spread ease began, having already taken that frame's step.
var _spread_first_step_drawn: int = -1

func _ready() -> void:
	clip_contents = false
	set_process(false)
	child_exiting_tree.connect(_on_child_exiting_tree)

## Where each child is on screen now, in child order, for a later close slide.
func close_slide_origins() -> Array[Dictionary]:
	var origins: Array[Dictionary]
	var to_global: Transform2D = get_global_transform()
	for child: Control in _layout_children():
		origins.append({"center": to_global * (child.position + child.pivot_offset), "rotation": child.rotation, "size": child.size})
	return origins

## Slide the given children (child -> close_slide_origins() entry plus "tint")
## from there into their slots, easing each tint to white over the same time.
func begin_close_slide(starts: Dictionary, hold: bool = false) -> void:
	_finish_slide(false)
	if starts.is_empty() or not is_inside_tree():
		return
	_slide_starts = starts
	_spread_without_offset = false
	_slide_elapsed = 0.0
	_slide_seconds = CLOSE_SLIDE_SECONDS
	set_process(not hold)
	_apply_layout()

func resume_close_slide() -> void:
	if is_sliding():
		set_process(true)

func finish_close_slide() -> void:
	if _slide_starts.values().any(func(start: Dictionary) -> bool: return start.has("tint")):
		_finish_slide(true)

func is_sliding() -> bool:
	return not _slide_starts.is_empty()

func is_emphasis_moving() -> bool:
	return _draw_motion

func card_index_at_point(viewport_point: Vector2, prefer_highlight: bool = true, ignore_ready_wave: bool = false) -> int:
	var slot: Control = _slot_for_surface(surface_at_point(viewport_point, prefer_highlight, ignore_ready_wave))
	if slot == null:
		return -1
	var index: int = slot.get_index()
	if _laid_out.size() == get_child_count():
		return index
	# The layout counts Control children only, including before its first sort.
	for earlier: int in range(slot.get_index()):
		if not get_child(earlier) is Control:
			index -= 1
	return index

## A press favours the highlighted face and the strip it rose from.
## A replacement-hand recheck can sample the resting face during a ready wave.
func surface_at_point(viewport_point: Vector2, prefer_highlight: bool = true, ignore_ready_wave: bool = false) -> Control:
	var result: Control
	var top_z: int = -RenderingServer.CANVAS_ITEM_Z_MAX
	for child: Node in get_children():
		var slot: Control = child as Control
		if slot == null or not slot.is_visible_in_tree():
			continue
		var scaler: Control = slot.get_node_or_null("CardScaleFrame")
		var card: Control = scaler.get_child(0) as Control if scaler != null and scaler.get_child_count() > 0 else slot
		if card == null or not card.is_visible_in_tree():
			continue
		var use_layout_pose: bool = ignore_ready_wave and scaler != null and card.has_method("hand_layout_z_index")
		var card_z: int = slot.z_index
		if card != slot:
			card_z += scaler.z_index + (card.hand_layout_z_index() if use_layout_pose else card.z_index)
		var watch: Control = card.get_node_or_null("TimeCostBadge")
		var seal: Control = card.get_node_or_null("EmpowerSeal")
		var watch_can_win: bool = watch != null and watch.visible and card_z + watch.z_index >= top_z
		var seal_can_win: bool = seal != null and seal.visible and card_z + seal.z_index >= top_z
		if card_z < top_z and not watch_can_win and not seal_can_win:
			continue
		# Both attachments are in the card's own space. Share the viewport
		# transform across the three painted surfaces.
		var transform: Transform2D = card.hand_layout_transform_with_canvas() if use_layout_pose else card.get_global_transform_with_canvas()
		var local: Vector2 = transform.affine_inverse() * viewport_point
		if card_z >= top_z and Rect2(Vector2.ZERO, card.size).has_point(local):
			result = card
			top_z = card_z
		if watch_can_win and card_z + watch.z_index >= top_z \
			and watch.contains_painted_point(watch.get_transform().affine_inverse() * local):
			result = watch
			top_z = card_z + watch.z_index
		if seal_can_win and card_z + seal.z_index >= top_z \
			and seal.contains_painted_point(seal.get_transform().affine_inverse() * local):
			result = seal
			top_z = card_z + seal.z_index
	# A painted seal, including its shortcut badge, owns its press even over
	# the highlighted face. The highlight still takes priority over other faces.
	if prefer_highlight and (result == null or result.name != &"EmpowerSeal"):
		var highlighted: Control = _highlighted_face_at_point(viewport_point)
		if highlighted != null:
			return highlighted
	return result

func _highlighted_face_at_point(viewport_point: Vector2) -> Control:
	if _active_slot == null or not is_instance_valid(pointer_hover_card):
		return null
	var hover_slot: Control = _slot_for_surface(pointer_hover_card)
	if hover_slot == null or hover_slot != _active_slot or not pointer_hover_card.is_visible_in_tree():
		return null
	var face := Rect2(Vector2.ZERO, pointer_hover_card.size)
	var local: Vector2 = pointer_hover_card.get_global_transform_with_canvas().affine_inverse() * viewport_point
	if face.has_point(local):
		return pointer_hover_card
	var rest_pose: Dictionary = _laid_out.get(hover_slot, {})
	if rest_pose.is_empty():
		return null
	var rest: Transform2D = get_global_transform_with_canvas() * (rest_pose["title_transform"] as Transform2D)
	rest *= (pointer_hover_card.get_parent() as Control).get_transform()
	return pointer_hover_card if face.has_point(rest.affine_inverse() * viewport_point) else null

func _slot_for_surface(surface: Control) -> Control:
	var slot: Node = surface
	while slot != null and slot.get_parent() != self:
		slot = slot.get_parent()
	return slot as Control

## How far a child still has to slide to reach its slot, on screen (zero at rest).
func slide_remaining(child: Control) -> Vector2:
	return get_global_transform().basis_xform((_laid_out.get(child, {}) as Dictionary).get("offset", Vector2.ZERO))

## The resting slot excludes emphasis and any in-progress slide.
func resting_slot_rect(child: Control) -> Rect2:
	var pose: Dictionary = _laid_out.get(child, {})
	if pose.is_empty():
		return Rect2()
	var rect_size: Vector2 = _child_layout_size(child)
	return get_global_transform() * Rect2((pose["resting_center"] as Vector2) - rect_size * 0.5, rect_size)

## A locked hand dims at once; stop easing the tints so they don't dip under it.
func settle_close_tint() -> void:
	for child: Variant in _slide_starts:
		if (_slide_starts[child] as Dictionary).has("tint"):
			_slide_starts[child]["tint"] = Color.WHITE
			if is_instance_valid(child):
				(child as Control).modulate = Color.WHITE

func _process(delta: float) -> void:
	if _draw_motion:
		_draw_motion = false
		for slot: Control in _draw_poses:
			var pose: EmphasisPose = _draw_poses[slot]
			pose.advance(delta)
			_draw_motion = _draw_motion or pose.advancing()
		for index: int in range(_lowering.size() - 1, -1, -1):
			var slot: Control = _lowering[index]
			if not (_draw_poses[slot] as EmphasisPose).advancing():
				_draw_poses.erase(slot)
				_lowering.remove_at(index)
	if _slide_starts.is_empty():
		set_process(_draw_motion)
		_apply_layout()
		if not is_processing():
			motion_finished.emit()
		return
	# A spread ease begun since the last draw already took this frame's step.
	if _spread_first_step_drawn != Engine.get_frames_drawn():
		_slide_elapsed += delta
	_spread_first_step_drawn = -1
	if _slide_elapsed >= _slide_seconds:
		_finish_slide(true)
	else:
		_apply_layout()

func _finish_slide(announce: bool) -> void:
	set_process(_draw_motion)
	_spread_first_step_drawn = -1
	if _slide_starts.is_empty():
		return
	for child: Variant in _slide_starts:
		if is_instance_valid(child) and (_slide_starts[child] as Dictionary).has("tint"):
			(child as Control).modulate = Color.WHITE
	_slide_starts = {}
	_spread_without_offset = false
	_apply_layout()
	if announce:
		slide_finished.emit()
		if not is_processing():
			motion_finished.emit()

func _on_child_exiting_tree(child: Node) -> void:
	_laid_out.erase(child)
	_draw_poses.erase(child)
	_lowering.erase(child)
	if child == _active_slot:
		_active_slot = null
	if _slide_starts.has(child):
		if (_slide_starts[child] as Dictionary).has("tint"):
			(child as Control).modulate = Color.WHITE
		_slide_starts.erase(child)

# The neighbours of a snapped emphasis change ease into their new spread from
# where they are now, over SPREAD_EASE_SECONDS. The emphasized card's own lift and
# size stay immediate. Cards not laid out yet (a rebuilt hand) snap as before.
func _begin_spread_ease(children: Array[Control]) -> void:
	if not spread_ease_enabled or not is_inside_tree() or children.size() != _laid_out.size():
		return
	var moved: bool = false
	for index: int in range(children.size()):
		if not _laid_out.has(children[index]):
			return
		var spread: Vector2 = _neighbour_spread(index, children.size(), _child_layout_size(children[index]))
		var was: Dictionary = _laid_out[children[index]]
		moved = moved or absf(spread.x - (was["snap_spread"] as Vector2).x) > 0.5 \
			or (not _gliding_emphasis and absf(spread.x - (was["spread"] as Vector2).x) > 0.5)
	if not moved:
		return
	var to_global: Transform2D = get_global_transform()
	var starts: Dictionary = {}
	for index: int in range(children.size()):
		var child: Control = children[index]
		var was: Dictionary = _laid_out[child]
		var start: Dictionary = {"draw_center": to_global * (was["center"] as Vector2), "rotation": was["rotation"], "size": was["size"]}
		# A card still brightening after a close keeps brightening from its tint now.
		if (_slide_starts.get(child, {}) as Dictionary).has("tint"):
			start["tint"] = child.modulate
		starts[child] = start
	_slide_starts = starts
	_spread_without_offset = _gliding_emphasis
	# The next drawn frame already shows one step, whether this layout comes before
	# or after this frame's _process: an ease restarted by the next hovered card keeps
	# the cards moving instead of holding them still for a frame.
	_slide_elapsed = get_process_delta_time()
	_spread_first_step_drawn = Engine.get_frames_drawn()
	_slide_seconds = SPREAD_EASE_SECONDS
	set_process(true)

func _neighbour_spread(index: int, total: int, child_size: Vector2) -> Vector2:
	if _spread_index < 0 or _spread_index >= total or index == _spread_index:
		return Vector2.ZERO
	var shift: float = emphasis_side_shift_for_layout(child_size, resting_gap(), _spread_strength, _spread_scale)
	return Vector2(-shift if index < _spread_index else shift, 0.0)

func configure_layout(card_gap: float, fan_enabled: bool, arch_height: float = DEFAULT_ARCH_HEIGHT, max_rotation_degrees: float = DEFAULT_MAX_ROTATION_DEGREES, bottom_overflow_allowance: float = DEFAULT_BOTTOM_OVERFLOW_ALLOWANCE) -> void:
	_fan_adjustment = Vector2.ZERO
	_combat_count = 0
	_layout_reflow_pending = false
	_draw_handoff_poses.clear()
	_configure_layout(card_gap, fan_enabled, arch_height, max_rotation_degrees, bottom_overflow_allowance)

## Keep the container and its minimum size on the screen-centred envelope.
## Every interaction pose uses the same centre and per-card spacing.
func configure_combat_layout(card_gap: float, adjustment: Vector2, count: int, center_x: float) -> void:
	if _combat_count > 0 and spread_ease_enabled and not is_equal_approx(_fight_center_x, center_x):
		_layout_reflow_pending = true
	_combat_count = count
	_fight_center_x = center_x
	_fan_adjustment = adjustment
	_configure_layout(card_gap, true, DEFAULT_ARCH_HEIGHT, DEFAULT_MAX_ROTATION_DEGREES, DEFAULT_BOTTOM_OVERFLOW_ALLOWANCE)

func resting_gap() -> float:
	return _card_gap + _fan_adjustment.y

func receive_draw_handoff(poses: Array[Dictionary]) -> void:
	_draw_handoff_poses = poses

func _configure_layout(card_gap: float, fan_enabled: bool, arch_height: float, max_rotation_degrees: float, bottom_overflow_allowance: float) -> void:
	_card_gap = card_gap
	_fan_enabled = fan_enabled
	_arch_height = arch_height if fan_enabled else 0.0
	_max_rotation_degrees = max_rotation_degrees if fan_enabled else 0.0
	_bottom_overflow_allowance = bottom_overflow_allowance if fan_enabled else 0.0
	update_minimum_size()
	queue_sort()

func refresh_layout() -> void:
	update_minimum_size()
	queue_sort()

func apply_layout_immediately() -> void:
	# Pointer drag ownership changes inside an input event. Apply the already-known
	# fan geometry synchronously so its cancel target cannot retain one stale hover
	# frame while the detached proxy is being mounted.
	_apply_layout()

func set_emphasized_index(
	index: int,
	animated: bool = true,
	emphasis_scale: float = DEFAULT_EMPHASIS_SCALE,
	emphasis_extra_lift: float = DEFAULT_EMPHASIS_EXTRA_LIFT,
	pose_seconds: float = -1.0
) -> void:
	var children: Array[Control] = _layout_children()
	var next_index: int = index if index >= 0 and index < children.size() else -1
	var next_slot: Control = children[next_index] if next_index >= 0 else null
	var duration: float = pose_seconds if pose_seconds >= 0.0 else (EMPHASIS_TRANSITION_SECONDS if animated else 0.0)
	var pose: EmphasisPose = _draw_poses.get(next_slot)
	if not spread_ease_enabled or not is_inside_tree():
		duration = 0.0
	var scale_delta: float = maxf(1.0, emphasis_scale) - 1.0
	var lift: float = maxf(0.0, emphasis_extra_lift)
	var target := Vector3(1.0, scale_delta, lift)
	# A retained refresh can restate the hover while its visual pose is moving.
	var retarget: bool = not spread_ease_enabled or next_slot != _active_slot or (pose != null and pose.target != target) or pose_seconds >= 0.0
	if retarget:
		_gliding_emphasis = duration > 0.0
		_set_draw_emphasis(next_slot, target, duration)
	_set_snap_spread(next_index, animated, 1.0 + scale_delta, lift)
	if retarget or _spread_ease_pending:
		queue_sort()


func inherit_drag_proxy_scale(slot: Control, scale_delta: float) -> void:
	var pose: EmphasisPose = _draw_poses.get(slot)
	if pose == null:
		pose = EmphasisPose.new()
		_draw_poses[slot] = pose
	pose.value.y = scale_delta


func _set_draw_emphasis(slot: Control, target: Vector3, duration: float) -> void:
	if duration == 0.0:
		_draw_poses.clear()
		_lowering.clear()
		_draw_motion = false
	elif slot != _active_slot and _active_slot != null and _draw_poses.has(_active_slot):
		var previous: EmphasisPose = _draw_poses[_active_slot]
		if previous.value != Vector3.ZERO or previous.spread != Vector2.ZERO:
			previous.retarget(Vector3.ZERO, duration)
			_lowering.append(_active_slot)
			_draw_motion = true
		else:
			_draw_poses.erase(_active_slot)
	_active_slot = slot
	if slot != null:
		_lowering.erase(slot)
		var pose: EmphasisPose = _draw_poses.get(slot)
		if pose == null:
			pose = EmphasisPose.new()
			_draw_poses[slot] = pose
		pose.retarget(target, duration)
		_draw_motion = _draw_motion or pose.advancing()
	if _draw_motion:
		set_process(true)


# Snapped poses still use the single-card neighbour spread. During a close
# slide, a hand-off can also retarget the ongoing size, tilt and tint ease.
func _set_snap_spread(next_index: int, animated: bool, emphasis_scale: float, emphasis_extra_lift: float) -> void:
	if not _gliding_emphasis or is_sliding():
		var spread_changes: bool = next_index != _spread_emphasized_index() or (next_index >= 0 and not is_equal_approx(emphasis_scale, _spread_scale))
		if spread_changes and (not animated or (next_index >= 0 and _spread_strength > 0.001)):
			_spread_ease_pending = true
	_spread_scale = emphasis_scale
	_snap_extra_lift = emphasis_extra_lift
	if _spread_tween != null:
		_spread_tween.kill()
		_spread_tween = null
	if next_index >= 0:
		var changed_index: bool = next_index != _spread_index
		_spread_index = next_index
		if not animated or not is_inside_tree():
			_set_emphasis_strength(1.0)
			return
		if changed_index and _spread_strength <= 0.001:
			_spread_strength = 0.0
		_tween_emphasis_to(1.0)
		return
	if _spread_index < 0:
		_set_emphasis_strength(0.0)
		return
	if not animated or not is_inside_tree():
		_spread_index = -1
		_set_emphasis_strength(0.0)
		return
	_tween_emphasis_to(0.0, true)


func _spread_emphasized_index() -> int:
	return _spread_index if _spread_strength > 0.001 else -1


func emphasized_index() -> int:
	return _active_slot.get_index() if _active_slot != null else -1


func emphasis_strength() -> float:
	var pose: EmphasisPose = _draw_poses.get(_active_slot)
	return pose.value.x if pose != null else 0.0


func _tween_emphasis_to(target: float, clear_index_after: bool = false) -> void:
	var start: float = _spread_strength
	if is_equal_approx(start, target):
		_set_emphasis_strength(target)
		if clear_index_after:
			_spread_index = -1
		return
	_spread_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_spread_tween.tween_method(_set_emphasis_strength, start, target, EMPHASIS_TRANSITION_SECONDS)
	if clear_index_after:
		_spread_tween.tween_callback(_finish_emphasis_clear)

func _set_emphasis_strength(value: float) -> void:
	_spread_strength = clampf(value, 0.0, 1.0)
	if not _gliding_emphasis:
		queue_sort()

func _finish_emphasis_clear() -> void:
	_spread_strength = 0.0
	_spread_index = -1
	_spread_tween = null
	if not _gliding_emphasis:
		queue_sort()

func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	_apply_layout()

func _apply_layout() -> void:
	var children: Array[Control] = _layout_children()
	var center_offset: float = _layout_center_offset(children)
	var has_draw_handoff: bool = spread_ease_enabled and (_layout_reflow_pending or not _fan_adjustment.is_zero_approx()) \
		and not _draw_handoff_poses.is_empty() and _draw_handoff_poses.size() == children.size()
	if has_draw_handoff or _layout_reflow_pending:
		if not is_sliding() or has_draw_handoff:
			_begin_layout_reflow(children, has_draw_handoff, center_offset)
		_spread_ease_pending = false
	_draw_handoff_poses.clear()
	_layout_reflow_pending = false
	if _spread_ease_pending:
		_spread_ease_pending = false
		_begin_spread_ease(children)
	# Ease-out cubic: how much of each card's slide is still to go.
	var slide_left: float = pow(1.0 - clampf(_slide_elapsed / _slide_seconds, 0.0, 1.0), 3.0) if is_sliding() else 0.0
	# Starts are screen positions, so a card holds its place while this box re-centres.
	var from_global: Transform2D = get_global_transform().affine_inverse() if slide_left > 0.0 else Transform2D.IDENTITY
	_laid_out.clear()
	var gap: float = resting_gap()
	var total: int = children.size()
	# Prefix sum of side shifts. Each slot is pushed away from every raised
	# card, with its own contribution omitted.
	var remaining_spread: float = 0.0
	var passed_spread: float = 0.0
	if _gliding_emphasis:
		for slot: Control in _draw_poses:
			var pose: EmphasisPose = _draw_poses[slot]
			pose.layout_spread = _pose_spread(slot, pose.spread, gap)
			remaining_spread += pose.layout_spread
	for order: int in range(_lowering.size()):
		(_draw_poses[_lowering[order]] as EmphasisPose).lower_order = order
	for index: int in range(total):
		var child: Control = children[index]
		var child_size: Vector2 = _child_layout_size(child)
		var rect: Rect2 = card_rect_for_layout(index, total, child_size, _card_gap, _fan_enabled, _arch_height)
		var horizontal_offset: float = _slot_horizontal_offset(index, total, center_offset)
		var resting_center: Vector2 = rect.get_center() + Vector2(horizontal_offset, 0.0)
		var resting_rotation: float = card_rotation_for_layout(index, total, _fan_enabled, _max_rotation_degrees)
		var snap_spread: Vector2 = _neighbour_spread(index, total, child_size) if not _gliding_emphasis or is_sliding() else Vector2.ZERO
		var start: Dictionary = _slide_starts.get(child, {}) if slide_left > 0.0 else {}
		var size_ratio: float = 1.0
		var rotation_offset: float = 0.0
		if not start.is_empty():
			var start_size: Vector2 = start["size"]
			if start_size.x > 0.0 and child_size.x > 0.0:
				size_ratio = lerpf(1.0, start_size.x / child_size.x, slide_left)
			rotation_offset = (float(start["rotation"]) - resting_rotation) * slide_left
			if start.has("tint"):
				child.modulate = (start["tint"] as Color).lerp(Color.WHITE, 1.0 - slide_left)
		var pivot: Vector2 = rect.size * 0.5
		var pose: EmphasisPose = _draw_poses.get(child)
		var strength: Vector3 = pose.value if pose != null else Vector3.ZERO
		var spread: Vector2 = snap_spread
		var offset := Vector2.ZERO
		if _gliding_emphasis:
			var own_spread: float = pose.layout_spread if pose != null else 0.0
			remaining_spread -= own_spread
			spread = Vector2(passed_spread - remaining_spread, 0.0)
			passed_spread += own_spread
		if not _spread_without_offset and not start.is_empty():
			var start_center: Vector2 = start.get("draw_center", start.get("center", Vector2.ZERO))
			var end_spread: Vector2 = spread if start.has("draw_center") else start.get("spread", Vector2.ZERO)
			offset = (from_global * start_center - resting_center - end_spread) * slide_left
		var center: Vector2 = resting_center + spread + offset
		var lift: float = pivot.y * strength.y + strength.z
		var draw_scale: float = 1.0 + strength.y
		var draw_rotation: float = lerpf(resting_rotation, 0.0, strength.x) + rotation_offset
		if not spread_ease_enabled:
			# Keep the snap path's arithmetic and order of operations as before.
			var snap_strength: float = _spread_strength if index == _spread_index else 0.0
			draw_scale = 1.0 + (_spread_scale - 1.0) * snap_strength
			lift = pivot.y * (draw_scale - 1.0) + _snap_extra_lift * snap_strength
			draw_rotation = lerpf(resting_rotation, 0.0, snap_strength) + rotation_offset
		rect.position += spread - Vector2(0.0, lift)
		rect.position.x += horizontal_offset
		rect.position += offset
		var title_transform := Transform2D(resting_rotation, resting_center)
		title_transform = title_transform.translated_local(-child_size * 0.5)
		_laid_out[child] = {"center": center, "resting_center": resting_center, "rotation": resting_rotation + rotation_offset, "size": child_size * size_ratio, "spread": spread, "offset": offset, "title_transform": title_transform,
			"snap_spread": snap_spread}
		# Container fitting resets rotation and scale. Retain those transforms
		# on the common path where a slot already has its exact layout size.
		if child.size != rect.size:
			fit_child_in_rect(child, rect)
		else:
			child.position = rect.position
		child.pivot_offset = pivot
		child.scale = Vector2.ONE * size_ratio * draw_scale
		child.rotation = draw_rotation
		if child == _active_slot:
			child.z_index = EMPHASIS_Z_INDEX_BONUS + total
		elif pose != null and pose.lower_order >= 0 and strength.x > 0.0:
			child.z_index = EMPHASIS_Z_INDEX_BONUS + pose.lower_order
		else:
			child.z_index = card_z_index_for_layout(index, total)
	_update_title_occluders(children)
	_last_layout_transform = get_global_transform()
	layout_applied.emit()

func _pose_spread(slot: Control, spread: Vector2, gap: float) -> float:
	if spread.x == 0.0:
		return 0.0
	return emphasis_side_shift_for_layout(_child_layout_size(slot), gap, spread.x, 1.0 + spread.y / spread.x)

func _layout_center_offset(children: Array[Control]) -> float:
	if is_zero_approx(_fan_adjustment.x) or children.is_empty():
		return _fan_adjustment.x
	# Anchor shifted slots in canvas space despite the container's pixel rounding.
	var envelope: Vector2 = content_size_for_layout(children.size(), _child_layout_size(children[0]), _card_gap, _fan_enabled, _arch_height, _bottom_overflow_allowance)
	var transform: Transform2D = get_global_transform()
	return (_fight_center_x - transform.origin.x) / transform.x.x - envelope.x * 0.5

func _slot_horizontal_offset(index: int, count: int, center_offset: float) -> float:
	return center_offset + _fan_adjustment.y * (float(index) - float(count - 1) * 0.5)

func _begin_layout_reflow(children: Array[Control], from_draw: bool, center_offset: float) -> void:
	var transform: Transform2D = get_global_transform()
	if from_draw:
		settle_close_tint()
		_slide_starts.clear()
		set_process(_draw_motion)
	_spread_without_offset = false
	for index: int in range(children.size()):
		var child: Control = children[index]
		var previous: Dictionary = _laid_out.get(child, {})
		if from_draw:
			var card_size: Vector2 = _child_layout_size(child)
			var rotation: float = card_rotation_for_layout(index, children.size(), _fan_enabled, _max_rotation_degrees)
			var center: Vector2 = card_rect_for_layout(index, children.size(), card_size, _card_gap, _fan_enabled, _arch_height).get_center()
			center.x += _slot_horizontal_offset(index, children.size(), center_offset)
			var pose: Dictionary = _draw_handoff_poses[index]
			var pose_size: Vector2 = (pose["size"] as Vector2) / transform.get_scale().abs()
			# Ignore the same subpixel differences allowed when fitting the columns.
			if (transform * center).distance_to(pose["center"]) <= CONTAINER_SNAP_ALLOWANCE \
				and card_size.distance_to(pose_size) <= CONTAINER_SNAP_ALLOWANCE \
				and is_equal_approx(rotation + transform.get_rotation(), float(pose["rotation"])):
				continue
			_slide_starts[child] = {"center": pose["center"], "rotation": float(pose["rotation"]) - transform.get_rotation(), "size": pose_size}
		elif not previous.is_empty():
			_slide_starts[child] = {"draw_center": _last_layout_transform * (previous["center"] as Vector2), "rotation": previous["rotation"], "size": previous["size"]}
	if is_sliding():
		_slide_elapsed = 0.0
		_slide_seconds = SPREAD_EASE_SECONDS
		set_process(true)

func _update_title_occluders(children: Array[Control]) -> void:
	for index: int in range(children.size()):
		var slot: Control = children[index]
		var card: Control = _title_card(slot)
		if card == null: continue
		var left_edge: float = INF
		if index + 1 < children.size():
			var next_slot: Control = children[index + 1]
			var next: Control = _title_card(next_slot)
			var badge: Control = next.get_node_or_null("TimeCostBadge") as Control if next != null else null
			if badge != null and badge.visible and card_z_index_for_layout(index + 1, children.size()) > card_z_index_for_layout(index, children.size()):
				var to_card: Transform2D = _title_rest_transform(slot, card).affine_inverse() * _title_rest_transform(next_slot, badge)
				left_edge = (to_card * Rect2(Vector2.ZERO, badge.size)).position.x
		card.call("set_title_occluder", left_edge)

func _title_rest_transform(slot: Control, node: Control) -> Transform2D:
	var local := Transform2D.IDENTITY
	while node != slot:
		local = node.get_transform() * local
		node = node.get_parent() as Control
	return (_laid_out[slot]["title_transform"] as Transform2D) * local

func _title_card(node: Control) -> Control:
	if node.has_method("set_title_occluder"): return node
	for child: Node in node.get_children():
		if child is Control:
			var card: Control = _title_card(child)
			if card != null: return card
	return null

func _get_minimum_size() -> Vector2:
	var children: Array[Control] = _layout_children()
	if children.is_empty():
		return Vector2.ZERO
	var bounds := Rect2(card_rect_for_layout(0, children.size(), _child_layout_size(children[0]), _card_gap, _fan_enabled, _arch_height))
	var max_child_height: float = bounds.size.y
	for index: int in range(1, children.size()):
		var child: Control = children[index]
		var child_size: Vector2 = _child_layout_size(child)
		max_child_height = maxf(max_child_height, child_size.y)
		bounds = bounds.merge(card_rect_for_layout(index, children.size(), child_size, _card_gap, _fan_enabled, _arch_height))
	if _fan_enabled and children.size() > 1:
		bounds.size.x += DEFAULT_HORIZONTAL_OVERFLOW_ALLOWANCE
	bounds.size.y = maxf(max_child_height, bounds.size.y - bottom_overflow_allowance_for_layout(children.size(), _fan_enabled, _arch_height, _bottom_overflow_allowance))
	return bounds.size

func _layout_children() -> Array[Control]:
	var controls: Array[Control]
	for child: Node in get_children():
		if child is Control:
			controls.append(child as Control)
	return controls

func _child_layout_size(child: Control) -> Vector2:
	var layout_size: Vector2 = child.custom_minimum_size
	if layout_size.x <= 0.0:
		layout_size.x = child.size.x
	if layout_size.y <= 0.0:
		layout_size.y = child.size.y
	return layout_size

static func content_size_for_layout(total: int, card_size: Vector2, card_gap: float, fan_enabled: bool, arch_height: float = DEFAULT_ARCH_HEIGHT, bottom_overflow_allowance: float = DEFAULT_BOTTOM_OVERFLOW_ALLOWANCE) -> Vector2:
	if total <= 0:
		return Vector2.ZERO
	var width: float = card_size.x + maxf(0.0, float(total - 1)) * (card_size.x + card_gap)
	if fan_enabled and total > 1:
		width += DEFAULT_HORIZONTAL_OVERFLOW_ALLOWANCE
	var full_height: float = card_size.y + (arch_height if fan_enabled and total > 1 else 0.0)
	var height: float = maxf(card_size.y, full_height - bottom_overflow_allowance_for_layout(total, fan_enabled, arch_height, bottom_overflow_allowance))
	return Vector2(width, height)

## Resting geometry only: no hover, emphasis, drag or close-slide transforms.
static func resting_vertical_bounds(total: int, card_size: Vector2, watch_overhang: float) -> Vector2:
	var extent := Vector2(INF, -INF)
	for index: int in range(total):
		var rotation: float = card_rotation_for_layout(index, total, true)
		var centered := Rect2(-card_size * 0.5 - Vector2(0.0, watch_overhang), card_size + Vector2(0.0, watch_overhang))
		var bounds: Rect2 = Transform2D(rotation, Vector2.ZERO) * centered
		var center_y: float = card_size.y * 0.5 + fan_offset_y_for_layout(index, total, true)
		extent.x = minf(extent.x, center_y + bounds.position.y)
		extent.y = maxf(extent.y, center_y + bounds.end.y)
	return extent

static func card_rect_for_layout(index: int, total: int, card_size: Vector2, card_gap: float, fan_enabled: bool, arch_height: float = DEFAULT_ARCH_HEIGHT) -> Rect2:
	if total <= 0:
		return Rect2(Vector2.ZERO, card_size)
	var stride: float = card_size.x + card_gap
	var horizontal_inset: float = DEFAULT_HORIZONTAL_OVERFLOW_ALLOWANCE * 0.5 if fan_enabled and total > 1 else 0.0
	var x: float = horizontal_inset + maxf(0.0, float(index) * stride)
	var y: float = fan_offset_y_for_layout(index, total, fan_enabled, arch_height)
	return Rect2(Vector2(x, y), card_size)

static func emphasized_card_rect_for_layout(
	index: int,
	total: int,
	card_size: Vector2,
	card_gap: float,
	fan_enabled: bool,
	emphasized_index: int,
	emphasis_strength: float,
	arch_height: float = DEFAULT_ARCH_HEIGHT,
	emphasis_scale: float = DEFAULT_EMPHASIS_SCALE,
	emphasis_extra_lift: float = DEFAULT_EMPHASIS_EXTRA_LIFT,
	emphasis_gap: float = INF
) -> Rect2:
	var rect: Rect2 = card_rect_for_layout(index, total, card_size, card_gap, fan_enabled, arch_height)
	if emphasized_index < 0 or emphasized_index >= total or emphasis_strength <= 0.0:
		return rect
	var strength: float = clampf(emphasis_strength, 0.0, 1.0)
	var side_shift: float = emphasis_side_shift_for_layout(card_size, emphasis_gap if is_finite(emphasis_gap) else card_gap, strength, emphasis_scale)
	if index < emphasized_index:
		rect.position.x -= side_shift
	elif index > emphasized_index:
		rect.position.x += side_shift
	else:
		var focused_scale: float = lerpf(1.0, emphasis_scale, strength)
		rect.position.y -= (
			card_size.y * (focused_scale - 1.0) * 0.5
			+ emphasis_extra_lift * strength
		)
	return rect

static func overlap_gap_for_card_width(
	card_width: float,
	overlap_ratio: float = DEFAULT_CARD_OVERLAP_RATIO
) -> float:
	return -maxf(0.0, card_width) * clampf(overlap_ratio, 0.0, 0.90)

static func overlap_ratio_for_hand_size(total: int) -> float:
	var extra_cards: int = maxi(0, total - DENSE_OVERLAP_START_COUNT)
	return minf(
		MAX_CARD_OVERLAP_RATIO,
		DEFAULT_CARD_OVERLAP_RATIO + float(extra_cards) * DENSE_OVERLAP_RATIO_STEP
	)

static func emphasis_side_shift_for_layout(
	card_size: Vector2,
	card_gap: float,
	emphasis_strength: float,
	emphasis_scale: float = DEFAULT_EMPHASIS_SCALE
) -> float:
	var final_half_expansion: float = maxf(0.0, card_size.x * (emphasis_scale - 1.0) * 0.5)
	var existing_overlap: float = maxf(0.0, -card_gap)
	var final_shift: float = maxf(
		0.0,
		existing_overlap + final_half_expansion - DEFAULT_EMPHASIS_REMAINING_OVERLAP
	)
	return minf(DEFAULT_EMPHASIS_MAX_SIDE_SHIFT, final_shift) * clampf(emphasis_strength, 0.0, 1.0)

static func card_gap_for_available_width(
	total: int,
	card_size: Vector2,
	preferred_gap: float,
	available_width: float,
	emphasis_reserve: float = DEFAULT_EMPHASIS_MAX_SIDE_SHIFT * 2.0
) -> float:
	if total <= 1 or available_width <= 0.0:
		return preferred_gap
	var reserved_width: float = maxf(0.0, emphasis_reserve) + DEFAULT_HORIZONTAL_OVERFLOW_ALLOWANCE
	var fitted_stride: float = (
		available_width - reserved_width - card_size.x
	) / float(total - 1)
	var fitted_gap: float = fitted_stride - card_size.x
	var minimum_gap: float = -card_size.x + minf(DEFAULT_MIN_EXPOSED_CARD_WIDTH, card_size.x)
	return clampf(minf(preferred_gap, fitted_gap), minimum_gap, preferred_gap)

static func card_scale_for_emphasized_layout(
	index: int,
	emphasized_index: int,
	emphasis_strength: float,
	emphasis_scale: float = DEFAULT_EMPHASIS_SCALE
) -> float:
	if index != emphasized_index:
		return 1.0
	return lerpf(1.0, emphasis_scale, clampf(emphasis_strength, 0.0, 1.0))

static func fan_offset_y_for_layout(index: int, total: int, fan_enabled: bool, arch_height: float = DEFAULT_ARCH_HEIGHT) -> float:
	if not fan_enabled or total <= 1:
		return 0.0
	var center: float = float(total - 1) * 0.5
	var normalized: float = absf(float(index) - center) / maxf(1.0, center)
	return pow(normalized, 1.35) * arch_height

static func card_rotation_for_layout(index: int, total: int, fan_enabled: bool, max_rotation_degrees: float = DEFAULT_MAX_ROTATION_DEGREES) -> float:
	if not fan_enabled or total <= 1:
		return 0.0
	var center: float = float(total - 1) * 0.5
	var normalized: float = (float(index) - center) / maxf(1.0, center)
	return deg_to_rad(normalized * max_rotation_degrees)

static func card_rotation_for_emphasized_layout(
	index: int,
	total: int,
	fan_enabled: bool,
	emphasized_index: int,
	emphasis_strength: float,
	max_rotation_degrees: float = DEFAULT_MAX_ROTATION_DEGREES
) -> float:
	var rotation: float = card_rotation_for_layout(index, total, fan_enabled, max_rotation_degrees)
	if index != emphasized_index:
		return rotation
	return lerpf(rotation, 0.0, clampf(emphasis_strength, 0.0, 1.0))

static func card_z_index_for_layout(index: int, total: int) -> int:
	if total <= 1:
		return 0
	return index

static func card_z_index_for_emphasized_layout(
	index: int,
	total: int,
	emphasized_index: int,
	emphasis_strength: float
) -> int:
	if index == emphasized_index and emphasis_strength > 0.001:
		return maxi(EMPHASIS_Z_INDEX_BONUS, total + EMPHASIS_Z_INDEX_BONUS)
	return card_z_index_for_layout(index, total)

static func bottom_overflow_allowance_for_layout(total: int, fan_enabled: bool, arch_height: float = DEFAULT_ARCH_HEIGHT, bottom_overflow_allowance: float = DEFAULT_BOTTOM_OVERFLOW_ALLOWANCE) -> float:
	if not fan_enabled or total <= 1:
		return 0.0
	return clampf(bottom_overflow_allowance, 0.0, arch_height)
