extends SceneTree
## Reproduce the late reduced-motion bind and seeded idle from the review.
const Dragon = preload("res://scripts/iskaldra_cutout/renderer.gd")
const SEED: int = 42
const TICK: float = 1.0 / 60.0
const FRAMES: int = 600
const BIND_TIMEOUT_MSEC: int = 10000

class Board extends Node2D:
	var body_rect := Rect2(0, 0, 512, 512)

	func _unit_texture_draw_rect(_unit: Dictionary, _center: Vector2) -> Rect2:
		return body_rect

	func _unit_center(_unit: Dictionary) -> Vector2:
		return Vector2.ZERO

	func _visible_units() -> Array[Dictionary]:
		var units: Array[Dictionary] = [{"key": "enemy_1"}]
		return units

	func _tile_width() -> float:
		return 64.0

	func world_position_for_tile(_tile: Vector2i) -> Vector2:
		return Vector2.ZERO

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var before: bool = OS.get_cmdline_user_args().has("--before")
	var board := Board.new()
	root.add_child(board)
	var dragon := Dragon.new()
	dragon.name = "IskaldraCutout_1"
	board.add_child(dragon)
	dragon.set_process(false)
	dragon.present({}, true, true)
	var fx = dragon.body_fx
	# Acknowledge the first rest draw before binding.
	fx._display._sync_body()
	var initially_unbound: bool = fx._materials.is_empty() and dragon.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED
	var deadline: int = Time.get_ticks_msec() + BIND_TIMEOUT_MSEC
	var task: int = fx._cache_entry.task
	while (task < 0 or not WorkerThreadPool.is_task_completed(task)) and Time.get_ticks_msec() < deadline:
		await process_frame
		task = fx._cache_entry.task
	if task < 0 or not WorkerThreadPool.is_task_completed(task):
		push_error("DRR03 bake readiness timed out")
		quit(1)
		return
	fx.on_board_frame(TICK)
	dragon.present({}, true, true)
	var mode: int = dragon.viewport.render_target_update_mode
	var reduced_ok: bool = initially_unbound and fx._materials.size() > 0 and is_equal_approx(fx.level, 0.46875)
	for material: ShaderMaterial in fx._materials:
		reduced_ok = reduced_ok and is_equal_approx(material.get_shader_parameter("level"), fx.level)
	var expected: int = SubViewport.UPDATE_DISABLED if before else SubViewport.UPDATE_ONCE
	reduced_ok = reduced_ok and mode == expected
	print("DRR03 reduced mode=%d materials=%d glow=%.5f" % [mode, fx._materials.size(), fx.level])
	if not before:
		fx._display._sync_body()
		fx.on_board_frame(TICK)
		reduced_ok = reduced_ok and dragon.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED

	dragon.present({}, false, true)
	fx.rng.seed = SEED
	fx.on_board_frame(TICK)
	var repeats: int = 0
	var nonempty: int = 0
	for frame: int in FRAMES:
		var previous: Dictionary = fx._cells.duplicate()
		fx._display.render_target_update_mode = SubViewport.UPDATE_DISABLED
		fx.on_board_frame(TICK)
		if not previous.is_empty() and not fx._cells.is_empty():
			nonempty += 1
			if previous == fx._cells and fx._display.render_target_update_mode == SubViewport.UPDATE_ONCE:
				repeats += 1
	print("DRR03 idle identical_reissues=%d/%d nonempty_pairs=%d" % [repeats, FRAMES, nonempty])
	var placement_ok: bool = true
	if not before:
		if fx._cells.is_empty():
			placement_ok = false
		else:
			# Submit the same cells after moving their canvas placement. Then
			# disable the effect and prove the outstanding draw commands clear.
			fx._display.render_target_update_mode = SubViewport.UPDATE_DISABLED
			fx._canvas_from_world.origin.x += 1.0
			fx._request_draw()
			placement_ok = fx._display.render_target_update_mode == SubViewport.UPDATE_ONCE
			fx._display.render_target_update_mode = SubViewport.UPDATE_DISABLED
			dragon.present({}, false, false)
			placement_ok = placement_ok and not fx._had_cells and fx._display.render_target_update_mode == SubViewport.UPDATE_ONCE
	print("DRR03 particle placement_and_clear=%s" % ("skip" if before else ("PASS" if placement_ok else "FAIL")))
	dragon.present({}, false, true)
	var stopped_time: float = fx.time
	await process_frame
	await process_frame
	var timer_ok: bool = fx.time == stopped_time
	dragon.set_process(true)
	await process_frame
	await process_frame
	timer_ok = timer_ok and fx.time > stopped_time
	print("DRR03 mounted clock=%s" % ("PASS" if timer_ok else "FAIL"))
	board.free()
	quit(int(not (reduced_ok and nonempty > 0 and repeats == (12 if before else 0) and placement_ok and timer_ok)))
