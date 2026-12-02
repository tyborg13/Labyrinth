extends Control
class_name SkillTreeView

signal skill_focused(skill_id: String)
signal learn_requested(skill_id: String)
signal learn_presentation_finished
signal reset_requested
signal reset_confirmed
signal reset_kept
signal confirmation_changed(open: bool)
signal reset_count_changed(points: int, shards: int, shard_glow: float)

const Skills = preload("res://scripts/skill_tree_library.gd")
const Sigil = preload("res://scripts/skill_tree_sigil.gd")
const Plate = preload("res://scripts/skill_tree_plate.gd")
const BODY_SIZE := Vector2(1428, 702)
const SIGIL_WIDTH := 782.0
const PLATE_WIDTH := 626.0
const GAP := 20
const BODY_CENTER_OFFSET := -2.0
const BODY_BOTTOM_INSET := 2.0
const LEARN_TIME := 0.35
const LEARN_FADE := 0.15
const RESET_TIME := 0.8
const RESET_FADE := 0.2
const TIER_DELAY := {"mastery": 0.0, "twist": 0.08, "dial": 0.16, "edge": 0.24}
const DRAIN_TIME := 0.25
const POINTS_START := 0.45
const POINTS_END := 0.75
const SHARD_SPEND := 0.1
const SHARD_BRIGHTEN := 0.2
const FLARE_START := 0.55
const FLARE_END := 0.75
const DIRECTIONS := {
	"left": Vector2.LEFT, "up": Vector2.UP, "right": Vector2.RIGHT, "down": Vector2.DOWN,
}

var sigil := Sigil.new()
var plate := Plate.new()
var _body := HBoxContainer.new()
var _options: Dictionary = {}
var _paths: Dictionary = {null: "Centre"}
var _status: Dictionary = {}
var _last_socket: String = ""
var _shown: String = ""
var _pinned: String = ""
var _tab: Control
var _plate_press_cards: Dictionary[Button, String] = {}
var _confirming: bool = false
var _notice_seen: bool = false
var _motion: String = ""
var _motion_time := 0.0
var _motion_elapsed := 0.0
var _motion_ranks: Dictionary = {}
var _motion_id := ""
var _points_before_learn: int

func _ready() -> void:
	sigil.name = "SkillSigil"
	plate.name = "SkillPlate"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_constant_override("separation", GAP)
	add_child(_body)
	_body.add_child(sigil)
	_body.add_child(plate)
	for column: Control in [sigil, plate]:
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sigil.size_flags_stretch_ratio = SIGIL_WIDTH
	plate.size_flags_stretch_ratio = PLATE_WIDTH
	sigil.socket_hovered.connect(_on_hover)
	sigil.socket_exited.connect(_on_hover_exit)
	sigil.socket_focused.connect(_on_socket_focus)
	sigil.socket_pressed.connect(_pin_socket)
	for action: Button in [plate.learn, plate.reset, plate.keep, plate.confirm]:
		action.button_down.connect(_record_plate_press.bind(action))
		action.button_up.connect(_clear_plate_press.bind(action))
		action.pressed.connect(_activate_plate_action.bind(action))
	for path: Dictionary in Skills.paths():
		_paths[path["id"]] = path["name"]
	resized.connect(_fit)
	_fit()
	set_process(false)
	_refresh()

func _fit() -> void:
	_body.size = size.min(BODY_SIZE)
	_body.position = Vector2(maxf(0.0, (size.x - _body.size.x) * 0.5 + BODY_CENTER_OFFSET), maxf(0.0, size.y - _body.size.y - BODY_BOTTOM_INSET))

func configure(options: Dictionary) -> void:
	_options = options
	if is_node_ready(): _refresh()

func begin_visit(clear_notice_history: bool = true) -> void:
	finish_motion(false)
	if clear_notice_history: _notice_seen = false
	_pinned = ""
	_last_socket = default_skill_id()
	_show_card(_last_socket)
	_refresh_sigil()

func end_visit() -> bool:
	var consume: bool = _notice_seen
	_notice_seen = false
	close_confirmation(false)
	finish_motion(false)
	return consume

func mark_notice_shown() -> void:
	if is_visible_in_tree() and plate.migration_notice.is_visible_in_tree():
		_notice_seen = true

func focused_skill_id() -> String:
	return _shown

func default_skill_id() -> String:
	for tier: String in ["edge", "dial", "twist", "mastery"]:
		for id: String in Skills.ordered_ids():
			var kind: String = "edge" if id == Sigil.EDGE else str(Skills.definitions()[id]["kind"])
			if kind == tier and bool(_status.get(id, {}).get("allowed", false)):
				return id
	return Sigil.EDGE

func _refresh() -> void:
	if learn_presentation_pending(): return
	var ranks: Dictionary = _options.get("skill_ranks", {})
	var level: int = _options.get("level", 1)
	for id: String in Skills.ordered_ids():
		_status[id] = Skills.can_learn(ranks, level, id)
	if _last_socket.is_empty(): _last_socket = default_skill_id()
	var focused: String = _options.get("focused_id", "")
	if not focused.is_empty(): _last_socket = focused
	plate.present_progress(level, _options.get("embers", 0), _options.get("level_cost", 0))
	plate.migration_notice.visible = _options.get("migration_notice", false)
	plate.reset_reason.text = _options.get("reset_reason", "")
	plate.reset_reason.visible = not plate.reset_reason.text.is_empty()
	plate.reset.disabled = not _options.get("can_reset", false) or not _motion.is_empty()
	_show_card(focused if not focused.is_empty() else (_shown if not _shown.is_empty() else _last_socket))
	_refresh_sigil()

func _refresh_sigil() -> void:
	var available: Dictionary = {}
	var locked: Dictionary = {}
	for id: String in _status:
		if Skills.is_demo_locked(id): locked[id] = _status[id]["reason"]
		if _status[id]["allowed"] and _options.get("editing_enabled", false) and _motion.is_empty():
			available[id] = true
	var ranks: Dictionary = _options.get("skill_ranks", {}) if _motion.is_empty() else _motion_ranks
	sigil.present(ranks, available, locked, _confirming or is_reset_animating(), _options.get("reduced_motion", false), _pinned)

func _show_card(id: String) -> void:
	_shown = id
	var path: Variant = Skills.definitions()[id]["path"]
	plate.present_card(id, _paths[path], Sigil.skill_color(id), Skills.rank(_options.get("skill_ranks", {}), id), _status[id], _options.get("editing_enabled", false) and not is_reset_animating())
	skill_focused.emit(id)
	_update_focus_links()

func _on_hover(id: String) -> void:
	if not _confirming and _motion.is_empty() and not _plate_button_pressed():
		_show_card(id)

func _on_hover_exit(id: String) -> void:
	if not _confirming and _motion.is_empty() and not _plate_button_pressed() and _shown == id:
		_show_card(_pinned if not _pinned.is_empty() else _last_socket)

func _on_socket_focus(id: String) -> void:
	if not _confirming and _motion.is_empty():
		_last_socket = id
		if id == _shown: _update_focus_links()
		else: _show_card(id)

func _pin_socket(id: String) -> void:
	if _confirming or not _motion.is_empty(): return
	_last_socket = id
	_pinned = id
	sigil.pin(id)
	_show_card(id)
	if not plate.learn.disabled: plate.learn.grab_focus()

func _plate_button_pressed() -> bool:
	for action: Button in [plate.learn, plate.reset, plate.keep, plate.confirm]:
		if action.is_pressed(): return true
	return false

func _record_plate_press(action: Button) -> void:
	_plate_press_cards[action] = _shown

func _clear_plate_press(action: Button) -> void:
	_plate_press_cards.erase(action)

func _activate_plate_action(action: Button) -> void:
	if not action.is_pressed():
		_clear_plate_press(action)
	elif _plate_press_cards.get(action, _shown) != _shown: return
	if not _motion.is_empty() or action.disabled or not action.is_visible_in_tree(): return
	if _confirming:
		if action == plate.keep:
			close_confirmation()
			reset_kept.emit()
		elif action == plate.confirm:
			reset_confirmed.emit()
	elif action == plate.learn:
		learn_requested.emit(_shown)
	elif action == plate.reset:
		reset_requested.emit()

func open_confirmation(points: int, shards: int) -> void:
	if _confirming or not _motion.is_empty() or plate.reset.disabled: return
	_confirming = true
	_refresh_sigil()
	confirmation_changed.emit(true)
	plate.present_confirmation(_options.get("skill_ranks", {}), points, shards)
	_update_focus_links()

func close_confirmation(restore_focus: bool = true) -> void:
	if not _confirming: return
	_confirming = false
	plate.show_rest()
	_refresh_sigil()
	confirmation_changed.emit(false)
	_update_focus_links()
	if restore_focus and not plate.reset.disabled: plate.reset.grab_focus()

func confirmation_open() -> bool:
	return _confirming

func start_learn(id: String, previous: Dictionary) -> void:
	_motion_id = id
	_points_before_learn = _options.get("points", 0)
	_start_motion("learn", previous, LEARN_FADE if _options.get("reduced_motion", false) else LEARN_TIME)

func start_reset(previous: Dictionary) -> void:
	_confirming = false
	_pinned = ""
	confirmation_changed.emit(false)
	_start_motion("reset", previous, RESET_FADE if _options.get("reduced_motion", false) else RESET_TIME)

func _start_motion(kind: String, previous: Dictionary, duration: float) -> void:
	_motion = kind
	_motion_ranks = previous
	_motion_time = duration
	_motion_elapsed = 0.0
	set_process(true)

func learn_presentation_pending() -> bool:
	return _motion == "learn" and _motion_time == LEARN_TIME

func displayed_skill_points(committed: int) -> int:
	return _points_before_learn if learn_presentation_pending() else committed

func is_reset_animating() -> bool:
	return _motion == "reset"

func _process(delta: float) -> void:
	advance_feedback(delta)

func advance_feedback(delta: float) -> void:
	if _motion.is_empty(): return
	_motion_elapsed += delta
	if _motion_elapsed >= _motion_time or is_equal_approx(_motion_elapsed, _motion_time):
		finish_motion()
		return
	if _motion == "learn":
		_draw_learn_feedback()
	else:
		_draw_reset_feedback()

func _draw_learn_feedback() -> void:
	var t: float = _motion_elapsed / _motion_time
	if _options.get("reduced_motion", false):
		sigil.fade_learned_rank(_motion_id, t)
	else:
		var eased: float = 1.0 - pow(1.0 - t, 3.0)
		if _motion_id == Sigil.EDGE:
			sigil.set_motion({}, {}, 1.0 + 0.6 * sin(eased * PI))
		else:
			sigil.set_motion({}, {_motion_id: eased}, 1.0)

func _draw_reset_feedback() -> void:
	var fades: Dictionary = {}
	var travels: Dictionary = {}
	var reduced: bool = _options.get("reduced_motion", false)
	for id: String in _motion_ranks:
		var tier: String = "edge" if id == Sigil.EDGE else str(Skills.definitions()[id]["kind"])
		var t: float = _motion_elapsed / RESET_FADE if reduced else clampf((_motion_elapsed - TIER_DELAY[tier]) / DRAIN_TIME, 0.0, 1.0)
		fades[id] = 1.0 - t
		if not reduced and t > 0.0 and t < 1.0:
			travels[id] = -1.0 + t
	var flare_phase: float = clampf(inverse_lerp(FLARE_START, FLARE_END, _motion_elapsed), 0.0, 1.0)
	sigil.set_motion(fades, travels, 1.0 + 0.6 * sin(flare_phase * PI) if not reduced else 1.0)
	if reduced:
		plate.set_reset_transition(_motion_elapsed / RESET_FADE)
	_update_reset_counts()

func _update_reset_counts() -> void:
	var instant: bool = _options.get("reduced_motion", false)
	var phase: float = clampf(inverse_lerp(POINTS_START, POINTS_END, _motion_elapsed), 0.0, 1.0)
	var points: int = _options.get("points", 0)
	var shards: int = _options.get("moltshards", 0)
	var glow: float = 0.0
	if not instant:
		points = roundi(points * phase)
		if _motion_elapsed < SHARD_SPEND: shards += 1
		else: glow = clampf(1.0 - (_motion_elapsed - SHARD_SPEND) / SHARD_BRIGHTEN, 0.0, 1.0)
	reset_count_changed.emit(points, shards, glow)

func finish_motion(restore_focus: bool = true) -> void:
	if _motion.is_empty(): return
	var reset_finished: bool = is_reset_animating()
	var publish_learn: bool = learn_presentation_pending()
	_motion = ""
	set_process(false)
	sigil.clear_motion()
	if reset_finished:
		plate.show_rest()
		_options["focused_id"] = ""
		_last_socket = default_skill_id()
		_shown = _last_socket
		reset_count_changed.emit(_options.get("points", 0), _options.get("moltshards", 0), 0.0)
		_refresh()
	elif not is_visible_in_tree():
		# Configure will use the committed options on the next visit to Skills.
		return
	elif publish_learn:
		_refresh()
		learn_presentation_finished.emit()
	else:
		# Reduced motion publishes the card and count before the socket fades.
		_refresh_sigil()
		plate.reset.disabled = not _options.get("can_reset", false)
		_update_focus_links()
	if not restore_focus or not is_visible_in_tree(): return
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus != null and not is_ancestor_of(focus): return
	if not reset_finished and not plate.learn.disabled: plate.learn.grab_focus()
	else: grab_tree_focus()

func initialize_feedback() -> void:
	advance_feedback(0.0)

func grab_tree_focus() -> void:
	if _confirming: plate.keep.grab_focus()
	elif _motion.is_empty() and is_visible_in_tree(): sigil.sockets[_last_socket].grab_focus()

func set_external_focus_targets(tab: Control) -> void:
	_tab = tab
	_update_focus_links()

func clear_external_focus_targets() -> void:
	_tab = null

func direction_target(id: String, direction: String) -> Control:
	var next_id: String = sigil.nearest(id, DIRECTIONS[direction])
	if not next_id.is_empty(): return sigil.sockets[next_id]
	if direction == "right":
		if not plate.learn.disabled: return plate.learn
		if not plate.reset.disabled: return plate.reset
	elif direction == "up" and is_instance_valid(_tab) and _tab.is_inside_tree():
		return _tab
	# Explicit self link keeps Godot from guessing outside the 45° cone.
	return sigil.sockets[id]

func _update_focus_links() -> void:
	if not is_inside_tree() or _last_socket.is_empty(): return
	if _confirming:
		_link_confirmation()
		return
	var last: Control = sigil.sockets[_last_socket]
	var tab: Control = _tab if is_instance_valid(_tab) and _tab.is_inside_tree() else null
	var cycle: Array[Control]
	cycle.append(last)
	if not plate.learn.disabled: cycle.append(plate.learn)
	if not plate.reset.disabled: cycle.append(plate.reset)
	if tab != null: cycle.append(tab)
	for index: int in cycle.size():
		var current: Control = cycle[index]
		current.focus_next = current.get_path_to(cycle[(index + 1) % cycle.size()])
		current.focus_previous = current.get_path_to(cycle[posmod(index - 1, cycle.size())])
	for id: String in sigil.sockets:
		var socket: Control = sigil.sockets[id]
		for direction: String in DIRECTIONS:
			_link(socket, direction, direction_target(id, direction))
		socket.focus_next = socket.get_path_to(cycle[1] if cycle.size() > 1 else socket)
		socket.focus_previous = socket.get_path_to(cycle[-1] if cycle.size() > 1 else socket)
	_link(plate.learn, "left", last)
	_link(plate.reset, "left", last)
	_link(plate.learn, "down", plate.reset if not plate.reset.disabled else plate.learn)
	_link(plate.learn, "up", tab if tab != null else plate.learn)
	_link(plate.reset, "up", plate.learn if not plate.learn.disabled else (tab if tab != null else plate.reset))
	if tab != null: _link(tab, "down", last)

func _link_confirmation() -> void:
	for button: Control in [plate.keep, plate.confirm]:
		var other: Control = plate.confirm if button == plate.keep else plate.keep
		for direction: String in DIRECTIONS:
			_link(button, direction, other if direction == ("right" if button == plate.keep else "left") else button)
		button.focus_next = button.get_path_to(other)
		button.focus_previous = button.focus_next

func _link(from: Control, direction: String, to: Control) -> void:
	from.set("focus_neighbor_" + {"up": "top", "down": "bottom"}.get(direction, direction), from.get_path_to(to))
