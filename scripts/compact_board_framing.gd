extends RefCounted

const IntentBadges = preload("res://scripts/intent_badges.gd")
const ThreatTiles = preload("res://scripts/threat_tiles.gd")
const ChipPlacement = preload("res://scripts/intent_chip_placement.gd")
const StatusLayout = preload("res://scripts/board_status_layout_cache.gd")

const BOARD_COMPACT_FRAMING_MAX_ZOOM_SCALE := 1.25
const FIT_MARGIN := 12.0
const REFRAME_ZOOM_THRESHOLD := 0.03
const REFRAME_PAN_THRESHOLD := 24.0
const REFRAME_SECONDS := 0.30
const FIT_PASSES := 3
const INITIAL_VIEW_MAX_WAITS := 20

# The HUD and chip solvers read Control geometry and live actor registrations.
# Lend them private projected geometry and keep the retained paint caches intact.
const PROJECTION_FIELDS := [
	"_navigation_zoom", "_navigation_pan", "_navigation_uses_default_zoom",
	"_board_layout_cache_valid", "_board_layout_cache_size", "_board_layout_cache_tile_width",
	"_board_layout_cache_origin", "_board_layout_cache_visual_top_offset",
	"_board_layout_cache_tile_centers", "_board_layout_cache_tile_polygons",
	"_hud_layout_entries_cache", "_hud_health_rects_cache", "_status_plate_layout",
	"_foreground_obstruction_candidates_cache_valid", "_foreground_obstruction_candidates_cache",
	"_foreground_obstruction_candidates_source_snapshot",
]
const PROJECTION_MEMOS := [
	"_maquette_pixel_centers_cache", "_unit_draw_rect_cache", "_texture_used_rect_cache",
	"_unit_shadow_polygon_cache", "_enemy_hud_side_by_actor", "_intent_contour_solutions",
	"_intent_pair_plan", "_intent_classic_chip_plan",
]

var _fight: Array = []
var _turn: int = -1
var _manual: bool = false
var _pending: bool = false
var _cut: bool = false
var _viewport_pending: bool = false
var _docked_manual_zoom: float = 0.0
var _docked_manual_pan: Vector2 = Vector2.ZERO
var _motion: Tween
var _layout_retry_queued: bool = false
var pointer_parked: bool = false
var _owns_pointer_tuck: bool = false
var _last_framed_zoom: float = 0.0
var _last_framed_pan: Vector2 = Vector2.ZERO
var _pointer_at_tuck: Vector2 = Vector2.INF
var _measurements: int = 0
var _initial_view_waits: int = 0

func update(scene: Control) -> void:
	if scene._initial_ui_staging_requested and scene.process_mode == Node.PROCESS_MODE_DISABLED: return
	_update_framing(scene)

func prepare_initial_view(scene: Control) -> bool:
	if _last_framed_zoom > 0.0 or not _available(scene) or _interaction_active(scene): return true
	# Never hold the menu handoff on layout: after a short wait, the pending path frames once the layout settles.
	_initial_view_waits += 1
	if _initial_view_waits > INITIAL_VIEW_MAX_WAITS: return true
	if not _layout_ready(scene): return false
	_update_framing(scene)
	return not _pending

func _update_framing(scene: Control) -> void:
	if scene._run_state.get("mode") != "combat":
		_clear_fight()
		return
	_sync_fight(scene)
	if not _available(scene):
		_cancel_motion()
		if _pending or _viewport_pending: _queue_retry(scene)
		return
	var turn: int = int(scene._combat_state.get("turn", 1))
	if turn != _turn:
		_cut = _cut or _turn < 0
		_turn = turn
		_pending = not _manual
		if not _interaction_active(scene):
			_focus_turn_start(scene)
	if not _pending and not _viewport_pending: return
	if _interaction_active(scene) or not _layout_ready(scene):
		_queue_retry(scene)
		return
	var viewport_due: bool = _viewport_pending
	var cut: bool = _cut or viewport_due
	_pending = false
	_cut = false
	_viewport_pending = false
	if not _manual:
		_frame(scene, cut or scene._reduced_motion_enabled())
	elif viewport_due and _docked_manual_zoom > 0.0:
		_apply(scene, _docked_manual_zoom, _docked_manual_pan, false)
		_clear_docked_camera()

static func _layout_ready(scene: Control) -> bool:
	return scene._combat_objective_board_is_framed() and scene._combat_objective_dock_wait_frames < 0

func _queue_retry(scene: Control) -> void:
	if _layout_retry_queued: return
	_layout_retry_queued = true
	scene.get_tree().process_frame.connect(_retry_layout.bind(weakref(scene)), CONNECT_ONE_SHOT)

static func _retry_layout(owner: WeakRef) -> void:
	var scene: Control = owner.get_ref()
	if not is_instance_valid(scene) or not scene.is_inside_tree() or scene.is_queued_for_deletion(): return
	var framing: RefCounted = scene._compact_board_framing
	framing._layout_retry_queued = false
	if scene.board_view.compact_navigation_active and (framing._pending or framing._viewport_pending):
		framing.update(scene)

func viewport_changed(scene: Control) -> void:
	# Desktop still gets its default camera. Retain explicit compact navigation
	# separately so a round trip in the same fight can restore it.
	scene.board_view.docked_navigation_reset = _clear_docked_camera
	if _manual and not _viewport_pending:
		_docked_manual_zoom = scene.board_view._navigation_zoom
		_docked_manual_pan = scene.board_view._navigation_pan
	_clear_owned_pointer_tuck(scene)
	_cancel_motion()
	_pending = false
	_cut = false
	_viewport_pending = false

func viewport_activated(scene: Control) -> void:
	_sync_fight(scene)
	var board: Control = scene.board_view
	board.docked_navigation_reset = Callable()
	# A manual edit made while docked supersedes an earlier compact camera.
	if not board._navigation_compact_framing and (not board._navigation_uses_default_zoom or not board._navigation_pan.is_zero_approx()):
		_manual = true
		_clear_docked_camera()
	_viewport_pending = not _manual or _docked_manual_zoom > 0.0
	update(scene)

func leave_fight(scene: Control) -> void:
	scene.board_view.docked_navigation_reset = Callable()
	if scene._run_state.get("mode") == "combat": _clear_owned_pointer_tuck(scene)
	_clear_fight()

func _clear_docked_camera() -> void:
	_docked_manual_zoom = 0.0
	_docked_manual_pan = Vector2.ZERO

func _clear_owned_pointer_tuck(scene: Control) -> void:
	if _owns_pointer_tuck:
		scene._pointer_hand_tucked = false
		scene._apply_controller_hand_layout()
	release_pointer_tuck()

func release_pointer_tuck() -> void:
	_owns_pointer_tuck = false
	pointer_parked = false

func observe_hand_pointer(event: InputEventMouse) -> void:
	if pointer_parked and (not event.position.is_equal_approx(_pointer_at_tuck) or event is InputEventMouseButton and event.pressed):
		pointer_parked = false

func manual_input(scene: Control) -> void:
	if not _enabled(scene): return
	_sync_fight(scene)
	_manual = true
	_clear_docked_camera()
	_pending = false
	_cut = false
	_viewport_pending = false
	_cancel_motion()

func reset_requested(scene: Control) -> bool:
	if not _enabled(scene): return false
	_sync_fight(scene)
	_manual = false
	_clear_docked_camera()
	_cancel_motion()
	_pending = false
	_cut = false
	_viewport_pending = false
	if _last_framed_zoom <= 0.0:
		_pending = true
		_cut = true
		update(scene)
	elif _available(scene) and not _interaction_active(scene):
		_frame(scene, true)
	else:
		scene.board_view.apply_compact_framing(_last_framed_zoom, _last_framed_pan, false)
	return true

func _sync_fight(scene: Control) -> void:
	var fight: Array = [scene._run_load_generation, scene._run_state.get("current_room")]
	if fight == _fight: return
	_clear_fight()
	_fight = fight

func _clear_fight() -> void:
	_cancel_motion()
	_initial_view_waits = 0
	_fight.clear()
	_turn = -1
	_manual = false
	_pending = false
	_cut = false
	_viewport_pending = false
	_clear_docked_camera()
	_last_framed_zoom = 0.0
	_last_framed_pan = Vector2.ZERO
	release_pointer_tuck()

static func _enabled(scene: Control) -> bool:
	return scene.board_view.compact_navigation_active and scene._run_state.get("mode") == "combat"

static func _available(scene: Control) -> bool:
	return not (
		scene._animation_lock or scene._leaving_tree or scene._controller_modal_visible()
		or scene._pre_battle_start_pending or not scene._room_entry.phase.is_empty()
		or scene._has_pending_combat_checkpoints() or scene._combat_state.is_empty()
		or not scene._combat_engine.is_player_turn(scene._combat_state)
	)

static func _interaction_active(scene: Control) -> bool:
	return scene._selected_card_index >= 0 or scene._drag_card_index >= 0 or scene._board_targeting_active()

func _focus_turn_start(scene: Control) -> void:
	pointer_parked = false
	if scene._controller_is_active():
		scene._note_combat_focus_input()
		scene._controller_enter_board(false)
	else:
		# A layout-only hover recheck under a stationary pointer must not
		# immediately undo the turn-start tuck.
		pointer_parked = scene._hand_pointer_position_valid
		_pointer_at_tuck = scene._hand_pointer_position
		scene._invalidate_hand_hover_rest()
		scene._controller_clear_hand_hover(false, false)
		_owns_pointer_tuck = _owns_pointer_tuck or not scene._pointer_hand_tucked
		scene._pointer_hand_tucked = true
		scene._apply_controller_hand_layout()

func _frame(scene: Control, cut: bool) -> void:
	var board: Control = scene.board_view
	var screen: Rect2 = scene.get_viewport_rect()
	var open := open_rect(screen, scene._board_hud_budget.framing_obstacles(scene))
	if not open.has_area(): return
	var inner := open.grow(-FIT_MARGIN)
	var current: Dictionary = board.navigation_snapshot()
	var default_zoom: float = board._default_navigation_zoom_for_viewport()
	var zoom: float = default_zoom * BOARD_COMPACT_FRAMING_MAX_ZOOM_SCALE
	_measurements += 1
	var content: Rect2 = board.measure_compact_framing_content(zoom)
	for attempt: int in range(FIT_PASSES):
		if not content.has_area(): return
		var ratio: float = minf(inner.size.x / content.size.x, inner.size.y / content.size.y)
		var reduced: float = maxf(default_zoom, zoom * ratio)
		if ratio >= 1.0 or is_equal_approx(reduced, zoom): break
		zoom = reduced
		_measurements += 1
		content = board.measure_compact_framing_content(zoom)
	var to_board := board.get_global_transform_with_canvas().affine_inverse()
	var pan: Vector2 = board.clamp_framing_pan(zoom, to_board.basis_xform(open.get_center() - content.get_center()))
	_last_framed_zoom = zoom
	_last_framed_pan = pan
	var previous_pan: Vector2 = current["pan"]
	var previous_zoom: float = current["zoom"]
	_cancel_motion()
	if cut:
		_apply(scene, zoom, pan)
	elif absf(zoom - previous_zoom) > REFRAME_ZOOM_THRESHOLD or pan.distance_to(previous_pan) > REFRAME_PAN_THRESHOLD:
		_motion = scene.create_tween()
		_motion.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_motion.tween_method(_advance.bind(weakref(scene), previous_zoom, zoom, previous_pan, pan), 0.0, 1.0, REFRAME_SECONDS)

static func _advance(progress: float, owner: WeakRef, from_zoom: float, zoom: float, from_pan: Vector2, pan: Vector2) -> void:
	var scene: Control = owner.get_ref()
	if not is_instance_valid(scene): return
	if not _enabled(scene) or not _available(scene) or _interaction_active(scene):
		scene._compact_board_framing._cancel_motion()
		return
	_apply(scene, lerpf(from_zoom, zoom, progress), from_pan.lerp(pan, progress))

static func _apply(scene: Control, zoom: float, pan: Vector2, automatic: bool = true) -> void:
	var controller: bool = scene._controller_is_active()
	scene.board_view.apply_compact_framing(zoom, pan, not controller, automatic)
	if controller:
		scene._refresh_controller_interface()

func _cancel_motion() -> void:
	if _motion != null and _motion.is_valid(): _motion.kill()
	_motion = null

static func open_rect(screen: Rect2, blocked: Array[Rect2]) -> Rect2:
	# Each maximal rectangle has edges at the viewport or an obstacle. For each
	# pair of horizontal coordinates, scan the uncovered vertical intervals.
	var xs: Array[float]
	xs.assign([screen.position.x, screen.end.x])
	var sorted: Array[Rect2] = blocked.duplicate()
	sorted.sort_custom(_top_before)
	for rect: Rect2 in sorted:
		xs.append(rect.position.x)
		xs.append(rect.end.x)
	xs.sort()
	var best := Rect2()
	for index: int in range(xs.size() - 1):
		var left: float = xs[index]
		if index > 0 and left == xs[index - 1]: continue
		for right_index: int in range(index + 1, xs.size()):
			var right: float = xs[right_index]
			var width: float = right - left
			if width * screen.size.y <= best.get_area(): continue
			var top: float = screen.position.y
			for rect: Rect2 in sorted:
				if rect.end.x <= left or rect.position.x >= right: continue
				if (rect.position.y - top) * width > best.get_area():
					best = Rect2(left, top, width, rect.position.y - top)
				top = maxf(top, rect.end.y)
			if (screen.end.y - top) * width > best.get_area():
				best = Rect2(left, top, width, screen.end.y - top)
	return best

static func _top_before(a: Rect2, b: Rect2) -> bool:
	return a.position.y < b.position.y

static func measure_content(board: Control, zoom: float) -> Rect2:
	# The framing caller has already resolved the room envelope. Only project
	# its tiles here, so the probe never invalidates live shadow or mesh data.
	if not board._board_layout_content_cache_valid or not board._room_framing.body_bounds.has_area():
		return Rect2()
	var original: Dictionary = {}
	for field: String in PROJECTION_FIELDS:
		original[field] = board.get(field)
	for field: String in PROJECTION_MEMOS:
		var memo: Dictionary = board.get(field)
		original[field] = memo
		board.set(field, memo.duplicate())
	var chip_memo: Variant = board.get_meta(ChipPlacement.REST_CACHE_META, null) if board.has_meta(ChipPlacement.REST_CACHE_META) else null
	board.set_meta(ChipPlacement.REST_CACHE_META, chip_memo.duplicate() if chip_memo is Dictionary else {})
	var fit_cache: Array[Dictionary] = board._room_framing._fit_cache
	board._room_framing._fit_cache = fit_cache.duplicate()
	var scratch_status := StatusLayout.new()
	scratch_status.restore_groups(board._status_plate_layout.snapshot_groups())
	board._status_plate_layout = scratch_status

	var bounds: Rect2 = _measure_projection(board, zoom)

	for field: String in original:
		board.set(field, original[field])
	board._room_framing._fit_cache = fit_cache
	board.set_meta(ChipPlacement.REST_CACHE_META, chip_memo)
	return bounds

static func _measure_projection(board: Control, zoom: float) -> Rect2:
	board._navigation_zoom = zoom
	board._navigation_pan = Vector2.ZERO
	board._navigation_uses_default_zoom = false
	board._foreground_obstruction_candidates_cache_valid = false
	var extents: Dictionary = board._board_layout_cache_extents
	var tiles: Array[Vector2i] = board._board_layout_cache_tiles
	var width: float = board._tile_width_for_extents(extents) * zoom
	var origin: Vector2 = board._board_origin_for_extents(extents, width, tiles)
	board._populate_board_layout_cache(tiles, width, origin)
	var hud: Dictionary = board._build_hud_layout_data(board._hud_layout_units())
	board._hud_layout_entries_cache = hud["entries"]
	board._hud_health_rects_cache = hud["health_rects"]
	# A malformed coverage payload cannot describe a framing target.
	if not board._floor_threat_coverage.get("alphas", {}) is Dictionary:
		return Rect2()
	return content_rect(board)

static func content_rect(board: Control) -> Rect2:
	var transform := board.get_global_transform_with_canvas()
	var parts := content_parts(board)
	var bounds := Rect2()
	for rect: Rect2 in parts.values():
		bounds = bounds.merge(rect) if bounds.has_area() else rect
	return transform * bounds

static func content_parts(board: Control) -> Dictionary:
	var parts: Dictionary = {}
	for unit: Dictionary in board._visible_units():
		if unit.get("preview", false) or board._unit_is_preview_echo(unit) or unit.get("death_animation", false) or unit.get("role") == "npc":
			continue
		if unit.get("role") == "illusion" and not board._board_tile_is_visible_to_player(unit["pos"]): continue
		parts[unit["key"]] = board._unit_texture_draw_rect(unit, board._unit_center(unit))
	var badges: Array = board.presentation.get("threats_at_rest", {}).get("badges", [])
	for badge: Dictionary in IntentBadges.layouts(board, badges):
		if float(badge.get("alpha", 1.0)) > 0.0 and parts.has(badge["key"]):
			parts["badge_" + str(badge["key"])] = badge["rect"]
	var coverage: Dictionary = board._floor_threat_coverage.get("alphas", {})
	var tiles: Array = coverage.keys()
	var hero_tile: Vector2i = board.combat_state.get("player", {}).get("pos", Vector2i(-1, -1))
	if not coverage.has(hero_tile): tiles.append(hero_tile)
	for tile: Vector2i in tiles:
		if tile != hero_tile and (float(coverage[tile]) <= 0.0 or not ThreatTiles.visible_at(board, tile)): continue
		var polygon: PackedVector2Array = board._tile_polygon(tile)
		if polygon.is_empty(): continue
		var rect := Rect2(polygon[0], Vector2.ZERO)
		for vertex: Vector2 in polygon:
			rect = rect.expand(vertex)
		parts[tile] = rect
	return parts
