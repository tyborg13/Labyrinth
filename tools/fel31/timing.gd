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
	var windows: int = overlay._content_tiles.size()
	var branch: bool = OS.get_environment("FEL31_SIDE") == "branch"
	if (branch and windows != int(fixture["windows"])) or board._tile_width() <= 0.0:
		print("FEL31 timing fixture expected=%d actual=%d tile_width=%.2f" % [fixture["windows"], windows, board._tile_width()])
		push_error("FEL31 timing fixture did not reproduce checker paint")
		quit(1)
		return
	print("FEL31 TIMING READY key=%s windows=%d setup_ms=%.3f" % [fixture["key"], windows, (Time.get_ticks_usec() - started) / 1000.0])
	var before: int = overlay.coverage_builds
	for frame: int in SAMPLES: await process_frame
	var idle: int = overlay.coverage_builds - before
	if not _paired_start():
		push_error("FEL31 timed out waiting for the paired measurement")
		quit(1)
		return
	var rebuild: Array[int]
	var paint: Array[int]
	var paint_frames: int = 0
	Timing.active = true
	for frame: int in SAMPLES:
		Timing.frame_usec = 0
		started = Time.get_ticks_usec()
		overlay.invalidate()
		overlay.sync_coverage()
		rebuild.append(Time.get_ticks_usec() - started)
		await process_frame
		paint.append(Timing.frame_usec)
		if Timing.frame_usec > 0: paint_frames += 1
	Timing.active = false
	rebuild.sort()
	paint.sort()
	print("FEL31 TIMING key=%s windows=%d frames=%d idle=%d rebuild_p50=%.3f rebuild_p99=%.3f paint_p50=%.3f paint_p99=%.3f paint_frames=%d" %
		[fixture["key"], windows, SAMPLES, idle, _percentile(rebuild, 0.50), _percentile(rebuild, 0.99),
			_percentile(paint, 0.50), _percentile(paint, 0.99), paint_frames])
	quit(0 if windows == 0 or paint_frames == SAMPLES else 1)


static func _paired_start() -> bool:
	var barrier: String = OS.get_environment("FEL31_TIMING_BARRIER")
	if barrier.is_empty(): return true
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
