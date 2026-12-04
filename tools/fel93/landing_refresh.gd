extends "res://tools/fel93/cost_check.gd"
## Keep the warned tile fixed while the hero enters and leaves its footprint.

const ConnectorStyle = preload("res://scripts/threat_connector_style.gd")
const SOURCE := "enemy_1"
const TARGET := Vector2i(3, 4)
const PIXEL_TOLERANCE := 0.5

func _animated_idle(board: Control, state: Dictionary, shown: Dictionary) -> bool:
	var cache: RefCounted = board._threat_connectors
	var floor_tip: Vector2 = board.world_position_for_tile(TARGET) - cache.air.position
	if _tip(cache).distance_to(floor_tip) > PIXEL_TOLERANCE:
		_fail("FEL93 LANDING REFRESH fixture must start with a floor landing")
		return false

	var moved: Dictionary = state.duplicate(true)
	moved["player"]["pos"] = TARGET
	var rebuilds: int = cache.rebuilds
	_submit(board, moved, shown)
	await _settle()
	var hero: Dictionary = board._units_by_key(board._visible_units())["player"]
	var feet: Vector2 = board._unit_center(hero)
	var head_y: float = board._unit_art_top_y(hero, feet) - ConnectorStyle.ARC_LAND_HEAD_GAP_PX * board._navigation_zoom
	var head_tip: Vector2 = Vector2(feet.x, head_y) - cache.air.position
	if not _check_landing(cache, "step_on", rebuilds, 1, head_tip): return false

	var injured: Dictionary = moved.duplicate(true)
	injured["player"]["hp"] -= 1
	rebuilds = cache.rebuilds
	var before: Dictionary = cache.draw_submissions.duplicate()
	_submit(board, injured, shown)
	await _settle()
	if not _check_landing(cache, "health_only", rebuilds, 0, head_tip): return false
	if cache.draw_submissions != before:
		_fail("FEL93 LANDING REFRESH health change submitted connector commands")
		return false

	var departed: Dictionary = injured.duplicate(true)
	departed["player"]["pos"] = state["player"]["pos"]
	rebuilds = cache.rebuilds
	_submit(board, departed, shown)
	await _settle()
	if not _check_landing(cache, "step_off", rebuilds, 1, floor_tip): return false

	if not await super._animated_idle(board, departed, shown): return false
	print("FEL93 LANDING REFRESH PASS step_on=1 health_only=0 step_off=1 idle_rebuilds=0 idle_submissions=0")
	return true

func _check_landing(cache: RefCounted, step: String, before: int, expected_rebuilds: int, expected_tip: Vector2) -> bool:
	var tip: Vector2 = _tip(cache)
	var rebuilds: int = cache.rebuilds - before
	var passed: bool = rebuilds == expected_rebuilds and tip.distance_to(expected_tip) <= PIXEL_TOLERANCE
	print("FEL93 LANDING REFRESH %s rebuilds=%d tip=%s expected=%s" % [step, rebuilds, tip, expected_tip])
	if not passed: _fail("FEL93 LANDING REFRESH " + step + " missed its rebuild count or endpoint")
	return passed

func _tip(cache: RefCounted) -> Vector2:
	return cache.parts_by_key[SOURCE][0]["shapes"][-1]["polygon"][0]
