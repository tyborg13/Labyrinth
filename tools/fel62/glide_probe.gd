extends SceneTree

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Visibility = preload("res://scripts/board_plate_visibility.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Fixture = preload("res://tests/suites/threats_at_rest_suite.gd")
const FRAME := Rect2(300, 200, 138, 34)
const FADE_STEPS: int = 24
const RECT_TOLERANCE: float = 0.01
const TOOLTIP_TICKS: int = 5
const TOOLTIP_TILE := Vector2i(3, 3)
const COMMITTED_BLOCK: int = 5
const FORECAST_BLOCK: int = 12

var _errors: Array[String]

func _initialize() -> void:
	Runtime.apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var settings: Dictionary = Settings.default_settings()
	settings["board_health_bars"] = Settings.BOARD_HEALTH_CONTEXTUAL
	Settings.apply_settings(settings, null, false)
	var most_solves: int = 0
	for role: String in ["player", "enemy", "illusion"]:
		most_solves = maxi(most_solves, _check_role(role))
	_check_painted_obstacles()
	_check(Visibility.FADE_OUT == 0.20 and Visibility.FADE_IN == 0.12, "Release fade durations")
	_check(most_solves == 1, "One hidden placement solve during a fade with stable inputs")
	_check_tooltip_fade()
	for error: String in _errors: push_error(error)
	print("FEL62 GLIDE out=%.2f in=%.2f reduced=jump %s" % [
		Visibility.FADE_OUT, Visibility.FADE_IN, "PASS" if _errors.is_empty() else "FAIL"])
	print("FEL62 SOLVES per_fade=%d" % most_solves)
	quit(0 if _errors.is_empty() else 1)

func _check_role(role: String) -> int:
	var board := Board.new()
	var cache = board._status_plate_layout
	var visibility = board.plate_visibility
	var unit: Dictionary = {"key": role, "role": role, "type": "storm_capacitor", "hp": 12,
		"block": 10, "stoneskin": 5, "shock": 1}
	var neighbor: Dictionary = {"key": "neighbor", "role": "enemy", "hp": 12}
	cache._group_order.assign(["neighbor", role])
	cache.resolve_shown(board, neighbor, FRAME)
	var obstacles: Array[Rect2]
	obstacles.append(FRAME)
	cache.group_obstacles[role] = obstacles
	var state: Dictionary = visibility._entry(role)
	state["alpha"] = 1.0
	var shown: Dictionary = cache.resolve(board, unit, FRAME)
	var start: int = cache.plan_count + cache.hidden_plan_count
	for step: int in range(1, FADE_STEPS + 1):
		visibility.advance(Visibility.FADE_OUT / FADE_STEPS)
		_assert_sample(board, unit, shown, float(step) / FADE_STEPS)
	var fade_solves: int = cache.plan_count + cache.hidden_plan_count - start
	_check(visibility.opacity(role) == 0.0, role + " fade reaches zero")
	var rest: Dictionary = cache.resolve(board, unit, FRAME)
	var chips: Array[Rect2] = rest["defense_rects"]
	_check(not chips.is_empty() and not rest["status_rects"].is_empty() and not rest["pip_rects"].is_empty(),
		role + " fixture covers chips, pills and pips")
	_check(is_equal_approx(chips[1].position.x - chips[0].end.x, 2.0), role + " hidden gap is 2 px")
	_check(chips[0].merge(chips[1]).get_center().distance_to(FRAME.get_center()) <= RECT_TOLERANCE,
		role + " ignores the neighboring hidden bar as an obstacle")
	for field: String in ["status_rects", "pip_rects"]:
		for i: int in range(shown[field].size()):
			var rect: Rect2 = shown[field][i]
			var expected: Vector2 = rect.position - (shown["offset"] as Vector2)
			_check(expected.distance_to((rest[field][i] as Rect2).position) <= RECT_TOLERANCE,
				role + " keeps the " + field + " offset from the anchor")
	state["target"] = true
	for step: int in range(1, FADE_STEPS + 1):
		visibility.advance(Visibility.FADE_IN / FADE_STEPS)
		_assert_sample(board, unit, shown, 1.0 - float(step) / FADE_STEPS)
	_check(visibility.opacity(role) == 1.0, role + " fade reaches one")
	board.presentation["reduced_motion"] = true
	state["target"] = false
	visibility.advance(Visibility.FADE_OUT / FADE_STEPS)
	_check(cache.resolve(board, unit, FRAME)["defense_rects"] == chips, role + " reduced motion jumps out")
	visibility.advance(Visibility.FADE_OUT)
	state["target"] = true
	_check(cache.resolve(board, unit, FRAME)["defense_rects"] == chips, role + " remains centered at zero opacity")
	visibility.advance(Visibility.FADE_IN / FADE_STEPS)
	_check(cache.resolve(board, unit, FRAME)["defense_rects"] == shown["defense_rects"], role + " reduced motion jumps in")
	board.free()
	return fade_solves

func _check_painted_obstacles() -> void:
	var board := Board.new()
	var cache = board._status_plate_layout
	var unit: Dictionary = {"key": "player", "role": "player", "block": 10, "hp": 12}
	var neighbor: Dictionary = {"key": "neighbor", "role": "enemy", "hp": 12}
	cache._group_order.assign(["neighbor", "player"])
	cache.resolve_shown(board, neighbor, FRAME)
	board.plate_visibility._entry("neighbor")["alpha"] = 1.0
	var rect: Rect2 = cache.resolve(board, unit, FRAME)["defense_rects"][0]
	_check(not rect.intersects(FRAME) and rect.get_center().distance_to(FRAME.get_center()) <= FRAME.size.y,
		"Hidden chips dodge a painted frame within one bar height")
	board.presentation["umbra_action_actor_clips"] = {"neighbor": {"hidden_tile": Vector2i.ZERO}}
	rect = cache.resolve(board, unit, FRAME)["defense_rects"][0]
	_check(rect.get_center().distance_to(FRAME.get_center()) <= RECT_TOLERANCE,
		"A clipped HUD does not reserve its frame")
	cache.fixed_order_rects.append(FRAME)
	rect = cache.resolve(board, unit, FRAME)["defense_rects"][0]
	_check(rect.get_center().distance_to(FRAME.get_center()) <= RECT_TOLERANCE,
		"An unpainted ordinal reservation does not shift hidden chips")
	board.free()

func _check_tooltip_fade() -> void:
	var board := Board.new()
	board.size = Vector2(1920, 1080)
	var state: Dictionary = Fixture.staged_state(Combat.new())
	state["enemies"] = []
	state["player"]["block"] = COMMITTED_BLOCK
	var presentation := {"hud_forecast": {"player": {"values": {"block": FORECAST_BLOCK}}}}
	board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, presentation)
	var visibility = board.plate_visibility
	visibility.board = board
	var cache = board._status_plate_layout
	var committed: Dictionary = board._visible_units()[0]
	var forecast: Dictionary = board._hud_layout_units()[0]
	var frame: Rect2 = board._unit_health_bar_rect(forecast, board._unit_center(forecast))
	var pointer: Vector2 = board._tile_center(TOOLTIP_TILE)
	cache.prepare_groups(board, board._hud_layout_units())
	visibility._entry("player")["alpha"] = 1.0
	var hidden_started: int = cache.hidden_plan_count
	var shown_started: int = cache.plan_count
	var errors_before: int = _errors.size()
	for tick: int in range(TOOLTIP_TICKS):
		visibility.advance(Visibility.FADE_OUT / FADE_STEPS)
		var point: Vector2 = pointer + Vector2(tick, 0.0)
		var tile: Vector2i = board._tile_at_point(point)
		_check(tile == TOOLTIP_TILE and not visibility.inspected("player") and visibility.opacity("player") > 0.0,
			"Pointer stays within one unoccupied tile during an active fade")
		visibility.update_pointer(point, tile)
		var tooltip_entries: Array[Dictionary] = visibility.status_entries(committed)
		_check(not tooltip_entries.is_empty() and tooltip_entries.back().get("label") == str(COMMITTED_BLOCK),
			"Tooltip layout uses the committed Block chip")
		var paint: Dictionary = cache.resolve(board, forecast, frame)
		_check(paint["defenses"][0]["label"] == str(FORECAST_BLOCK) and paint["defenses"][0]["hud_forecast"],
			"Paint layout uses the forecast Block chip")
	var solves: int = cache.hidden_plan_count - hidden_started
	_check(solves <= 2 and cache.plan_count - shown_started <= 2,
		"Stable tooltip and paint inputs each require at most one placement solve")
	print("FEL62 SOLVES tooltip_fade ticks=%d solves=%d %s" % [
		TOOLTIP_TICKS, solves, "PASS" if _errors.size() == errors_before else "FAIL"])
	visibility.board = null
	board.free()

func _assert_sample(board: Control, unit: Dictionary, shown: Dictionary, time: float) -> void:
	var cache = board._status_plate_layout
	var home_chips: Array[Dictionary] = cache.Plates.centered_defenses(shown["defenses"], FRAME.get_center())
	var projected: Dictionary = cache.resolve(board, unit, FRAME)
	var eased: float = (1.0 - cos(PI * time)) * 0.5
	for index: int in range(home_chips.size()):
		var source: Rect2 = shown["defense_rects"][index]
		var home: Rect2 = home_chips[index]["rect"]
		var actual: Rect2 = projected["defense_rects"][index]
		var expected: Vector2 = source.position.lerp(home.position, eased)
		_check(actual.position.distance_to(expected) <= RECT_TOLERANCE and actual.size == source.size,
			"%s chip %d follows the sine curve at %.4f" % [unit["role"], index, time])
	_check(projected["frame"] == shown["frame"], str(unit["role"]) + " health frame stays in its shown seat")

func _check(condition: bool, message: String) -> void:
	if not condition: _errors.append(message)
