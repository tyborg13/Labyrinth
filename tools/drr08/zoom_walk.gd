extends "res://tools/drr08/fight.gd"

const ZOOM_PROGRESS: float = 0.30
const EXPECTED_CYCLES: int = 2
const EPSILON: float = 0.0001
const Renderer = preload("res://scripts/vaeloryx_cutout/renderer.gd")

func _capture() -> Dictionary:
	var board: Control = _scene.get("board_view")
	var state: Dictionary = _scene.get("_combat_state")
	var actor: Dictionary = _boss(state)
	var key: String = "enemy_%d" % int(actor["id"])
	var origin: Vector2i = actor["pos"]
	var destination: Vector2i = origin + Vector2i.DOWN
	var path: Array[Vector2i]
	path.assign([origin, destination])
	var source_scale: float = board.call("source_pixel_scale_for_type", "vaeloryx")
	var frames: int = Renderer.walk_segment_frames(_projection(board, actor, origin, destination).length() / source_scale)
	var expected_advance: float = float(EXPECTED_CYCLES) / frames
	var notches: int = 0
	var cycles_before: int = 0
	var cycles_after: int = 0
	var previous_phase: float = 0.0
	var max_jump: float = 0.0
	var actual_trigger: float = 0.0
	var zoom_before: float = board.call("navigation_snapshot")["zoom"]
	var zoom_after: float = zoom_before
	_scene.call("_animate_actor_along_path", state, key, path, {})
	for index: int in WAIT_FRAMES:
		var motion: Dictionary = board.presentation.get("vaeloryx_motion", {}).get(key, {})
		if motion.get("clip") == "walk":
			var phase: float = motion["phase"]
			var advance: float = phase - previous_phase
			if advance > EPSILON:
				max_jump = maxf(max_jump, advance)
				var from: Vector2 = board.call("world_position_for_unit_origin", actor, origin)
				var projection: Vector2 = _projection(board, actor, origin, destination)
				var root_point: Vector2 = board.presentation["unit_world_positions"][key]
				var progress: float = (root_point - from).dot(projection) / projection.length_squared()
				if notches == 0:
					cycles_before = roundi(phase / progress)
					if progress >= ZOOM_PROGRESS - EPSILON:
						actual_trigger = progress
						var wheel := InputEventMouseButton.new()
						wheel.button_index = MOUSE_BUTTON_WHEEL_UP
						wheel.factor = 1.0
						wheel.pressed = true
						wheel.position = board.get_global_transform_with_canvas() * root_point
						wheel.global_position = wheel.position
						_surface.push_input(wheel, true)
						zoom_after = board.call("navigation_snapshot")["zoom"]
						notches += 1
				else:
					cycles_after = roundi(phase / progress)
					if cycles_after != EXPECTED_CYCLES:
						break
				if not is_equal_approx(float(_snapshot()["phase"]), fposmod(phase, 1.0)):
					_fail("the renderer did not receive the submitted phase")
					return {}
				previous_phase = phase
				if progress >= 1.0 - EPSILON:
					break
		await _frame()
	print("DRR08 ZOOM_WALK notches=%d cycles_per_tile_before=%d after=%d max_phase_jump=%.6f" %
		[notches, cycles_before, cycles_after, max_jump])
	if notches != 1 or zoom_after <= zoom_before or absf(actual_trigger - ZOOM_PROGRESS) > EPSILON 			or cycles_before != EXPECTED_CYCLES or cycles_after != EXPECTED_CYCLES 			or max_jump > expected_advance + EPSILON or absf(previous_phase - EXPECTED_CYCLES) > EPSILON:
		_fail("zoom walk must preserve a complete two-cycle tile at its normal per-frame advance")
		return {}
	return {"frames": frames, "notches": notches, "cycles_before": cycles_before,
		"cycles_after": cycles_after, "trigger_progress": actual_trigger,
		"zoom_before": zoom_before, "zoom_after": zoom_after,
		"max_phase_jump": max_jump, "normal_advance": expected_advance}

func _projection(board: Control, actor: Dictionary, origin: Vector2i, destination: Vector2i) -> Vector2:
	return board.call("world_position_for_unit_origin", actor, destination) - board.call("world_position_for_unit_origin", actor, origin)
