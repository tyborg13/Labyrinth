extends "res://spec/peer_benchmark/director_tools/real_fight_clip_probe.gd"

## Compare every headless combat frame using the director's clip fixture and Pass cadence.
const RailLayout = preload("res://scripts/turn_order_layout.gd")
const EXPECTED_ROUNDS: int = 3
const CLIP_PAUSE_SECONDS: float = 0.8
const RECT_EPSILON: float = 0.001
const REST_ENTRY_LIMIT: int = 12
const REST_SETTLE_FRAMES: int = 3

var _baseline: Dictionary
var _dock_frames: Array
var _total: int = 0
var _terminal_frames: int = 0
var _terminal_mode: String = ""
var _under: int = 0
var _spread: int = 0
var _minimum_gap: float = INF
var _rest_plans: Dictionary = {}
var _rest_rail_top: float
var _first_bad: Dictionary = {}
var _smallest_bad: Dictionary = {}
var _bad_geometry: Dictionary = {}

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	super._initialize()

func _parse_capture_args(args: PackedStringArray) -> Dictionary:
	var supplied: PackedStringArray = args.duplicate()
	supplied.append_array(PackedStringArray(["--validate-only"]))
	var baseline_path: String = OS.get_environment("FEL54_BASELINE")
	if not baseline_path.is_empty():
		var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(baseline_path))
		if source is Dictionary:
			_baseline = source.get("fel54", {})
		_check(not _baseline.is_empty(), "Load release geometry from " + baseline_path)
	return super._parse_capture_args(supplied)

func _sample_frames() -> void:
	_check(root.size == FRAME_SIZE and root.content_scale_factor == 1.0, "Expected 1920x1080 at 100% UI scale")
	if _capture_label == "rest":
		await _sample_rest_matrix()
		return
	var layout: RefCounted = _capture_scene.get("_combat_hud_layout").right_column
	var live_entries: Array[Dictionary] = _capture_scene._turn_order_array(layout._entries)
	var pass_top: float = _pass_art().get_global_rect().position.y
	_rest_rail_top = layout.top(_capture_scene) + _capture_scene.ui_root.global_position.y
	var toggle_space: float = _capture_scene.ENEMY_INTENT_TOGGLE_HEIGHT + _capture_scene.ENEMY_INTENT_TOGGLE_TOP_GAP
	for count: int in range(1, maxi(REST_ENTRY_LIMIT, live_entries.size()) + 1):
		var rest_plan: Dictionary = RailLayout.solve(_capture_scene, count, pass_top - _rest_rail_top - toggle_space - RailLayout.DETAILS_PASS_GAP)
		_rest_plans[count] = rest_plan.positions
	await _sample_pause()
	for round_index: int in range(EXPECTED_ROUNDS):
		await _sample_pause()
		var start: Dictionary = _capture_scene.get("_combat_state")
		_check(_combat_engine.is_player_turn(start), "Round %d must start on the player turn" % (round_index + 1))
		_capture_scene.call("_on_pass_turn_pressed")
		var idle: int = 0
		var frames: int = 0
		var saw_playback: bool = false
		while idle < CLIP_IDLE_FRAMES and frames < CLIP_SETTLE_LIMIT_FRAMES:
			await process_frame
			_sample_live_frame()
			frames += 1
			var locked: bool = _capture_scene.get("_animation_lock")
			saw_playback = saw_playback or locked
			idle = 0 if locked else idle + 1
		print("FEL54 ROUND fixture=%s round=%d frames=%d" % [_capture_label, round_index + 1, frames])
		_check(saw_playback and idle == CLIP_IDLE_FRAMES, "Round %d must play back and settle" % (round_index + 1))
	await _sample_pause()
	var summary: Dictionary = {"total": _total, "details_under_pass": _under, "min_gap": _minimum_gap, "spread_frames": _spread}
	_manifest["fel54"] = {"fixture": _capture_label, "summary": summary, "dock": _dock_frames,
		"first_bad": _first_bad, "smallest_bad": _smallest_bad, "terminal_mode": _terminal_mode, "terminal_frames": _terminal_frames}
	print("FEL54 FIGHT END fixture=%s mode=%s post_combat_frames=%d" % [_capture_label, _terminal_mode, _terminal_frames])
	var previous: Dictionary = _baseline.get("summary", {})
	if previous.is_empty():
		print("FEL54 RELEASE fixture=%s total=%d details_under_pass=%d min_gap=%.6f spread_frames=%d" % [
			_capture_label, _total, _under, _minimum_gap, _spread])
		print("FEL54 RELEASE FIRST BAD ", _first_bad)
		print("FEL54 RELEASE SMALLEST GAP ", _smallest_bad)
		_check(_under > 0 and _spread > 0, "Release fixture must reproduce both the overlap and spread")
	else:
		print("FEL54 FRAMES fixture=%s total=%d details_under_pass=%d->%d min_gap=%.6f->%.6f spread_frames=%d->%d" % [
			_capture_label, _total, previous.details_under_pass, _under, previous.min_gap, _minimum_gap, previous.spread_frames, _spread])
		_check(_baseline.fixture == _capture_label and previous.details_under_pass > 0, "Expected a reproducing release baseline for this fixture")
		_check(_terminal_mode == _baseline.get("terminal_mode", _terminal_mode), "Expected the same fight outcome as release")
		_check(_under == 0 and _spread == 0 and _minimum_gap >= RailLayout.DETAILS_PASS_GAP, "Details must stay clear with the rest spacing")
		# Compare both manifests at the writer's precision, including fractional
		# control rects that have already made a round trip through JSON.
		var dock_home: String = JSON.stringify(_baseline.dock[0])
		var at_home: Callable = func(rects: Array) -> bool: return JSON.stringify(rects) == dock_home
		var dock_still: bool = _dock_frames.all(at_home) and _baseline.dock.all(at_home)
		print("FEL54 DOCK still=%s fixture=%s" % ["PASS" if dock_still else "FAIL", _capture_label])
		_check(dock_still, "Pass, piles, Card Plays, Movement and Objective must match release on every frame")

func _sample_rest_matrix() -> void:
	var rest: Dictionary = {}
	var base: Dictionary = (_capture_scene.get("_run_state") as Dictionary).duplicate(true)
	for variant: String in ["normal", "Objective", "Guardian", "dragon"]:
		var run: Dictionary = base.duplicate(true)
		match variant:
			"normal":
				run["combat_state"]["objective"] = {}
			"Objective":
				run["combat_state"]["objective"] = {"type": "kill_all"}
			"Guardian", "dragon":
				_options = {"seed": base["seed"], "scenario": variant.to_lower()}
				var progression: Dictionary = _build_progression()
				run = super._build_run_state(variant.to_lower(), progression)
		_check(run.get("mode") == "combat", "Expected a combat fixture for " + variant)
		_capture_scene.call("_load_run_state", run)
		_capture_scene.call("_close_dialogue")
		await _settle_capture()
		var layout: RefCounted = _capture_scene.get("_combat_hud_layout").right_column
		var pool: Array[Dictionary] = _capture_scene._turn_order_array(layout._entries)
		_check(not pool.is_empty(), "Expected live rail entries for " + variant)
		if pool.is_empty():
			return
		var rows: Array
		for count: int in range(1, REST_ENTRY_LIMIT + 1):
			var entries: Array[Dictionary]
			for index: int in range(count):
				var entry: Dictionary = pool[index % pool.size()].duplicate(true)
				entry["active"] = index == 0
				entries.append(entry)
			_capture_scene.call("_set_turn_order_bar_entries", entries)
			for frame: int in range(REST_SETTLE_FRAMES):
				await process_frame
			_check(layout._entries.size() == count, "%s rest fixture must retain %d entries" % [variant, count])
			rows.append(_rest_geometry())
		rest[variant] = rows
	_manifest["fel54"] = {"fixture": "rest", "rest": rest}
	if not _baseline.is_empty():
		var identical: bool = JSON.stringify(_baseline.rest) == JSON.stringify(rest)
		print("FEL54 REST identical=%s variants=%d cases=%d" % ["PASS" if identical else "FAIL", rest.size(), rest.size() * REST_ENTRY_LIMIT])
		_check(identical, "Rest geometry must match the release matrix")
	else:
		print("FEL54 RELEASE REST variants=%d cases=%d" % [rest.size(), rest.size() * REST_ENTRY_LIMIT])

func _rest_geometry() -> Array:
	var rects: Array = []
	for field: String in ["_turn_order_panel", "_turn_order_bar", "_enemy_intent_toggle_button"]:
		rects.append(_rect_values((_capture_scene.get(field) as Control).get_global_rect()))
	rects.append(_rect_values(_pass_art().get_global_rect()))
	for slot: Control in (_capture_scene.get("_turn_order_bar") as Control).get_children():
		rects.append(_rect_values(slot.get_global_rect()))
	return rects

func _sample_pause() -> void:
	var timer: SceneTreeTimer = create_timer(CLIP_PAUSE_SECONDS)
	while timer.time_left > 0.0:
		await process_frame
		_sample_live_frame()

func _sample_live_frame() -> void:
	var mode: String = str((_capture_scene.get("_run_state") as Dictionary).get("mode", ""))
	if mode != "combat":
		# The clip's trailing hold may include the outcome screen. Its combat
		# HUD is gone, so count those frames separately from the combat sample.
		_terminal_mode = mode
		_terminal_frames += 1
		return
	_total += 1
	var details: Control = _capture_scene.get("_enemy_intent_toggle_button")
	var pass_art: Control = _pass_art()
	if details == null or pass_art == null or not details.is_visible_in_tree():
		_check(false, "Expected retained Details and Pass art on frame %d" % _total)
		return
	var pass_rect: Rect2 = pass_art.get_global_rect()
	var details_rect: Rect2 = details.get_global_rect()
	var gap: float = pass_rect.position.y - details_rect.end.y
	var overlay: Control = _capture_scene.get("_pass_preview_overlay")
	var layout: RefCounted = _capture_scene.get("_combat_hud_layout").right_column
	var count: int = layout._entries.size()
	var rail: Control = _capture_scene.get("_turn_order_bar")
	# Compare the layout targets in canvas space. The rail's own insertion and
	# removal tweens can move individual slots away from those targets.
	var spread: bool = not _same_positions(layout.plan.get("positions", []), _rest_plans[count]) \
		or absf(rail.get_global_rect().position.y - _rest_rail_top) > RECT_EPSILON
	if spread:
		_spread += 1
	if gap < RailLayout.DETAILS_PASS_GAP:
		_under += 1
		var rows: Array = []
		for slot: Control in rail.get_children():
			rows.append([slot.position.y, slot.size.y])
		var key: String = str([gap, count, rail.get_global_rect()])
		if not _bad_geometry.has(key):
			_bad_geometry[key] = true
			var panel: Control = _capture_scene.get("_turn_order_panel")
			var header_host: Control = _capture_scene.get("_turn_order_header_host")
			var sample: Dictionary = {"frame": _total, "gap": gap, "pass": str(pass_rect), "details": str(details_rect),
				"overlay": str(overlay.get_global_rect()), "overlay_min": str(overlay.get_combined_minimum_size()),
				"piles_dock": str(_capture_scene._combat_pile_dock_rect()), "overlay_visible": overlay.is_visible_in_tree(),
				"chip_visible": pass_art.is_visible_in_tree(), "count": count, "fit_height": layout._fit_height,
				"header": layout.top(_capture_scene), "positions": str(layout.plan.positions), "actual_slots": rows,
				"rail": str(rail.get_global_rect()), "header_host": str(header_host.get_global_rect()),
				"panel": str(panel.get_global_rect()), "anchor": str(_capture_scene._turn_order_anchor.get_global_rect()),
				"rail_min": str(rail.custom_minimum_size), "plan_height": layout.plan.height}
			print("FEL54 BAD GEOMETRY ", sample)
			if _first_bad.is_empty():
				_first_bad = sample
			if gap < _minimum_gap: _smallest_bad = sample
	_minimum_gap = minf(_minimum_gap, gap)
	var dock: Array = [_rect_values(pass_rect)]
	for field: String in ["draw_pile", "discard_pile", "_play_meter", "_movement_meter", "_combat_objective_hud"]:
		dock.append(_rect_values((_capture_scene.get(field) as Control).get_global_rect()))
	_dock_frames.append(dock)

func _pass_art() -> Control:
	var overlay: Control = _capture_scene.get("_pass_preview_overlay")
	return overlay.get_node_or_null("PassPreviewChip/PassForecastFrameArtHost") as Control

static func _same_positions(actual: Array, expected: Array) -> bool:
	if actual.size() != expected.size():
		return false
	for index: int in range(actual.size()):
		if absf(actual[index].y - expected[index].y) > RECT_EPSILON:
			return false
	return true

static func _rect_values(rect: Rect2) -> Array:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
