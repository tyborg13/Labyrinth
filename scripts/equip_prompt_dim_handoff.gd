extends Node
## Keeps the selection scrim alive until the equip prompt can take it over.
## A source's own delivery finishes before the one-second gate window begins.

const Clock = preload("res://scripts/presentation_clock.gd")
const CONTENT_FADE_SECONDS: float = 0.15
const MAX_HANDOFF_USEC: int = 1000000

var _host: Control
var _source: String = ""
var _content: Dictionary = {}
var _victory_dim: ColorRect
var _started_usec: int
var _closed_usec: int = -1
var _delivery_finished: bool
var _holding_selection: bool
var _fade_content: bool

func _ready() -> void:
	set_process(false)

func holds_selection() -> bool:
	return _holding_selection

func active() -> bool:
	return not _source.is_empty()

func begin_selection(host: Control, source: String, fade_content: bool = true) -> void:
	if active() or not _eligible(host) or host._equip_prompt_queue.peek(host._run_state).is_empty():
		return
	var backdrop: ColorRect = host._relic_choice_backdrop
	if not is_instance_valid(backdrop) or not backdrop.is_visible_in_tree():
		return
	_hold(host, source)
	_holding_selection = true
	_fade_content = source == "reward" and fade_content
	for child: Control in [host._relic_choice_banner, host._relic_choice_title,
		host._relic_choice_title_effect, host._relic_choice_host]:
		if not is_instance_valid(child) or not child.visible:
			continue
		_content[child] = [child.modulate, child.mouse_behavior_recursive, child.focus_behavior_recursive]
		child.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		child.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		if source == "treasure":
			child.hide()
	if host._card_focus_tooltip_stack != null:
		host._card_focus_tooltip_stack.hide_stack(true)

func begin_victory(host: Control, overlay: Control) -> void:
	if active() or not _eligible(host) or host._equip_prompt_queue.peek(host._run_state).is_empty():
		return
	# The current VICTORY label has no scrim. A victory surface can hand off
	# only a backdrop it actually draws before the label leaves.
	for child: Node in overlay.get_children():
		if not child is ColorRect or not child.is_visible_in_tree() or child.color.a <= 0.0:
			continue
		_victory_dim = _copy_in_draw_order(child)
		_hold(host, "victory")
		_delivery_finished = true
		_closed_usec = _started_usec
		return

func take_backdrop() -> ColorRect:
	if _holding_selection:
		return _copy_in_draw_order(_host._relic_choice_backdrop)
	var backdrop: ColorRect = _victory_dim
	_victory_dim = null
	return backdrop

func _copy_in_draw_order(source: ColorRect) -> ColorRect:
	# Keep the covered region at the old draw position when its overlay hides.
	var overlay: Control = source.get_parent()
	var parent: Control = overlay.get_parent()
	var bounds: Rect2 = parent.get_global_transform_with_canvas().affine_inverse() \
		* source.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, source.size)
	var backdrop: ColorRect = source.duplicate(0) as ColorRect
	backdrop.name = "EquipPromptSourceBackdrop"
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if source.z_as_relative:
		backdrop.z_index += overlay.z_index
		backdrop.z_as_relative = overlay.z_as_relative
	parent.add_child(backdrop)
	parent.move_child(backdrop, overlay.get_index())
	backdrop.set_anchors_preset(Control.PRESET_TOP_LEFT)
	backdrop.position = bounds.position
	backdrop.size = bounds.size
	return backdrop

func _hold(host: Control, source: String) -> void:
	_host = host
	_source = source
	_started_usec = Clock.ticks_usec(false)
	_closed_usec = -1
	_delivery_finished = false
	set_process(true)

func finish_selection() -> void:
	_delivery_finished = true
	if active():
		_advance(Clock.ticks_usec(false))

func _eligible(host: Control) -> bool:
	return str(host._run_state.get("mode", "")) == "room" \
		and host._equip_prompt_queue.has_pending() and host._run_engine.can_change_equipment(host._run_state)

func _process(_delta: float) -> void:
	_advance(Clock.ticks_usec(false))

func _advance(now: int) -> void:
	if not _eligible(_host) or _host._leaving_tree or _host._controller_modal_visible() \
		or _host._visible_control(_host._dialogue_overlay) or is_instance_valid(_host._section_transition) \
		or _host._visible_control(_host._scavenger_shop_view):
		cancel()
		return
	var content_closed: bool = true
	if _holding_selection and _fade_content:
		var fade: float = clampf(float(now - _started_usec) / (CONTENT_FADE_SECONDS * 1000000.0), 0.0, 1.0)
		for child: Control in _content:
			child.modulate.a = (_content[child][0] as Color).a * (1.0 - fade)
		content_closed = fade >= 1.0
	if not _delivery_finished or not content_closed:
		return
	if _closed_usec < 0:
		_closed_usec = now
	if now - _closed_usec >= MAX_HANDOFF_USEC:
		cancel()
	elif _host._equip_prompt_queue.try_open(_host, false, null, _source):
		cancel()

func cancel() -> void:
	if not active():
		return
	set_process(false)
	_source = ""
	if _holding_selection:
		_holding_selection = false
		_host._clear_relic_choice_overlay()
		for child: Control in _content:
			var resting: Array = _content[child]
			child.modulate = resting[0]
			child.mouse_behavior_recursive = resting[1]
			child.focus_behavior_recursive = resting[2]
	_content.clear()
	if is_instance_valid(_victory_dim):
		_victory_dim.hide()
		_victory_dim.queue_free()
		_victory_dim = null
