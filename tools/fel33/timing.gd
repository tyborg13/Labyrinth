extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Timing = preload("res://tools/fel31/timing_section.gd")
const FRAME_SIZE := Vector2i(1920, 1080)
const SAMPLES := 600
const SETTLE_FRAMES := 60
const PAIR_WAIT_MSEC := 120_000
const PAIR_POLL_MSEC := 10

func _initialize() -> void:
	Runtime.apply_from_environment()
	_start.call_deferred()


func _start() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(1)
		return
	var file := FileAccess.open(args[0], FileAccess.READ)
	if file == null:
		quit(1)
		return
	var fixture: Dictionary = file.get_var()
	var board: Control = Board.new()
	root.content_scale_size = FRAME_SIZE
	root.size = FRAME_SIZE
	root.add_child(board)
	board.size = FRAME_SIZE
	var started: int = Time.get_ticks_usec()
	board.set_combat_state(fixture["state"], fixture["moves"], fixture["attacks"], fixture["selected"],
		"", "", fixture["exit_tiles"], fixture["exit_icons"], fixture["presentation"])
	for frame: int in SETTLE_FRAMES: await process_frame
	var overlay: Node = board.get("_occlusion_silhouettes")
	var branch: bool = OS.get_environment("FEL31_SIDE") == "branch"
	var layer: Node = overlay.get("_unit_attacks") if branch else null
	var windows: int = layer.tiles.size() if is_instance_valid(layer) else 0
	if (branch and windows != int(fixture["windows"])) or board._tile_width() <= 0.0:
		print("FEL33 timing fixture expected=%d actual=%d tile_width=%.2f" % [fixture["windows"], windows, board._tile_width()])
		push_error("FEL33 timing fixture did not reproduce checker paint")
		quit(1)
		return
	print("FEL33 TIMING READY key=%s windows=%d setup_ms=%.3f" % [fixture["key"], windows, (Time.get_ticks_usec() - started) / 1000.0])
	var before: int = overlay.coverage_builds
	for frame: int in SAMPLES: await process_frame
	var idle: int = overlay.coverage_builds - before
	if is_instance_valid(layer) and layer.is_processing():
		push_error("FEL33 unit checker still processing during idle")
		quit(1)
		return
	var batch_size: int = int(OS.get_environment("FEL33_TIMING_BATCH"))
	if batch_size <= 0 or SAMPLES % batch_size != 0 or not OS.has_environment("FEL33_TIMING_BARRIER"):
		push_error("FEL33 invalid timing batch size")
		quit(1)
		return
	var rebuild: Array[int]
	var paint: Array[int]
	var paint_frames: int = 0
	Timing.active = true
	for frame: int in SAMPLES:
		var batch: int = int(frame / float(batch_size))
		if frame % batch_size == 0 and not _paired_start(batch):
			push_error("FEL33 timed out waiting for timing batch %d" % batch)
			quit(1)
			return
		Timing.frame_usec = 0
		started = Time.get_ticks_usec()
		overlay.invalidate()
		overlay.sync_coverage()
		rebuild.append(Time.get_ticks_usec() - started)
		await process_frame
		paint.append(Timing.frame_usec)
		if Timing.frame_usec > 0: paint_frames += 1
		if (frame + 1) % batch_size == 0:
			var done := FileAccess.open(_batch_path(batch) + ".done", FileAccess.WRITE)
			if done == null:
				quit(1)
				return
			done.close()
	Timing.active = false
	rebuild.sort()
	paint.sort()
	print("FEL33 TIMING key=%s windows=%d frames=%d idle=%d rebuild_p50=%.3f rebuild_p99=%.3f paint_p50=%.3f paint_p99=%.3f paint_frames=%d" %
		[fixture["key"], windows, SAMPLES, idle, _percentile(rebuild, 0.50), _percentile(rebuild, 0.99),
			_percentile(paint, 0.50), _percentile(paint, 0.99), paint_frames])
	quit()


static func _batch_path(batch: int) -> String:
	return "%s.%d" % [OS.get_environment("FEL33_TIMING_BARRIER"), batch]


static func _paired_start(batch: int) -> bool:
	var barrier: String = _batch_path(batch)
	var ready := FileAccess.open(barrier + ".ready", FileAccess.WRITE)
	if ready == null: return false
	ready.close()
	var deadline: int = Time.get_ticks_msec() + PAIR_WAIT_MSEC
	while not FileAccess.file_exists(barrier + ".go"):
		if Time.get_ticks_msec() >= deadline: return false
		OS.delay_msec(PAIR_POLL_MSEC)
	return true


static func _percentile(samples: Array[int], p: float) -> float:
	return float(samples[ceili(p * samples.size()) - 1]) / 1000.0
