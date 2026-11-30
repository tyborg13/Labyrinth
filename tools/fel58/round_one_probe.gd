extends "res://tools/fel58/forced_movement_preview_probe.gd"

const Wind = preload("res://scripts/enemy_mechanics/wind_view.gd")
const Chips = preload("res://scripts/intent_chip_placement.gd")
const HERO_SHARED_TILE := Vector2i(4, 5)
const CRAWLER_TILE := Vector2i(5, 5)
const WALL_TILE := Vector2i(6, 5)
const FIRST_REST := Vector2i(2, 4)
const SECOND_REST := Vector2i(5, 6)
const ANIMATION_START := Vector2i(6, 6)
const ANIMATION_SUBMISSIONS: int = 30
const ANIMATION_STEP_PX: float = 2.0
const MAX_SETTLED_DELTA_PX: float = 0.5
const EDGE_TOLERANCE_PX: float = 0.01
const SHARED_EDGE_IMAGE: String = "03_shared_edge.png"

var _baseline: bool = OS.get_environment("FEL58_R1_BASE") == "1"

func _capture_case(instance: Node, board: Control, label: String, landing: Vector2i, blocked: Vector2i) -> void:
	await super._capture_case(instance, board, label, landing, blocked)
	if label != "02_wall_collision": return
	var original_state: Dictionary = board.combat_state
	var original_presentation: Dictionary = board.presentation
	var shown: Dictionary = original_presentation.duplicate(false)
	for key: String in ["collision_markers", "displacement_paths", "preview_units"]: shown.erase(key)
	var state: Dictionary = _opposing_gusts(original_state)
	_resubmit(board, state, shown)
	await _settle()
	_check_shared_edge(board)
	await _save_screenshot(FORCE_OUTPUT.path_join(SHARED_EDGE_IMAGE))
	if DisplayServer.get_name() == "headless":
		var solo: Dictionary = state.duplicate(true)
		solo.enemies.pop_back()
		solo.player.pos = FIRST_REST
		_resubmit(board, solo, shown)
		await _settle()
		await _check_animation_and_settle(board, solo, shown)
	_resubmit(board, original_state, original_presentation)
	await _settle()

func _save_screenshot(output_path: String) -> void:
	if output_path.get_file() == SHARED_EDGE_IMAGE: await super._save_screenshot(output_path)

static func _opposing_gusts(original: Dictionary) -> Dictionary:
	var state: Dictionary = original.duplicate(true)
	state.player.pos = HERO_SHARED_TILE
	state.player.expose = 3
	state.enemies = [
		{"id": 1, "type": "crawler", "pos": CRAWLER_TILE, "hp": 100, "max_hp": 100, "intent": {}},
		{"id": 2, "type": "gale_herald", "pos": Vector2i(7, 5), "hp": 100, "max_hp": 100, "intent": {}},
		{"id": 3, "type": "gale_herald", "pos": Vector2i(2, 5), "hp": 100, "max_hp": 100, "intent": {"actions": [{"type": "call_wind", "push": 1, "rounds": 2, "_wind_direction": Vector2i.LEFT}]}},
	]
	state.grid[5][3] = "wall"
	state.grid[5][6] = "wall"
	state.wind = {"direction": Vector2i.RIGHT, "rounds_left": 2, "source_id": 2, "push": 1}
	return state

func _check_shared_edge(board: Control) -> void:
	var markers: Array[Dictionary] = Wind.collision_markers(board)
	var tooltip_regions: Array[Dictionary] = Proof.collision_tooltips(board)
	_expect(markers.size() == 4 and tooltip_regions.size() == 8, "Opposing Gusts must render the four forecast contacts")
	if markers.size() != 4 or tooltip_regions.size() != 8: return
	var hero_index: int = -1
	var crawler_index: int = -1
	for index: int in range(markers.size()):
		if markers[index].tile == HERO_SHARED_TILE and markers[index].blocked_tile == CRAWLER_TILE: hero_index = index * 2
		if markers[index].tile == CRAWLER_TILE and markers[index].blocked_tile == HERO_SHARED_TILE: crawler_index = index * 2
	_expect(hero_index >= 0 and crawler_index >= 0, "Both shared-edge contacts must be present")
	if hero_index < 0 or crawler_index < 0: return
	var hero_rect: Rect2 = tooltip_regions[hero_index].rect
	var crawler_rect: Rect2 = tooltip_regions[crawler_index].rect
	var hero_center: Vector2 = hero_rect.get_center()
	var crawler_center: Vector2 = crawler_rect.get_center()
	var radius: float = hero_rect.size.x * 0.62
	var distance: float = hero_center.distance_to(crawler_center)
	var overlap: float = maxf(0.0, radius * 2.0 - distance)
	var hero_number: Rect2 = tooltip_regions[hero_index + 1].rect
	var crawler_number: Rect2 = tooltip_regions[crawler_index + 1].rect
	var numeral_overlap: bool = _rect_hits_disc(hero_number, crawler_center, radius) or _rect_hits_disc(crawler_number, hero_center, radius) or hero_number.intersects(crawler_number)
	var hero_tooltip: String = board._get_tooltip(hero_center)
	var crawler_tooltip: String = board._get_tooltip(crawler_center)
	var tooltip_a: int = int(hero_tooltip.trim_prefix("Collision: ").get_slice(" ", 0))
	var tooltip_b: int = int(crawler_tooltip.trim_prefix("Collision: ").get_slice(" ", 0))
	var ordered: bool = hero_center.x > crawler_center.x
	var valid: bool = overlap <= EDGE_TOLERANCE_PX and not numeral_overlap and ordered and tooltip_a == 5 and tooltip_b == 2
	print("FEL58 R1 case=shared_edge centres_px=%.2f disc_overlap_px=%.2f numeral_overlap=%d tooltip_a=%d tooltip_b=%d %s" % [distance, overlap, int(numeral_overlap), tooltip_a, tooltip_b, _result(valid)])
	_expect(valid != _baseline, "Shared-edge allocation and tooltips")
	if not _baseline: _check_group_choices()

func _check_group_choices() -> void:
	var solver: Script = load("res://scripts/collision_marker_edge_group.gd")
	var centers := PackedVector2Array()
	for index: int in range(9): centers.append(Vector2(index * 10.0, 0.0))
	var scores := PackedFloat64Array([2, 2, 0, 2, 2, 2, 0, 2, 2])
	var minimum: PackedVector2Array = solver.choose(centers, scores, 2, 40.0, 1.0)
	_expect(minimum == PackedVector2Array([centers[2], centers[6]]), "Shared edge must minimize summed coverage")
	scores = PackedFloat64Array([0, 2, 2, 0, 2, 0, 2, 2, 0])
	var tied: PackedVector2Array = solver.choose(centers, scores, 2, 40.0, 1.0)
	_expect(tied == PackedVector2Array([centers[0], centers[8]]), "An equal score must favour a mean at the edge midpoint")
	var cramped: PackedVector2Array = solver.choose(centers, scores, 4, 40.0, 1.0)
	for index: int in range(4):
		_expect(cramped[index].is_equal_approx(centers[0].lerp(centers[-1], float(index) / 3.0)), "A cramped edge must space its contacts evenly")

func _check_animation_and_settle(board: Control, state: Dictionary, shown: Dictionary) -> void:
	var prior_center: Vector2 = _single_center(board)
	var prior_markers: Array[Dictionary] = Wind.collision_markers(board)
	var start_solves: int = Proof.solve_count(board)
	var start_builds: int = _rebuild_count(board)
	var start_actor_shapes: int = Chips.rest_silhouette_build_count
	var at: Vector2 = board._tile_center(ANIMATION_START)
	for index: int in range(ANIMATION_SUBMISSIONS):
		var sample: Dictionary = shown.duplicate(false)
		sample["unit_world_positions"] = {"player": at + Vector2(index * ANIMATION_STEP_PX, 0.0)}
		sample["effect_progress"] = float(index) / ANIMATION_SUBMISSIONS
		_resubmit(board, state, sample)
		await process_frame
	await _settle()
	var solves: int = Proof.solve_count(board) - start_solves
	var builds: int = _rebuild_count(board) - start_builds
	var actor_shapes: int = Chips.rest_silhouette_build_count - start_actor_shapes
	var animation_valid: bool = solves == 0 and builds == 0 and actor_shapes == 0 and prior_center.is_equal_approx(_single_center(board))
	print("FEL58 R1 case=animation submissions=%d rebuilds=%d solves=%d %s" % [ANIMATION_SUBMISSIONS, builds, solves, _result(animation_valid)])
	_expect(animation_valid != _baseline, "Animation must retain the settled marker")
	# Restore the pre-move placement before sampling the review's settled repro.
	_resubmit(board, state, shown)
	_force_effects(board)
	await _settle()
	var settled: Dictionary = state.duplicate(true)
	settled.player.pos = SECOND_REST
	start_solves = Proof.solve_count(board)
	start_builds = _rebuild_count(board)
	start_actor_shapes = Chips.rest_silhouette_build_count
	_resubmit(board, settled, shown)
	await process_frame
	var drawn: Vector2 = _single_center(board)
	var drawn_tooltip: String = board._get_tooltip(drawn)
	solves = Proof.solve_count(board) - start_solves
	builds = _rebuild_count(board) - start_builds
	actor_shapes = Chips.rest_silhouette_build_count - start_actor_shapes
	_expect(Wind.collision_markers(board) == prior_markers, "The settled move preserves forecast data")
	_force_effects(board)
	await _settle()
	var forced: Vector2 = _single_center(board)
	var delta: float = drawn.distance_to(forced)
	var settle_valid: bool = delta <= MAX_SETTLED_DELTA_PX and prior_center.distance_to(drawn) > MAX_SETTLED_DELTA_PX and drawn_tooltip.begins_with("Collision: 2 ") and drawn_tooltip == board._get_tooltip(forced)
	print("FEL58 R1 case=settle_move drawn=<%.2f,%.2f> forced=<%.2f,%.2f> delta_px=%.2f %s" % [drawn.x, drawn.y, forced.x, forced.y, delta, _result(settle_valid)])
	_expect(settle_valid != _baseline, "First settled frame must repaint the marker and tooltip")
	print("FEL58 R1 case=settle rebuilds=%d solves=%d actor_shapes=%d" % [builds, solves, actor_shapes])
	if not _baseline:
		_expect(builds == 1 and solves == prior_markers.size(), "A settled move must rebuild once and solve once per contact")
		await _check_facing_settle(board, settled, shown)

func _check_facing_settle(board: Control, state: Dictionary, shown: Dictionary) -> void:
	var current: Dictionary = shown.get("protagonist_motion", {})
	var facing: String = str(current.get("hero_facing", {}).get("facing", "front"))
	var turned: Dictionary = shown.duplicate(false)
	turned["protagonist_motion"] = {"clip": "idle", "hero_facing": {"facing": "rear" if facing == "front" else "front", "mirrored": false}}
	var builds: int = _rebuild_count(board)
	var solves: int = Proof.solve_count(board)
	_resubmit(board, state, turned)
	await process_frame
	var center: Vector2 = _single_center(board)
	_expect(_rebuild_count(board) - builds == 1 and Proof.solve_count(board) - solves == 1, "A settled presentation-only turn must refresh marker placement")
	_force_effects(board)
	await _settle()
	_expect(center.distance_to(_single_center(board)) <= MAX_SETTLED_DELTA_PX, "A settled facing repaint must agree with a forced draw")

func _rebuild_count(board: Control) -> int:
	if _baseline: return Chips.rest_silhouette_build_count
	return int(board.get_meta(&"collision_marker_placement").silhouette_rebuild_count)

func _single_center(board: Control) -> Vector2:
	var regions: Array[Dictionary] = Proof.collision_tooltips(board)
	_expect(regions.size() == 2, "Solo Gust must paint one marker and numeral")
	return (regions[0].rect as Rect2).get_center() if not regions.is_empty() else Vector2.ZERO

func _result(valid: bool) -> String:
	if _baseline: return "base=" + ("PASS" if valid else "FAIL")
	return "base=FAIL branch=" + ("PASS" if valid else "FAIL")

static func _rect_hits_disc(rect: Rect2, center: Vector2, radius: float) -> bool:
	return center.distance_to(center.clamp(rect.position, rect.end)) < radius - EDGE_TOLERANCE_PX

static func _force_effects(board: Control) -> void:
	var effects: Control = board._effects_render_layer
	effects.queue_redraw()
	for canvas: Control in effects._layer_slices.canvases: canvas.queue_redraw()

static func _resubmit(board: Control, state: Dictionary, shown: Dictionary) -> void:
	board.set_combat_state(state, board.move_tiles, board.attack_tiles, board.selected_tile, board.status_label, board.status_detail, board.exit_tiles, board.exit_icon_ids, shown, true)
