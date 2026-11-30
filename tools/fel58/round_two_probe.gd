extends "res://tools/fel58/forced_movement_preview_probe.gd"

const RoundOne = preload("res://tools/fel58/round_one_probe.gd")
const Placement = preload("res://scripts/collision_marker_placement.gd")
const Wind = preload("res://scripts/enemy_mechanics/wind_view.gd")
const Chips = preload("res://scripts/intent_chip_placement.gd")
const Badges = preload("res://scripts/intent_badges.gd")
const GAP_POINT := Vector2(929.0, 510.0)
const WALK_SAMPLE := Vector2(65.0, 32.0)
const MAX_SETTLED_DELTA_PX: float = 0.5
const CLEARANCE_TOLERANCE_PX: float = 0.01
const OPPOSING_IMAGE: String = "01_opposing_gusts.png"

var _baseline: bool = OS.get_environment("FEL58_R2_BASE") == "1"

func _capture_force_states() -> void:
	_capture_viewport = SubViewport.new()
	_capture_viewport.size = VIEWPORT_SIZE
	_capture_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_capture_viewport)
	var instance: Node = load("res://scenes/run_scene.tscn").instantiate()
	_capture_viewport.add_child(instance)
	await _settle()
	var settings: Dictionary = SettingsStore.default_settings()
	settings["ui_scale"] = 1.0
	instance.set("_settings", settings)
	await _install_combat_fixture(instance, "updraft", PREVIEW_SEED)
	var state: Dictionary = (instance.get("_combat_state") as Dictionary).duplicate(true)
	state["enemies"] = [
		{"id": 1, "type": "crawler", "pos": FORCE_TARGET, "hp": 100, "max_hp": 100, "block": 0, "intent": {}},
		{"id": 2, "type": "crawler", "pos": UNIT_STOP, "hp": 100, "max_hp": 100, "block": 0, "intent": {}}
	]
	var run_state: Dictionary = (instance.get("_run_state") as Dictionary).duplicate(true)
	run_state["combat_state"] = state
	instance.set("_run_state", run_state)
	instance.set("_combat_state", state)
	instance.call("_mark_combat_preview_state_changed")
	instance.call("_refresh_ui")
	await _settle()
	await _arm_printed_card(instance)
	var board: Control = instance.get("board_view") as Control
	_hover_tile(instance, FORCE_TARGET)
	await _settle()
	instance.call("_on_rotate_action_context_pressed")
	_hover_tile(instance, FORCE_TARGET)
	await _settle()
	await _run_case(board)
	instance.queue_free()
	await _settle()
	_capture_viewport.queue_free()

func _run_case(board: Control) -> void:
	var original_state: Dictionary = board.combat_state
	var original_shown: Dictionary = board.presentation
	var case_name: String = OS.get_environment("FEL58_R2_CASE")
	if DisplayServer.get_name() != "headless" or case_name == "opposing_loop":
		await _opposing_loop(board, original_state, original_shown)
	elif case_name == "adjacent_numeral":
		await _adjacent_numeral(board, original_state, original_shown)
	else:
		await _mixed_edge(board, original_state, original_shown)
		await _first_contact(board, original_state, original_shown)

func _save_screenshot(output_path: String) -> void:
	if output_path.get_file() == OPPOSING_IMAGE: await super._save_screenshot(output_path)

func _opposing_loop(board: Control, original: Dictionary, presentation_at_start: Dictionary) -> void:
	var state: Dictionary = original.duplicate(true)
	var shown: Dictionary = _fixture_presentation(presentation_at_start)
	state.player.pos = Vector2i(5, 4)
	state.player.expose = 3
	state.enemies = [
		{"id": 1, "type": "crawler", "pos": Vector2i(5, 5), "hp": 100, "max_hp": 100, "intent": {}},
		{"id": 2, "type": "gale_herald", "pos": Vector2i(5, 7), "hp": 100, "max_hp": 100, "intent": {}},
		{"id": 3, "type": "gale_herald", "pos": Vector2i(5, 2), "hp": 100, "max_hp": 100, "intent": {"actions": [{"type": "call_wind", "push": 1, "rounds": 2, "_wind_direction": Vector2i.UP}]}},
	]
	state.grid[3][5] = "wall"
	state.grid[6][5] = "wall"
	state.wind = {"direction": Vector2i.DOWN, "source_id": 2, "push": 1, "rounds_left": 2}
	print("FEL58 R2 GUARD case=opposing_loop before_first_frame")
	RoundOne._resubmit(board, state, shown)
	board._queue_render_layer_redraw(board._effects_render_layer)
	await process_frame
	var regions: Array[Dictionary] = Proof.collision_tooltips(board)
	var clearance: float = _minimum_clearance(regions)
	var centers := PackedVector2Array()
	for index: int in range(0, regions.size(), 2):
		centers.append((regions[index].rect as Rect2).get_center())
	var on_board: bool = centers.size() == 4
	var max_passes: int = 0
	var solver: Variant = load("res://scripts/collision_marker_edge_group.gd")
	for index: int in range(centers.size()):
		var center: Vector2 = centers[index]
		var icon: Rect2 = regions[index * 2].rect
		var number: Rect2 = regions[index * 2 + 1].rect
		on_board = on_board and _on_board(board, number.get_center())
		if not _baseline:
			var metrics: Dictionary = {}
			var expected: Rect2 = solver.clear_number(_original_number(icon, number.size), center, centers, icon.size.x * 0.62, metrics)
			_expect(expected.is_equal_approx(number), "Opposing Gust draw must use the bounded numeral placement")
			max_passes = maxi(max_passes, int(metrics.get("passes", 0)))
	var valid: bool = centers.size() == 4 and clearance >= -CLEARANCE_TOLERANCE_PX and on_board and max_passes <= centers.size()
	_result("opposing_loop", "first_frame=%d passes=%d overlap_px=%.4f on_board=%s" % [int(not centers.is_empty()), max_passes, maxf(0.0, -clearance), on_board], valid)
	await _save_screenshot(FORCE_OUTPUT.path_join(OPPOSING_IMAGE))

func _mixed_edge(board: Control, original: Dictionary, original_shown: Dictionary) -> void:
	var shown: Dictionary = _fixture_presentation(original_shown)
	shown["reduced_motion"] = true
	shown["collision_markers"] = [{"tile": RoundOne.HERO_SHARED_TILE, "blocked_tile": RoundOne.CRAWLER_TILE, "damage": 7, "actor_key": "player", "blocker_kind": "enemy"}]
	var state: Dictionary = RoundOne._opposing_gusts(original)
	RoundOne._resubmit(board, state, shown)
	await _settle()
	var tip: String = board._get_tooltip(GAP_POINT)
	var tooltip_valid: bool = tip.begins_with("Collision: 5 ") and _disc_and_numeral_hits(board)
	_result("tooltip_gap", "point=%s tooltip_text=%s" % [GAP_POINT, JSON.stringify(tip)], tooltip_valid)
	await _moving_visibility(board, state, shown)

func _moving_visibility(board: Control, state: Dictionary, shown: Dictionary) -> void:
	var old_health_mode: String = SettingsStore._applied_board_health_bars
	SettingsStore._applied_board_health_bars = SettingsStore.BOARD_HEALTH_ALWAYS
	RoundOne._resubmit(board, state, shown)
	await _settle()
	var cache: RefCounted = Placement.for_board(board)
	var icon_size: float = clampf(board._tile_width() * 0.22, 24.0, 40.0)
	var mover: Dictionary = board._units_by_key(board._visible_units())["enemy_1"]
	var facing: Array = cache._settled_units["enemy_1"][1]
	var moving: Dictionary = shown.duplicate(false)
	moving["unit_world_positions"] = {"enemy_1": board._unit_center(mover) + WALK_SAMPLE}
	moving["crawler_motion"] = {"enemy_1": {"clip": "walk", "phase": 0.45, "direction": Vector2i.UP if facing[0] == "front" else Vector2i.DOWN}}
	RoundOne._resubmit(board, state, moving)
	await _settle()

	var badges: Array[Dictionary]
	badges.append({"key": "enemy_1", "order": "1", "number": "3", "family": "attack", "icon": "attack"})
	var chip_layout: Array[Dictionary] = Badges.layouts(board, badges)
	var live_cache: Dictionary = board.get_meta(Chips.REST_CACHE_META)
	var entries: Dictionary = live_cache.duplicate(true)
	var old_shape: Rect2 = entries["enemy_1"]["shape"]["rect"]
	var fresh: RefCounted = Placement.new()
	fresh.prepare(board, icon_size)
	var after: Dictionary = board.get_meta(Chips.REST_CACHE_META)
	var cache_equal: bool = entries == after and is_same(live_cache, after)
	var displacement: Vector2 = (after["enemy_1"]["shape"]["rect"] as Rect2).position - old_shape.position
	var chip_builds: int = Chips.rest_silhouette_build_count
	await process_frame
	var after_layout: Array[Dictionary] = Badges.layouts(board, badges)
	var extra: int = Chips.rest_silhouette_build_count - chip_builds
	_result("chip_cache", "cache_equal=%s extra_chip_rebuilds=%d displacement_px=%s" % [cache_equal, extra, displacement], cache_equal and extra == 0 and chip_layout[0].rect == after_layout[0].rect)

	var hidden: Dictionary = moving.duplicate(false)
	hidden["visible_enemy_ids"] = [1, 2]
	RoundOne._resubmit(board, state, hidden)
	await _settle()
	var settled: Dictionary = shown.duplicate(false)
	settled["visible_enemy_ids"] = [1, 2]
	var direction: Vector2i = Vector2i.UP if facing[0] == "rear" else Vector2i.DOWN
	if facing[1]: direction = Vector2i.LEFT if facing[0] == "rear" else Vector2i.RIGHT
	settled["crawler_motion"] = {"enemy_1": {"clip": "idle", "direction": direction}}
	RoundOne._resubmit(board, state, settled)
	await process_frame
	var drawn: Vector2 = _wall_center(board, cache)
	board.remove_meta(Placement.CACHE_META)
	board._queue_render_layer_redraw(board._effects_render_layer)
	await _settle()
	var cleared: Vector2 = _wall_center(board, Placement.for_board(board))
	var delta: float = drawn.distance_to(cleared)
	_result("visibility_move", "drawn=<%.2f,%.2f> cleared=<%.2f,%.2f> delta_px=%.2f" % [drawn.x, drawn.y, cleared.x, cleared.y, delta], delta <= MAX_SETTLED_DELTA_PX)
	SettingsStore._applied_board_health_bars = old_health_mode

func _first_contact(board: Control, original: Dictionary, original_shown: Dictionary) -> void:
	var state: Dictionary = original.duplicate(true)
	var shown: Dictionary = _fixture_presentation(original_shown)
	shown["reduced_motion"] = true
	state.player.pos = Vector2i(4, 5)
	state.enemies = [{"id": 2, "type": "gale_herald", "pos": Vector2i(7, 5), "hp": 100, "max_hp": 100, "intent": {}}]
	state.grid[5][4] = "stone"
	state.grid[5][5] = "stone"
	state.grid[5][6] = "wall"
	state.wind = {"direction": Vector2i.RIGHT, "source_id": 2, "push": 1, "rounds_left": 2}
	board.set_submission_performance_instrumentation_enabled(true)
	RoundOne._resubmit(board, state, shown)
	await _settle()
	if board.has_meta(Placement.CACHE_META): board.remove_meta(Placement.CACHE_META)
	var before: int = Wind.collision_markers(board).size()
	var before_frame: int = _effects_frame(board)
	var settled: Dictionary = state.duplicate(true)
	settled.player.pos = Vector2i(5, 5)
	RoundOne._resubmit(board, settled, shown)
	await process_frame
	var next_frame: int = _effects_frame(board)
	var redraws: int = int(next_frame >= 0 and next_frame != before_frame)
	var current: int = Wind.collision_markers(board).size()
	var drawn: Array[Dictionary] = Proof.collision_tooltips(board)
	board._queue_render_layer_redraw(board._effects_render_layer)
	await _settle()
	var forced: Array[Dictionary] = Proof.collision_tooltips(board)
	var match_forced: bool = drawn == forced
	_result("first_contact", "contacts=%d->%d redraws=%d drawn_regions=%d forced_regions=%d match=%s" % [before, current, redraws, drawn.size(), forced.size(), match_forced], before == 0 and current == 1 and redraws == 1 and forced.size() == 2 and match_forced)
	if not _baseline:
		var changed_contact: Dictionary = settled.duplicate(true)
		changed_contact.player.expose = 3
		var frame_before_change: int = _effects_frame(board)
		RoundOne._resubmit(board, changed_contact, shown)
		await process_frame
		var updated: Array[Dictionary] = Proof.collision_tooltips(board)
		_expect(_effects_frame(board) != frame_before_change and updated.size() == 2 and str(updated[0].tooltip).begins_with("Collision: 5 "), "An updated contact must repaint on the first frame")
		var frame_before_removal: int = _effects_frame(board)
		RoundOne._resubmit(board, state, shown)
		await process_frame
		_expect(_effects_frame(board) >= 0 and _effects_frame(board) != frame_before_removal and Proof.collision_tooltips(board).is_empty(), "The final contact must clear on the first settled frame")
	board.set_submission_performance_instrumentation_enabled(false)

func _adjacent_numeral(board: Control, original: Dictionary, original_shown: Dictionary) -> void:
	# The review measured these contacts against the ordinary card-fixture grid.
	var shown: Dictionary = original_shown.duplicate(false)
	shown["collision_markers"] = [
		{"tile": Vector2i(1, 2), "blocked_tile": Vector2i(1, 3), "damage": 7, "blocker_kind": "wall", "actor_key": "player"},
		{"tile": Vector2i(1, 2), "blocked_tile": Vector2i(1, 3), "damage": 2, "blocker_kind": "wall", "actor_key": "player"},
		{"tile": Vector2i(1, 3), "blocked_tile": Vector2i(2, 3), "damage": 9, "blocker_kind": "wall", "actor_key": "player"},
	]
	RoundOne._resubmit(board, original, shown)
	await _settle()
	var regions: Array[Dictionary] = Proof.collision_tooltips(board)
	_expect(regions.size() == 6, "Adjacent-edge fixture needs three painted contacts")
	if regions.size() != 6: return
	var moved: Rect2 = regions[3].rect
	var raw: Rect2 = _original_number(regions[2].rect, moved.size)
	var third: Rect2 = regions[4].rect
	var clearance: float = _clearance(moved, third.get_center(), third.size.x * 0.62)
	var valid: bool = moved.position.y > raw.position.y and clearance >= -CLEARANCE_TOLERANCE_PX and _minimum_clearance(regions) >= -CLEARANCE_TOLERANCE_PX
	_result("adjacent_numeral", "shift_px=%.2f clearance_px=%.4f" % [moved.position.y - raw.position.y, clearance], valid)
	if not _baseline: _expect((regions[5].rect as Rect2).is_equal_approx(_original_number(third, regions[5].rect.size)), "A clear numeral keeps its original registration")

func _result(case_name: String, evidence: String, valid: bool) -> void:
	var outcome: String = "base=" + ("PASS" if valid else "FAIL") if _baseline else "base=FAIL branch=" + ("PASS" if valid else "FAIL")
	_metrics[case_name] = {"evidence": evidence, "result": outcome}
	print("FEL58 R2 case=%s %s %s" % [case_name, evidence, outcome])
	_expect(valid != _baseline, case_name + " produced the wrong result")

func _wall_center(board: Control, cache: RefCounted) -> Vector2:
	var entry: Dictionary = cache.get_cached(RoundOne.CRAWLER_TILE, RoundOne.WALL_TILE)
	var center: Vector2 = (entry.get("rect", Rect2()) as Rect2).get_center()
	_expect(Proof.collision_tooltips(board).any(func(region: Dictionary) -> bool: return (region.rect as Rect2).get_center().is_equal_approx(center)), "Crawler wall marker must be drawn")
	return center

static func _fixture_presentation(original: Dictionary) -> Dictionary:
	var shown: Dictionary = original.duplicate(false)
	for key: String in ["collision_markers", "preview_units", "displacement_paths", "damage_preview", "isolated_enemy_actor_keys", "umbra_visible_tiles", "visible_enemy_ids"]:
		shown.erase(key)
	return shown

static func _effects_frame(board: Control) -> int:
	return board._retained_draw_frame_id if board._retained_draw_frame_layer_usec.has("effects") else -1

static func _on_board(board: Control, point: Vector2) -> bool:
	for polygon: PackedVector2Array in board._board_layout_cache_tile_polygons.values():
		if Geometry2D.is_point_in_polygon(point, polygon): return true
	return false

static func _original_number(icon: Rect2, number_size: Vector2) -> Rect2:
	var radius: float = icon.size.x * 0.62
	var center: Vector2 = icon.get_center()
	var font_size: float = roundf(clampf(icon.size.x * 0.42, 15.0, 24.0))
	return Rect2(center + Vector2(radius * 0.52, radius * 0.98 - font_size), number_size)

static func _clearance(rect: Rect2, center: Vector2, radius: float) -> float:
	return center.distance_to(center.clamp(rect.position, rect.end)) - radius

static func _minimum_clearance(regions: Array[Dictionary]) -> float:
	var clearance: float = INF
	for number: int in range(1, regions.size(), 2):
		for disc: int in range(0, regions.size(), 2):
			if disc == number - 1: continue
			var icon: Rect2 = regions[disc].rect
			clearance = minf(clearance, _clearance(regions[number].rect, icon.get_center(), icon.size.x * 0.62))
	return clearance

static func _disc_and_numeral_hits(board: Control) -> bool:
	var regions: Array[Dictionary] = Proof.collision_tooltips(board)
	for index: int in range(0, regions.size(), 2):
		var number: Rect2 = regions[index + 1].rect
		if board._get_tooltip(number.get_center()) != regions[index + 1].tooltip: return false
		var icon: Rect2 = regions[index].rect
		for sample: int in range(16):
			var point: Vector2 = icon.get_center() + Vector2.from_angle(TAU * float(sample) / 16.0) * (icon.size.x * 0.62 - CLEARANCE_TOLERANCE_PX)
			var nearest: float = INF
			var expected: String = ""
			for disc: int in range(0, regions.size(), 2):
				var other: Rect2 = regions[disc].rect
				var distance: float = other.get_center().distance_to(point)
				if distance <= other.size.x * 0.62 and distance < nearest:
					nearest = distance
					expected = regions[disc].tooltip
			if not expected.is_empty() and board._get_tooltip(point) != expected: return false
	return not board._get_tooltip(Vector2(1.0, 1.0)).begins_with("Collision:")
