extends RefCounted
## Observe the retained board's layout gate and the real controls it owns.

const Badges = preload("res://scripts/intent_badges.gd")
const PHASE_TOLERANCE_MS: float = 34.0
const HITCH_THRESHOLD_MS: float = 33.0
const BASELINE_QUIT_AFTER_COMMIT_MS: float = 10.0
const BASELINE_QUIT_AFTER_DOOR_MS: float = 80.0
const RELEASE_SLIDE_SECONDS: float = 0.42
const SLIDE_DISTANCE_TOLERANCE_PX: float = 1.0
const GUIDED_DIM_EXPOSURE: float = 0.24
const VERTEX_EDGE_SAMPLE := Vector2(24, 12)

var label: String
var native: bool
var active_phase: String = ""
var phases: Dictionary
var phase_started: Dictionary
var frames: Array[Dictionary]
var door_frames: Dictionary
var without_board: int = 0
var early_icons: int = 0
var banner_before_room: int = 0
var deal_before_banner: int = 0
var whole_board_seen: bool = false
var dip_ms: float = -1.0
var prebattle_entry_max_frame_ms: float = 0.0
var visibility_misses: Array[Dictionary]
var source_coord: Vector2i
var previous_phases: Array[String]
var floor_frames: int = 0
var floor_missing: int = 0
var floor_misses: Array[Dictionary]
var _cache_revision: int = -1
var board_alpha_jump: float
var _previous_alpha: float
var _previous_position: Vector2
var _slide: Tween
var _slide_distance: float = 0.0
var _slide_duration: float = 0.0
var _slide_start: Dictionary
var _native_process_frame: int
var _native_clock_ms: float
var _native_slide_start_ms: float = -1.0
var notice_ms: float = -1.0
var settled_probe: Dictionary
var _previous_board_origin: Vector2
var _slide_from: Vector2
var _slide_to: Vector2
var _observed_transform_slide: bool = false

func _init(test_label: String, rendered: bool) -> void:
	label = test_label
	native = rendered

func begin(scene: Node) -> void:
	source_coord = scene._run_state["current_room"]
	_previous_position = scene.board_view.position
	_previous_board_origin = board_origin(scene.board_view)
	_slide_from = _previous_board_origin
	_slide_to = _previous_board_origin
	_previous_alpha = scene.board_view.modulate.a
	var first := {"ms": 0.0, "wall_ms": 0.0, "gap_ms": 0.0, "capture_ms": 0.0, "changed": false, "moving": false, "cause": "input frame"}
	if native:
		_native_process_frame = Engine.get_process_frames()
		first["motion_ms"] = 0.0
		first["floor_probe"] = _native_floor(scene, scene.board_view)
	frames.append(first)

func sample(scene: Node, at: float, wall_ms: float, changed: bool, readback_ms: float) -> void:
	var room: Variant = scene.get("_room_entry") if scene.has_method("_room_entry_current") else null
	var board: Control = scene.board_view
	var door: Dictionary = board.presentation.get("door_opening", {})
	var objective: String = str(scene._combat_objective_hud.intro_phase)
	var now: Array[String]
	if room != null and not room.phase.is_empty(): now.append(room.phase)
	if not door.is_empty() and not now.has("room_out") and not now.has("dark"):
		now.append("door")
		door_frames[door["frame"]] = true
	if scene._large_map_scrim.visible and scene._large_map_view.activation_coord != Vector2i(-999, -999):
		now.append("lantern_walk")
	if _running(scene._pre_battle_entry_tween) and scene._pre_battle_scrim.modulate.a > 0.0:
		now.append("pre_battle_entry")
	if is_instance_valid(scene._event_view) and scene._event_view.visible:
		if scene._event_view._closing: now.append("event_close")
		if _running(scene._event_view._opening) and scene._event_view._scrim.modulate.a > 0.0:
			now.append("event_entry")
		if _running(scene._event_view._painting) or _running(scene._event_view._zoom):
			now.append("event_art")
	if objective in ["appearing", "holding", "traveling", "reduced_hold"]: now.append(objective)
	if not scene._draw_hand_transition_proxies.is_empty(): now.append("deal")
	if label in ["board", "reach_exit"] and scene._run_state.get("mode") == "campfire":
		for panel: Control in scene._relic_choice_bar.get_children():
			if not bool(panel.get_meta("choice_revealed", false)):
				now.append("hearth_entry" if _visible(scene._relic_choice_overlay) else "hearth_layout_covered")
				break
	if scene._hand_layout_pending_revision >= 0 and label == "start": now.append("opening_layout")
	if _observe_slide(scene, board): now.append("board_slide")
	if not native:
		_check_floor(scene, board, at)
		if label == "start" and _observed_transform_slide and not now.has("board_slide") and settled_probe.is_empty():
			settled_probe = _native_floor(scene, board)
	if label == "event_continue":
		board_alpha_jump = maxf(board_alpha_jump, absf(board.modulate.a - _previous_alpha))
		_previous_alpha = board.modulate.a

	for phase: String in previous_phases:
		if not now.has(phase):
			phases[phase] = at - float(phase_started[phase])
			phase_started.erase(phase)
	for phase: String in now:
		if not phase_started.has(phase): phase_started[phase] = at
	# Prefer the previous frame's visible phase at the trailing edge of a beat.
	var interval: Array[String]
	interval.assign(previous_phases)
	for phase: String in now:
		if not interval.has(phase): interval.append(phase)
	var moving: bool = false
	for phase: String in interval:
		if phase in ["room_out", "preview_out", "room_in", "door", "lantern_walk", "pre_battle_entry",
				"event_entry", "event_art", "event_close", "appearing", "traveling", "deal", "hearth_entry", "board_slide"]:
			moving = true
	active_phase = "+".join(now)
	var cause: String = "+".join(interval)
	if cause.is_empty(): cause = "destination build/settle" if scene._animation_lock else "input handoff"
	var frame: Dictionary = {
		"ms": at, "wall_ms": wall_ms, "gap_ms": wall_ms - float(frames.back()["wall_ms"]), "capture_ms": readback_ms,
		"prior_readback_ms": float(frames.back()["capture_ms"]),
		"changed": changed, "moving": moving, "cause": cause,
	}
	if native:
		var geometry_started: int = Time.get_ticks_usec()
		var process_frame: int = Engine.get_process_frames()
		var previous_clock: float = _native_clock_ms
		if process_frame != _native_process_frame:
			_native_clock_ms += scene.get_process_delta_time() * 1000.0
			_native_process_frame = process_frame
		if now.has("board_slide") and _native_slide_start_ms < 0.0 and board.position != _previous_position:
			# A release frame can expose the tile late. Index the clock at the
			# first actual board transform change so the pixel fit has an origin.
			_native_slide_start_ms = previous_clock
		_previous_position = board.position
		frame["motion_ms"] = _native_clock_ms
		frame["floor_probe"] = _native_floor(scene, board)
		frame["capture_ms"] += (Time.get_ticks_usec() - geometry_started) / 1000.0
	if frame["gap_ms"] > HITCH_THRESHOLD_MS:
		frame["cpu"] = _cpu_sites(scene)
	frames.append(frame)
	if (label == "map_prebattle" and interval.has("pre_battle_entry")) or (label == "event" and interval.has("event_entry")):
		prebattle_entry_max_frame_ms = maxf(prebattle_entry_max_frame_ms, frame["gap_ms"])
	previous_phases = now
	if label == "start":
		observe_notice(scene, at)
		_check_combat_frame(scene, board, objective, at)

func observe_notice(scene: Node, at: float) -> void:
	if notice_ms < 0.0 and _visible(scene.log_overlay) and not scene._pre_battle_scrim.visible \
			and not str(scene._run_state.get("grimoire_notice", "")).is_empty() \
			and scene.log_label.text.contains(scene._run_state["grimoire_notice"]):
		notice_ms = at

func _observe_slide(scene: Node, board: Control) -> bool:
	var tween: Tween = scene._board_centering_tween
	var destination: bool = scene._run_state["current_room"] != source_coord or (
		label == "start" and scene._run_state.get("mode") == "combat")
	var eligible: bool = (label in ["start", "board", "reach_exit"] and destination) or label == "event_continue"
	var moving: bool = eligible and _visible(board) and not scene._pre_battle_scrim.visible and _running(tween)
	if native: return moving
	var origin: Vector2 = board_origin(board)
	if moving and not _observed_transform_slide:
		_observed_transform_slide = true
		_slide_from = _previous_board_origin
	_slide_to = origin
	_previous_board_origin = origin
	if moving and tween != _slide:
		_slide = tween
		var elapsed: float = tween.get_total_elapsed_time()
		var fraction: float = Tween.interpolate_value(0.0, 1.0, elapsed, RELEASE_SLIDE_SECONDS,
			Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)
		var target: Vector2 = scene._board_centering_target
		_slide_distance = board.position.distance_to(target) / (1.0 - fraction) if fraction < 1.0 else 0.0
		_slide_start = {"elapsed": elapsed, "before_y": _previous_position.y,
			"observed_y": board.position.y, "target_y": target.y}
	if _slide != null:
		_slide_duration = maxf(_slide_duration, _slide.get_total_elapsed_time())
	_previous_position = board.position
	return moving

func _floor_visible(scene: Node, board: Control) -> bool:
	return _visible(board) and not board._visible_units().is_empty() \
		and not scene._pre_battle_scrim.visible \
		and not (scene._large_map_scrim.visible and is_equal_approx(scene._large_map_scrim.modulate.a, 1.0))

func _check_floor(scene: Node, board: Control, at: float) -> void:
	if not _floor_visible(scene, board): return
	var expected: Array[Vector2i] = board._rendered_tiles_in_draw_order()
	if expected.is_empty(): return
	var drawn: int = 0
	var sprite: Sprite2D = board._static_render_cache_texture
	if board._static_render_cache_enabled and is_instance_valid(sprite) and sprite.is_visible_in_tree():
		drawn = _cached_tiles(board, sprite, expected)
	elif board._static_draw_count > 0:
		# The direct draw submits each current polygon without viewport clipping.
		drawn = expected.size()
	floor_frames += 1
	if drawn == expected.size(): return
	floor_missing += 1
	var viewport: SubViewport = board._static_render_cache_viewport
	floor_misses.append({"ms": at, "drawn": drawn, "expected": expected.size(),
		"cache_revision": board._static_render_cache_update_count, "bake_y": viewport.global_canvas_transform.origin.y})

func _cached_tiles(board: Control, sprite: Sprite2D, expected: Array[Vector2i]) -> int:
	var layer: Control = board._static_render_cache_layer
	if layer._static_draw_count == 0 or layer.combat_state.get("room_coord") != board.combat_state.get("room_coord"):
		return 0
	var viewport: SubViewport = board._static_render_cache_viewport
	var bounds := Rect2(Vector2.ZERO, Vector2(viewport.size))
	var to_texture: Transform2D = sprite.transform.affine_inverse()
	var bake: Transform2D = viewport.global_canvas_transform * layer.get_global_transform()
	var drawn: int = 0
	var submitted: Array[Vector2i] = layer._rendered_tiles_in_draw_order()
	for tile: Vector2i in expected:
		if not submitted.has(tile): continue
		var centre: Vector2 = to_texture * board._tile_center(tile)
		if bounds.has_point(centre) and centre.is_equal_approx(bake * layer._tile_center(tile)):
			drawn += 1
	return drawn

func _native_floor(scene: Node, board: Control) -> Dictionary:
	if not _floor_visible(scene, board): return {}
	if label == "start" and scene._hand_layout_pending_revision >= 0 and not whole_board_seen: return {}
	var tiles: Array[Vector2i] = board._rendered_tiles_in_draw_order()
	var mask: Array[Rect2] = _occluding_board_rects(board, tiles)
	var stretch: Transform2D = board.get_viewport().get_stretch_transform()
	var to_screen: Transform2D = stretch * board.get_global_transform_with_canvas()
	var hud: Array[Control] = scene._fight_hud_controls()
	hud.erase(scene.bottom_stack)
	hud.erase(scene._combat_objective_hud)
	hud.append_array([scene.top_bar, scene._relic_choice_bar, scene.hand_box])
	var event_alpha: float = 0.0
	if is_instance_valid(scene._event_view) and scene._event_view.visible:
		hud.append(scene._event_view.panel)
		event_alpha = scene._event_view._scrim.modulate.a
	var screen_mask: Array[Rect2]
	for control: Control in hud:
		if _visible(control): screen_mask.append(stretch * control.get_global_rect())
	# The objective root spans the viewport. Its face is the moving label stack.
	var objective: Control = scene._combat_objective_hud
	if _visible(objective):
		for child: Node in objective.find_children("*", "Label", true, false):
			if _visible(child): screen_mask.append(stretch * child.get_global_rect())
	var dimmed: bool = _visible(scene._contextual_combat_prompt_host)
	if dimmed:
		for child: Node in scene._contextual_combat_prompt.find_children("*", "PanelContainer", true, false):
			if _visible(child): screen_mask.append(stretch * child.get_global_rect())
	var centres: Array[Array]
	var vertex_probes: Array[Array]
	var vertex := Vector2(INF, INF)
	for tile: Vector2i in tiles:
		var local_vertex: Vector2 = board._tile_polygon(tile)[0]
		var tile_vertex: Vector2 = to_screen * local_vertex
		if tile_vertex.y < vertex.y: vertex = tile_vertex
		var local: Vector2 = board._tile_center(tile)
		var point: Vector2 = to_screen * local
		centres.append([point.x, point.y, _covered(local, mask) or _covered(point, screen_mask)])
		# When a pillar covers the top diamond, register exposed edges on the
		# same floor and translate their pixel position back to its apex.
		var left_edge: bool = not tiles.has(tile - Vector2i(1, 0)) and not _covered(
			local_vertex + Vector2(-VERTEX_EDGE_SAMPLE.x, VERTEX_EDGE_SAMPLE.y), mask) \
			and not _covered(tile_vertex + Vector2(-VERTEX_EDGE_SAMPLE.x, VERTEX_EDGE_SAMPLE.y), screen_mask)
		var right_edge: bool = not tiles.has(tile - Vector2i(0, 1)) and not _covered(
			local_vertex + VERTEX_EDGE_SAMPLE, mask) and not _covered(tile_vertex + VERTEX_EDGE_SAMPLE, screen_mask)
		if left_edge or right_edge:
			vertex_probes.append([tile_vertex.x, tile_vertex.y, left_edge, right_edge])
	var exposure: float = board.modulate.a * (GUIDED_DIM_EXPOSURE if dimmed else 1.0)
	if scene._large_map_scrim.visible: exposure *= 1.0 - scene._large_map_scrim.modulate.a
	var destination: bool = scene._run_state["current_room"] != source_coord or label in ["start", "event_continue"]
	var occluders: Array[Array]
	for rect: Rect2 in screen_mask: occluders.append(_rect_values(rect))
	for rect: Rect2 in mask: occluders.append(_rect_values(to_screen * rect))
	return {"tiles": centres, "occluders": occluders, "exposure": exposure, "event_alpha": event_alpha,
		"outgoing": board.combat_state.get("room_coord") == source_coord,
		"vertex": [vertex.x, vertex.y] if vertex.is_finite() else [], "vertex_probes": vertex_probes,
		"slide": destination and label in ["start", "board", "reach_exit", "event_continue"]}

static func _occluding_board_rects(board: Control, tiles: Array[Vector2i]) -> Array[Rect2]:
	# Both builds include each floor polygon's bounds in this layout API.
	# Cancel only its one contribution per tile; preserve coincident prop bounds.
	var floor_counts: Dictionary
	for tile: Vector2i in tiles:
		var polygon: PackedVector2Array = board._tile_polygon(tile)
		if polygon.is_empty(): continue
		var rect := Rect2(polygon[0], Vector2.ZERO)
		for vertex: Vector2 in polygon: rect = rect.expand(vertex)
		floor_counts[rect] = int(floor_counts.get(rect, 0)) + 1
	var masks: Array[Rect2]
	for rect: Rect2 in board.rendered_visual_rects():
		if int(floor_counts.get(rect, 0)) > 0: floor_counts[rect] -= 1
		else: masks.append(rect)
	return masks

static func _rect_values(rect: Rect2) -> Array:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]

static func board_origin(board: Control) -> Vector2:
	return (board.get_viewport().get_stretch_transform() * board.get_global_transform_with_canvas()).origin

static func _covered(point: Vector2, masks: Array[Rect2]) -> bool:
	for rect: Rect2 in masks:
		if rect.has_point(point): return true
	return false

func _check_combat_frame(scene: Node, board: Control, objective: String, at: float) -> void:
	if scene._run_state.get("mode") != "combat": return
	# Once the floor and actors are showing, a later hand re-layout during
	# the deal cannot withdraw that completed board submission.
	var opening_layout_ready: bool = whole_board_seen or (scene._hand_layout_pending_revision < 0
		and (not scene._combat_objective_hud.visible or scene._combat_objective_dock_home.has_area()))
	var board_drawable: bool = _visible(board) and opening_layout_ready and (
		board.presentation.get("board_framing_mode") == "combat"
		and not board.combat_state.get("grid", []).is_empty()
		and not board._visible_units().is_empty())
	var hud_visible: bool = _visible(scene._turn_order_anchor) or _visible(scene._play_meter) or (
		_visible(scene._movement_meter) or _visible(scene._pass_preview_overlay) or _visible(scene.piles_bar))
	if dip_ms < 0.0 and board_drawable and hud_visible: dip_ms = at
	if hud_visible and not board_drawable:
		without_board += 1
		visibility_misses.append({"ms": at, "phase": active_phase, "objective": objective,
			"board_alpha": board.modulate.a, "hand_revision": scene._hand_layout_pending_revision})
	if _visible(board):
		for badge: Dictionary in Badges.layouts(board, board.presentation.get("threats_at_rest", {}).get("badges", [])):
			if not badge.get("cancelled", false): continue
			var unit: Dictionary = board._units_by_key(board._visible_units()).get(badge["key"], {})
			if not board_drawable or unit.is_empty():
				early_icons += 1
				break
	if objective in ["appearing", "holding", "traveling", "reduced_hold"] and not whole_board_seen:
		banner_before_room += 1
	if not scene._draw_hand_transition_proxies.is_empty() and objective != "settled":
		deal_before_banner += 1
	whole_board_seen = whole_board_seen or (board_drawable and is_equal_approx(board.modulate.a, 1.0) and hud_visible)

func quit_trigger(scene: Node, phase: String, at: float) -> bool:
	if scene.has_method("_room_entry_current"):
		if phase == "room_in" and _running(_slide):
			return _slide.get_total_elapsed_time() > 0.0
		if not phase_started.has(phase): return false
		# First interior frame simulates shutting the window mid-fade.
		var alpha: float = scene._pre_battle_scrim.modulate.a if phase == "preview_out" else scene._room_entry.alpha
		return alpha > 0.0 and alpha < 1.0
	if phase == "room_out":
		return phase_elapsed("door", at) >= BASELINE_QUIT_AFTER_DOOR_MS and phase_started.has("door")
	if label == "start":
		return at >= BASELINE_QUIT_AFTER_COMMIT_MS and scene._run_state.get("mode") == "combat" and scene._animation_lock
	return scene._run_state.get("current_room") != source_coord

func phase_elapsed(phase: String, at: float) -> float:
	return at - float(phase_started.get(phase, at))

func result(ready_ms: float, dispatch_ms: float) -> Dictionary:
	var max_moving: float = 0.0
	var max_after_press: float = 0.0
	var hitches: Array[Dictionary]
	for frame: Dictionary in frames:
		if frame["moving"]: max_moving = maxf(max_moving, frame["gap_ms"])
		if frame["ms"] <= ready_ms: max_after_press = maxf(max_after_press, frame["gap_ms"])
		if frame["gap_ms"] > HITCH_THRESHOLD_MS: hitches.append(frame)
	return {"ready_ms": ready_ms, "dispatch_ms": dispatch_ms, "max_moving_frame_ms": max_moving,
		"dip_ms": dip_ms, "max_frame_ms_after_press": max_after_press,
		"prebattle_entry_max_frame_ms": prebattle_entry_max_frame_ms,
		"durations": phases, "frames": frames, "hitches": hitches, "door_frames": door_frames.size(),
		"hud_without_board_frames": without_board, "early_icon_frames": early_icons,
		"floor_frames": floor_frames, "floor_missing": floor_missing, "floor_misses": floor_misses,
		"board_alpha_jump": board_alpha_jump, "notice_ms": notice_ms,
		"transform_travel": _slide_from.distance_to(_slide_to), "transform_start": [_slide_from.x, _slide_from.y],
		"transform_end": [_slide_to.x, _slide_to.y], "native_slide_start_ms": _native_slide_start_ms, "slide_px": _slide_distance, "slide_ms": _slide_duration * 1000.0, "slide_start": _slide_start,
		"visibility_misses": visibility_misses,
		"banner_before_room_frames": banner_before_room, "deal_before_banner_frames": deal_before_banner}

static func _visible(control: Control) -> bool:
	return is_instance_valid(control) and control.is_visible_in_tree() and control.visibility_layer != 0 and control.modulate.a > 0.0

static func _running(tween: Tween) -> bool:
	return tween != null and tween.is_running()

static func _cpu_sites(scene: Node) -> Array:
	var id: int = Engine.get_process_frames()
	if scene._runtime_performance_frame_id == id: scene._commit_runtime_performance_frame()
	for row: Dictionary in scene._runtime_performance_frame_top:
		if row["frame_id"] != id and row["frame_id"] != id - 1: continue
		var phases_usec: Dictionary = row["exclusive_phase_usec"]
		var sites: Array = phases_usec.keys()
		sites.sort_custom(func(a: String, b: String) -> bool: return phases_usec[a] > phases_usec[b])
		return sites.slice(0, 3).map(func(site: String) -> String: return "%s %.1f ms" % [site, phases_usec[site] / 1000.0])
	return []
