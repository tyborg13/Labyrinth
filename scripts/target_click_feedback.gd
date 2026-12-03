extends CanvasLayer
## Presentation only: never widens the engine's accepted targets.
const Path = preload("res://scripts/path_utils.gd")
const Text = preload("res://scripts/board_contour_text.gd")
const Clock = preload("res://scripts/presentation_clock.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const REASON_FONT_SIZE: int = 26
const IN_SECONDS: float = 0.14
const HOLD_SECONDS: float = 0.9
const FADE_SECONDS: float = 0.28
const REASON_RISE_IN: float = 8.0
const REASON_RISE_OUT: float = 6.0
const REASON_FRONT_GAP: float = 10.0
const REASON_CARD_GAP: float = 10.0
const BOARD_REASON_LAYER: int = 1
# Director 2026-11-11: a hovered foe's intent popup can hang below its tile, so
# a reason on that tile drops under the popup, decided once at click time.
const REASON_POPUP_GAP: float = 8.0
const ATTACK_TYPES := ["melee", "ranged", "aoe", "push", "pull", "meteor_marks", "stagger", "detonate", "burst_terrain", "discharge"]
var host: Node
var reason_label: Text
var reason_tile := Vector2i(-1, -1)
var reason_started_usec: int = -1
var reason_drop: float = 0.0
var _card_anchor: Callable
var no_target_hint: Text
var no_target_tile := Vector2i(-1, -1)
var no_target_started_usec: int = -1
var no_target_drop: float = 0.0
var _no_target_waits_for_hover: bool = false

func _init() -> void:
	reason_label = _notice("RejectedClickReason", REASON_FONT_SIZE)
	no_target_hint = _notice("NoFollowupTargetHint", REASON_FONT_SIZE)
	no_target_hint.text = "No target"

func _notice(id: String, pixels: int) -> Text:
	var notice := Text.new()
	notice.name = id
	notice.font_size = pixels
	notice.hide()
	add_child(notice)
	return notice

func _ready() -> void:
	# Framing can move after process; sample final geometry again before drawing.
	RenderingServer.frame_pre_draw.connect(_update_labels)

func show_reason(value: String, tile: Vector2i) -> void:
	_card_anchor = Callable()
	layer = BOARD_REASON_LAYER
	reason_label.text = value
	reason_tile = tile
	reason_drop = _popup_drop(tile, _rest_rect(reason_label, tile))
	reason_started_usec = Clock.ticks_usec(false)
	_update_labels(reason_started_usec)

func show_no_target_hint(tile: Vector2i) -> void:
	if tile.x >= 0 and _no_target_waits_for_hover: return
	if tile == no_target_tile: return
	no_target_tile = tile
	if tile.x < 0:
		no_target_started_usec = -1
		no_target_hint.hide()
		return
	no_target_drop = _popup_drop(tile, _rest_rect(no_target_hint, tile))
	no_target_started_usec = Clock.ticks_usec(false)
	_update_labels(no_target_started_usec)

func suspend_no_target_hint() -> void:
	_no_target_waits_for_hover = true
	show_no_target_hint(Vector2i(-1, -1))

func observe_no_target_hover(tile: Vector2i) -> void:
	if host._hero_input_blocked():
		suspend_no_target_hint()
		return
	_no_target_waits_for_hover = false
	if tile != no_target_tile: show_no_target_hint(Vector2i(-1, -1))

func _popup_drop(tile: Vector2i, rest: Rect2) -> float:
	var board: Control = host.get("board_view") if host != null else null
	var state_var: Variant = host.get("_combat_state") if host != null else null
	if board != null and state_var is Dictionary and host.has_method("_enemy_footprint_tiles"):
		for enemy: Dictionary in (state_var as Dictionary).get("enemies", []):
			if int(enemy.get("hp", 0)) <= 0 or not (host.call("_enemy_footprint_tiles", enemy) as Array).has(tile): continue
			var intent: Rect2 = board.call("enemy_intent_visual_global_rect", "enemy_%d" % int(enemy.get("id", -1)))
			if intent.has_area() and intent.intersects(rest): return intent.end.y + REASON_POPUP_GAP - rest.position.y
	return 0.0

func show_card_reason(value: String, anchor: Callable, hand_layer: int) -> void:
	_card_anchor = anchor
	layer = hand_layer + 1
	reason_label.text = value
	_start_reason()

func _start_reason() -> void:
	reason_started_usec = Clock.ticks_usec(false)
	_update_labels(reason_started_usec)

func _process(_delta: float) -> void:
	_update_labels()

static func reason_frame(seconds: float, reduced: bool) -> Vector2:
	# x is alpha, y is the rise relative to the rest position.
	if seconds < 0.0 or seconds >= IN_SECONDS + HOLD_SECONDS + FADE_SECONDS: return Vector2.ZERO
	if seconds < IN_SECONDS:
		return _fade_in(seconds, reduced)
	if seconds < IN_SECONDS + HOLD_SECONDS: return Vector2(1.0, 0.0)
	var eased: float = pow((seconds - IN_SECONDS - HOLD_SECONDS) / FADE_SECONDS, 2.0)
	return Vector2(1.0 - eased, 0.0 if reduced else -REASON_RISE_OUT * eased)

static func _fade_in(seconds: float, reduced: bool) -> Vector2:
	var eased: float = 1.0 - pow(1.0 - clampf(seconds / IN_SECONDS, 0.0, 1.0), 3.0)
	return Vector2(eased, 0.0 if reduced else REASON_RISE_IN * (1.0 - eased))

func _update_labels(now_usec: int = -1) -> void:
	if host == null: return
	var board: Control = host.get("board_view")
	if board == null: return
	var now: int = Clock.ticks_usec(false) if now_usec < 0 else now_usec
	var reduced: bool = bool((host.get("_settings") as Dictionary).get("reduced_motion", false))
	_update_reason(now, reduced)
	if no_target_started_usec >= 0 and host._hero_input_blocked():
		suspend_no_target_hint()
	if no_target_started_usec >= 0:
		var sample: Vector2 = _fade_in(float(now - no_target_started_usec) / 1000000.0, reduced)
		no_target_hint.position = _rest_rect(no_target_hint, no_target_tile, no_target_drop).position + Vector2(0.0, sample.y)
		no_target_hint.modulate.a = sample.x
		no_target_hint.show()

func _update_reason(now: int, reduced: bool) -> void:
	var elapsed: float = float(now - reason_started_usec) / 1000000.0
	if reason_started_usec < 0 or elapsed >= IN_SECONDS + HOLD_SECONDS + FADE_SECONDS:
		_end_reason()
		return
	var rest: Rect2 = reason_rest_rect()
	if _card_anchor.is_valid() and not rest.has_area():
		reason_started_usec = -1
		_end_reason()
		return
	var reason_sample: Vector2 = reason_frame(elapsed, reduced)
	var position: Vector2 = rest.position + Vector2(0, reason_sample.y)
	reason_label.position = _clamp_card_position(position) if _card_anchor.is_valid() else position
	reason_label.modulate.a = reason_sample.x
	reason_label.show()

func _end_reason() -> void:
	reason_label.modulate.a = 0.0
	reason_label.hide()
	# A card reason lifts the layer above the hand only while it shows; the board hint goes back under the hand.
	if _card_anchor.is_valid():
		_card_anchor = Callable()
		layer = BOARD_REASON_LAYER

func _clamp_card_position(position: Vector2) -> Vector2:
	var safe: Rect2 = get_viewport().get_visible_rect().grow(-Typography.SAFE_MARGIN)
	var result: Vector2 = position.clamp(safe.position, (safe.end - reason_label.size).max(safe.position))
	# Director 2026-12-03: a wide reason above the leftmost card slides clear of the objective panel.
	var panel: Control = host.get("_combat_objective_hud") if host != null else null
	if panel != null and panel.is_visible_in_tree():
		var blocked: Rect2 = (panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, panel.size)).grow(REASON_CARD_GAP)
		if blocked.intersects(Rect2(result, reason_label.size)):
			result.x = minf(blocked.end.x, safe.end.x - reason_label.size.x)
	return result

func reason_rest_rect() -> Rect2:
	if _card_anchor.is_valid():
		var card: Rect2 = _card_anchor.call()
		if not card.has_area(): return Rect2()
		var position := Vector2(
			card.get_center().x - reason_label.size.x * 0.5,
			card.position.y - reason_label.size.y - REASON_CARD_GAP
		)
		return Rect2(_clamp_card_position(position), reason_label.size)
	return _rest_rect(reason_label, reason_tile, reason_drop)

func _rest_rect(label: Text, tile: Vector2i, drop: float = 0.0) -> Rect2:
	# Bind to the click's tile identity, never its pointer position. Re-project
	# its actual floor diamond each frame so board pan/zoom stay authoritative.
	if host == null or tile.x < 0: return Rect2()
	var board: Control = host.get("board_view")
	if board == null: return Rect2()
	label.fit_text()
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var centre: Vector2 = transform * board.call("_tile_center", tile)
	var polygon: PackedVector2Array = board.call("_tile_polygon", tile)
	var front: Vector2 = transform * polygon[2]
	return Rect2(Vector2(centre.x - label.size.x * 0.5, front.y + REASON_FRONT_GAP + drop), label.size)

static func reason(engine: RefCounted, state: Dictionary, raw_action: Dictionary, tile: Vector2i) -> String:
	if raw_action.is_empty(): return "Not a valid target"
	var action: Dictionary = engine.call("_resolved_surface_action", state, raw_action)
	var kind: String = str(action.get("type", ""))
	var origin: Vector2i = action.get("_origin_tile", state.get("player", {}).get("pos", Vector2i.ZERO))
	if not engine.call("is_tile_visible_to_player", state, tile): return "Can't see there"
	if kind in ["move", "blink", "surface"]:
		if not engine.call("_tile_is_passable", state, tile): return "Blocked"
		if kind in ["move", "blink"] and (engine.call("_player_blocking_tiles", state) as Dictionary).has(tile): return "Blocked"
	var reach: int = int(action.get("range", 0))
	if kind == "move": reach += int(engine.call("_move_bonus_for_current_turn", state))
	if action.has("range") and Path.manhattan(origin, tile) > reach:
		return "Too far" if kind in ["move", "blink"] else "Out of range"
	if kind not in ["move", "blink"] and not engine.call("combat_line_of_sight", state, origin, tile): return "No line of sight"
	if kind == "move":
		# A passable destination can still cost too much because of detours.
		var extended: Dictionary = action.duplicate(true)
		extended["range"] = (state.get("grid", []) as Array).size() * (state.get("grid", [[]])[0] as Array).size()
		if (engine.call("valid_targets_for_player_action", state, extended) as Array).has(tile): return "Too far"
		return "Blocked"
	return "Not a valid target"

static func reach_tiles(engine: RefCounted, state: Dictionary, raw_action: Dictionary) -> Array[Vector2i]:
	var result: Array[Vector2i]
	if not str(raw_action.get("type", "")) in ATTACK_TYPES: return result
	var action: Dictionary = engine.call("_resolved_surface_action", state, raw_action)
	var origin: Vector2i = action.get("_origin_tile", state.get("player", {}).get("pos", Vector2i.ZERO))
	for tile: Vector2i in Path.diamond_tiles(origin, int(action.get("range", 0)), state.get("grid", [])):
		if engine.call("is_tile_visible_to_player", state, tile) and engine.call("combat_line_of_sight", state, origin, tile): result.append(tile)
	return result
