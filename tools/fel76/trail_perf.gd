extends SceneTree
## Headless CPU timings and byte comparison against the accepted input packets.
const CandidateLayer = preload("res://scripts/strike_trail_layer.gd")
const CandidateEnemy = preload("res://scripts/enemy_strike_trail.gd")
const Lines = preload("res://scripts/pixel_fx_lines.gd")
const Pixel = preload("res://scripts/pixel_fx_layer.gd")
const Claws = preload("res://scripts/enemy_claw_marks.gd")
const TypedArrays = preload("res://scripts/typed_arrays.gd")
const Fixture = preload("res://tests/helpers/enemy_strike_fixture.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const GridSize := Vector2i(1920, 1080)
const SOURCE_TRIALS := 32
const KERNEL_TRIALS := 32
const HARNESS_POSES := 36
const CLIP_TRIALS := 1024
var _timings: Dictionary
var _errors: Array[String]

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 4:
		push_error("Expected a census corpus, accepted layer script, accepted enemy script, and output JSON path")
		quit(2)
		return
	var base_layer: Script = load(args[1])
	var base_enemy: Script = load(args[2])
	root.size = GridSize
	root.content_scale_size = GridSize
	var board: Control = Board.new()
	board.size = Vector2(GridSize)
	root.add_child(board)
	await process_frame
	board.set_process(false)
	_enemy_source(board, base_enemy)
	board.queue_free()
	await process_frame
	_clip_commands(base_layer)
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	var compared: int = 0
	var cases: int = 0
	for file: String in DirAccess.get_files_at(args[0]):
		if not file.ends_with("-pixels.bin"): continue
		var input := FileAccess.open(args[0].path_join(file), FileAccess.READ)
		var packets: Array = input.get_var()
		input.close()
		cases += 1
		for packet: Dictionary in packets:
			if not _compare_packet(file, packet, base_layer, digest):
				_errors.append("%s frame %s layer %s" % [file, packet["frame"], packet["layer"]])
			compared += 1
	var totals: Dictionary
	for key: String in _timings:
		var values: Array = _timings[key]
		values.sort()
		totals[key] = {"n": values.size(), "median_us": values[values.size() / 2],
			"p95_us": values[ceili(0.95 * values.size()) - 1], "max_us": values.back()}
	var report := FileAccess.open(args[3], FileAccess.WRITE)
	report.store_string(JSON.stringify({"cases": cases, "packets": compared, "sha256": digest.finish().hex_encode(),
		"timings": totals, "errors": _errors}, "\t"))
	report.close()
	for error: String in _errors: push_error(error)
	var passed: bool = _errors.is_empty() and compared > 0
	print("FEL76 PIXEL IDENTITY %s: %d census cases, %d painter packets | %s" % [
		"PASS" if passed else "FAIL", cases, compared, args[3]])
	quit(0 if passed else 1)

func _compare_packet(case_name: String, packet: Dictionary, base_layer: Script, digest: HashingContext) -> bool:
	var batches: Array[Dictionary] = TypedArrays.dictionaries(packet["batches"])
	var cells: Transform2D = packet["cells"]
	var screen: Transform2D = packet["screen"]
	var grid: int = packet["grid"]
	var cutoff: float = batches[0].get("knee_y", INF)
	var knee: float = INF
	if not is_inf(cutoff):
		var screen_point: Vector2 = screen * Vector2(0, cutoff)
		screen_point.y = floorf(screen_point.y)
		knee = (cells * Vector2(0, (screen.affine_inverse() * screen_point).y)).y
	var ramp: PackedColorArray = Pixel.trail_palette(packet["ramp"])
	var style: Dictionary = Pixel.style()
	var shape: String = batches[0]["shape"]
	var profile: Dictionary = {}
	if shape in ["crescent", "streak"]:
		var start: int = Time.get_ticks_usec()
		profile = Lines.trail_profile(batches[0], cells, style["alpha_floor"], Pixel.trail_thresholds(), style["trail_shape"])
		_record("profile_raster", Time.get_ticks_usec() - start)
	var has_glint: bool = batches.any(func(batch: Dictionary) -> bool: return batch["shape"] == "glint")
	var phase: String = ("contact" if has_glint else "no_contact") if shape == "claws" else shape
	var base_glint: Dictionary = base_layer.glint_cells(batches, cells, ramp)
	var candidate_glint: Dictionary = CandidateLayer.glint_cells(batches, cells, ramp)
	var base_clip: bool = not is_inf(knee) and base_layer.has_painted_trail_above(batches, cells, knee, profile)
	var candidate_clip: bool = not is_inf(knee) and CandidateLayer.has_painted_trail_above(batches, cells, knee, profile)
	_time_packet(batches, cells, ramp, knee, profile, phase, base_layer)
	var base_bytes: PackedByteArray = _pixel_bytes(case_name, base_clip, knee, grid, base_glint)
	var candidate_bytes: PackedByteArray = _pixel_bytes(case_name, candidate_clip, knee, grid, candidate_glint)
	digest.update(candidate_bytes)
	return base_bytes == candidate_bytes

static func _pixel_bytes(case_name: String, clipped: bool, knee: float, grid: int, glint: Dictionary) -> PackedByteArray:
	# A full-width horizontal clip is determined by its pixel row. Each glint
	# cell is an opaque authored ramp color at a grid-aligned pixel position.
	var pixels: Array
	var keys: Array = glint.keys()
	keys.sort()
	for key: Vector2i in keys:
		pixels.append([key * grid, glint[key].to_rgba32()])
	return var_to_bytes([case_name, roundi(knee * grid) if clipped else -1, grid, pixels])

func _time_packet(batches: Array[Dictionary], cells: Transform2D, ramp: PackedColorArray,
		knee: float, profile: Dictionary, phase: String, base_layer: Script) -> void:
	for side: String in ["base", "candidate"] if int(_timings.get("profile_raster", []).size()) % 2 == 0 else ["candidate", "base"]:
		var implementation: Script = base_layer if side == "base" else CandidateLayer
		var start: int = Time.get_ticks_usec()
		for index: int in KERNEL_TRIALS: implementation.glint_cells(batches, cells, ramp)
		_record("glint_" + phase + "_" + side, float(Time.get_ticks_usec() - start) / KERNEL_TRIALS)
		if is_inf(knee): continue
		start = Time.get_ticks_usec()
		for index: int in KERNEL_TRIALS: implementation.has_painted_trail_above(batches, cells, knee, profile)
		_record("knee_" + phase + "_" + side, float(Time.get_ticks_usec() - start) / KERNEL_TRIALS)

func _clip_commands(base_layer: Script) -> void:
	for side: String in ["base", "candidate"]:
		var light: Node2D = (base_layer if side == "base" else CandidateLayer).new()
		root.add_child(light)
		light.call("_set_knee_clip", 500.0)
		var start: int = Time.get_ticks_usec()
		for i: int in CLIP_TRIALS: light.call("_set_knee_clip", 500.0)
		_record("clip_held_" + side, float(Time.get_ticks_usec() - start) / CLIP_TRIALS)
		light.free()

func _enemy_source(board: Control, base_enemy: Script) -> void:
	for delta: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
		var state: Dictionary = Fixture.state("warden", delta)
		var effect: Dictionary = Fixture.effect("warden", state)
		var before: float = 15.0 / HARNESS_POSES
		var contact: float = 16.0 / HARNESS_POSES
		for trial: int in SOURCE_TRIALS:
			var results: Dictionary
			for side: String in ["base", "candidate"] if trial % 2 == 0 else ["candidate", "base"]:
				var implementation: Script = base_enemy if side == "base" else CandidateEnemy
				var trail: RefCounted = implementation.new()
				for take: String in ["cold", "repeat"]:
					hero_cleanup(board, state)
					_present_warden(board, state, effect, before)
					trail.prepare(board, effect, before)
					_present_warden(board, state, effect, contact)
					var start: int = Time.get_ticks_usec()
					var batches: Array[Dictionary] = trail.prepare(board, effect, contact)
					_record("warden_replay_" + take + "_" + side, Time.get_ticks_usec() - start)
					if take == "cold": results[side] = var_to_bytes(batches)
			if results["base"] != results["candidate"]:
				_errors.append("Warden replay differs at %s" % delta)

static func hero_cleanup(board: Control, state: Dictionary) -> void:
	board.set_combat_state(state)

static func _present_warden(board: Control, state: Dictionary, effect: Dictionary, phase: float) -> void:
	board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {},
		Fixture.presentation("warden", state, effect, phase))

func _record(key: String, value: float) -> void:
	if not _timings.has(key): _timings[key] = []
	_timings[key].append(value)
