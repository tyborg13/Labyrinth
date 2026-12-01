extends "res://spec/peer_benchmark/director_tools/real_fight_clip_probe.gd"

const PROOF_ROUNDS: int = 3
const SHOWN_FRAMES: int = 4
const INITIAL_SETTLE_SECONDS: float = 0.8
const ORPHAN_TOLERANCE: float = 4.0

func _initialize() -> void:
	# The live Pass resolver yields at submission boundaries. The headless
	# probe supplies those boundaries and only samples geometry, never pixels.
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	super._initialize()

func _sample_frames() -> void:
	var samples: Dictionary = {"hidden": 0, "orphans": 0, "worst_home": 0.0, "worst_seat": 0.0,
		"shown": [], "pillar_guard_frames": 0}
	await create_timer(INITIAL_SETTLE_SECONDS).timeout
	for round_index: int in range(PROOF_ROUNDS):
		await create_timer(INITIAL_SETTLE_SECONDS).timeout
		_capture_scene.call("_on_pass_turn_pressed")
		var idle: int = 0
		var frames: int = 0
		while idle < CLIP_IDLE_FRAMES and frames < CLIP_SETTLE_LIMIT_FRAMES:
			await process_frame
			_sample_hidden(samples)
			frames += 1
			idle = 0 if bool(_capture_scene.get("_animation_lock")) else idle + 1
		_check(frames < CLIP_SETTLE_LIMIT_FRAMES, "Combat resolver timed out at round %d" % round_index)
	# Open every bar on the same settled fight and collect exact shown geometry.
	for unit: Dictionary in _capture_board._hud_layout_units():
		_capture_board.plate_visibility.set_external(str(unit["key"]), true, "fel62_proof")
	await create_timer(INITIAL_SETTLE_SECONDS).timeout
	for frame: int in range(SHOWN_FRAMES):
		await process_frame
		(samples["shown"] as Array).append(_sample_shown())
	var output := FileAccess.open(_capture_output.path_join("geometry.json"), FileAccess.WRITE)
	_check(output != null, "Open geometry.json")
	if output != null: output.store_string(JSON.stringify(samples, "\t", true, true))
	print("FEL62 FIGHT hidden=%d orphans=%d worst_home=%.3f worst_seat=%.3f pillar_guard_frames=%d" % [
		samples["hidden"], samples["orphans"], samples["worst_home"], samples["worst_seat"], samples["pillar_guard_frames"]])

func _sample_hidden(samples: Dictionary) -> void:
	var step: Dictionary = _capture_scene._hero_facing.enemy_step
	if step.get("action_type") == "guard_ally" and _beside_pillar(step.get("tile", Vector2i(-1, -1))):
		samples["pillar_guard_frames"] += 1
	for unit: Dictionary in _capture_board._hud_layout_units():
		if not _has_board_hud(unit) or _capture_board._plate_opacity(unit) != 0.0: continue
		var home: Rect2 = _capture_board._unit_health_bar_rect(unit, _capture_board._unit_center(unit))
		var group: Dictionary = _capture_board._status_plate_layout.resolve(_capture_board, unit, home)
		var rects: Array[Rect2] = group["defense_rects"]
		if rects.is_empty(): continue
		var row: Rect2 = _capture_board._rects_bounds(rects)
		var home_distance: float = row.get_center().distance_to(home.get_center())
		var seat: Vector2 = home.get_center() + (group.get("hidden_badge_offset", Vector2.ZERO) as Vector2)
		var seat_distance: float = row.get_center().distance_to(seat)
		samples["hidden"] += 1
		samples["worst_home"] = maxf(samples["worst_home"], home_distance)
		samples["worst_seat"] = maxf(samples["worst_seat"], seat_distance)
		if home_distance > home.size.y or seat_distance > ORPHAN_TOLERANCE:
			samples["orphans"] += 1

func _sample_shown() -> Dictionary:
	var shown: Dictionary = {}
	for unit: Dictionary in _capture_board._hud_layout_units():
		if not _has_board_hud(unit): continue
		_check(_capture_board._plate_opacity(unit) == 1.0, "Shown sample taken before fade-in settled")
		var home: Rect2 = _capture_board._unit_health_bar_rect(unit, _capture_board._unit_center(unit))
		var group: Dictionary = _capture_board._status_plate_layout.resolve(_capture_board, unit, home)
		var frame: Rect2 = group["frame"]
		var rects: Array[Rect2]
		rects.append(frame)
		rects.append_array(group["defense_rects"])
		shown[unit["key"]] = rects.map(func(rect: Rect2) -> Array: return [rect.position.x, rect.position.y, rect.size.x, rect.size.y])
	return shown

func _has_board_hud(unit: Dictionary) -> bool:
	return str(unit.get("role", "")) in ["player", "enemy", "illusion"] and not bool(unit.get("boss_bar", false)) and not bool(unit.get("death_animation", false)) and _capture_board._umbra_actor_clip_for_unit(unit).is_empty()

func _beside_pillar(tile: Vector2i) -> bool:
	var grid: Array = _capture_board.combat_state.get("grid", [])
	for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var next: Vector2i = tile + direction
		if _capture_board._tile_in_grid(grid, next) and grid[next.y][next.x] == "pillar":
			return true
	return false
