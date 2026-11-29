extends Node2D
## Measure one actual renderer with the packed front and rear rig assets.
const Dragon = preload("res://scripts/iskaldra_cutout/renderer.gd")
const Source = preload("res://scripts/dragon_body_fx/source.gd")
const TIMEOUT_MSEC: int = 10000
const FRAME_LIMIT_USEC: int = 4000
const READ_FREES: int = 20
const READ_TARGET_MAX: int = 16
const FREE_LIMIT_USEC: int = 1000000
const SEED: int = 42

func _ready() -> void:
	_run.call_deferred()

func _unit_texture_draw_rect(_unit: Dictionary, _center: Vector2) -> Rect2:
	return Rect2()

func _run() -> void:
	if OS.get_cmdline_user_args().has("--free-during-reads"):
		get_tree().quit(int(not await _free_during_reads()))
		return
	await get_tree().process_frame
	var renderer := Dragon.new()
	var start: int = Time.get_ticks_usec()
	add_child(renderer)
	var mount_usec: int = Time.get_ticks_usec() - start
	renderer.set_process(false)
	var fx = renderer.body_fx
	if fx == null:
		get_tree().quit(1)
		return
	# The next signal runs before its frame's process callbacks.
	await get_tree().process_frame
	var mount_reads: int = Source.drr03_reads
	print("DRR03 MOUNT_FRAME_READS=%d" % mount_reads)
	var mount_read_usec: int = Source.drr03_total_usec
	var mount_read_max: int = Source.drr03_max_usec
	var deadline: int = Time.get_ticks_msec() + TIMEOUT_MSEC
	while not fx.bind_when_ready() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if fx.frames.size() != 2 or Source.drr03_failed != 0:
		push_error("DRR03 could not bind both packed rig facings")
		get_tree().quit(1)
		return
	print("DRR03 MOUNT mount_frame_reads=%d mount_read_ms=%.3f mount_max_read_ms=%.3f fx_setup_ms=%.3f renderer_mount_ms=%.3f raw_png_reads=%d compressed_reads=%d read_frames=%d" % [
		mount_reads, mount_read_usec / 1000.0, mount_read_max / 1000.0, Source.drr03_setup_usec / 1000.0,
		mount_usec / 1000.0, Source.drr03_raw_reads, Source.drr03_reads - Source.drr03_raw_reads, Source.drr03_frames.size()])
	var row: String = "DRR03 MOUNT reads=%d total_ms=%.3f max_read_ms=%.3f" % [
		Source.drr03_reads, Source.drr03_total_usec / 1000.0, Source.drr03_max_usec / 1000.0]
	var passed: bool = Source.drr03_reads > 0
	if OS.get_cmdline_user_args().has("--sliced"):
		var setup_frame_usec: int = Source.drr03_setup_usec + int(Source.drr03_bake_usec.get(Source.drr03_setup_frame, 0))
		var peak: int = maxi(setup_frame_usec, Source.drr03_bake_usec.values().max())
		passed = passed and mount_reads == 0 and Source.drr03_frames.size() > 1 and peak <= FRAME_LIMIT_USEC
		row += " max_frame_ms=%.3f %s" % [peak / 1000.0, "PASS" if passed else "FAIL"]
	print(row)
	get_tree().quit(int(not passed))

func _free_during_reads() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var previous_cache: RefCounted
	var max_usec: int
	for index: int in READ_FREES:
		var prior_reads: int = Source.drr03_reads
		var renderer := Dragon.new()
		add_child(renderer)
		renderer.set_process(false)
		var fx = renderer.body_fx
		if fx == null or fx._cache_entry == previous_cache: return false
		var target: int = rng.randi_range(1, READ_TARGET_MAX)
		var deadline: int = Time.get_ticks_msec() + TIMEOUT_MSEC
		while Source.drr03_reads < prior_reads + target and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		var count: int = Source.drr03_reads - prior_reads
		var task: int = fx._cache_entry.task
		var pending: bool = not fx.bind_when_ready() and task < 0 and count >= target
		previous_cache = fx._cache_entry
		var start: int = Time.get_ticks_usec()
		renderer.free()
		var elapsed: int = Time.get_ticks_usec() - start
		max_usec = maxi(max_usec, elapsed)
		print("DRR03 read_free index=%d reads=%d task=%d elapsed_us=%d" % [index, count, task, elapsed])
		if not pending or previous_cache.get("inputs") != null: return false
	var passed: bool = max_usec <= FREE_LIMIT_USEC
	print("DRR03 read_free frees=%d max_free_us=%d %s" % [READ_FREES, max_usec, "PASS" if passed else "FAIL"])
	return passed
