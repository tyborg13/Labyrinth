extends SceneTree
## Deterministic witnesses against the production board and rig resources.
const Board = preload("res://scripts/combat_board_view.gd")
const Fx = preload("res://scripts/dragon_body_fx/layer.gd")
const ApprovedFx = preload("res://tools/dfx02/approved_fx.gd")
const Source = preload("res://scripts/dragon_body_fx/source.gd")
const Pool = preload("res://scripts/dragon_body_fx/pools.gd")
const Surface = preload("res://scripts/dragon_body_fx/surface.gd")
const Fixture = preload("res://tests/suites/vyraketh_cutout_suite.gd")
const SEED: int = 20261127
const TICK: float = 1.0 / 60.0
const WARMUP_TICKS: int = 180
const SAMPLE_TICKS: int = 7200
const BIND_FRAME_LIMIT: int = 600
const TOLERANCE: float = 0.30
const BONE_SHIFT := Vector2(13, -7)
const ATLAS_WIDTH: int = 640
const ATLAS_MARGIN: int = 4
const DEFAULT_OUT: String = "/private/tmp/labyrinth_codex/dfx-02/witness"

var _out: String
var _failed: bool
var _report: Dictionary

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var index: int = args.find("--out")
	_out = args[index + 1] if index >= 0 and index + 1 < args.size() else DEFAULT_OUT
	if DirAccess.make_dir_recursive_absolute(_out) != OK:
		push_error("Could not create witness directory " + _out)
		quit(1)
		return
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = root.size
	ApprovedFx.include_held(PackedStringArray(["vyraketh", "zekarion", "iskaldra"]))
	for dragon: String in ["vyraketh", "zekarion", "iskaldra"]:
		await _check_dragon(dragon)
	# dfx-03 declared Tharokh. Keep an undeclared rig for this negative case.
	var definitions: Dictionary = Fx.Data.data["dragons"]
	var tharokh: Variant = definitions.get("tharokh")
	definitions.erase("tharokh")
	var other: Board = _board()
	_submit(other, _state("tharokh"), {})
	var renderer: Node = other.unit_cutout_renderer(_unit("tharokh"))
	_check(renderer != null and renderer.body_fx == null, "Undeclared dragon allocates no FX node")
	other.free()
	if tharokh != null: definitions["tharokh"] = tharokh
	print("DFX-02 UNDECLARED: Tharokh fixture has no FX node")
	var path: String = _out.path_join("witness.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "Write witness report")
	if file != null:
		file.store_string(JSON.stringify(_report, "\t"))
		file.close()
		print(path)
	print("DFX-02 WITNESS: %s" % ("FAIL" if _failed else "PASS"))
	quit(int(_failed))

func _check_dragon(dragon: String) -> void:
	var board: Board = _board()
	var state: Dictionary = _state(dragon)
	var now: int = Time.get_ticks_usec()
	_submit(board, state, {})
	var first: int = Time.get_ticks_usec() - now
	var renderer: Node = board.unit_cutout_renderer(_unit(dragon))
	if not _check(renderer != null and renderer.body_fx != null, dragon + " has an FX node"):
		board.free()
		return
	var fx: Fx = renderer.body_fx
	renderer.set_process(false)
	var frame: int = 0
	var bind_started: int = Time.get_ticks_usec()
	var bound: bool = fx.bind_when_ready()
	while not bound and frame < BIND_FRAME_LIMIT:
		frame += 1
		await process_frame
		bind_started = Time.get_ticks_usec()
		bound = fx.bind_when_ready()
	var bind_cold: int = Time.get_ticks_usec() - bind_started
	var ready: int = bind_started - now
	if not _check(bound, dragon + " source worker completed"):
		board.free()
		return
	var report: Dictionary = {"views": {}}
	for facing: String in ["front", "rear"]:
		var normal: Vector2i = Vector2i.DOWN if facing == "front" else Vector2i.UP
		renderer.present({"clip": "walk", "direction": normal}, false)
		report["views"][facing] = _check_view(dragon, facing, fx)
		_check_body_motion(fx, facing, normal)
	_check_states(board, state, renderer)
	board.free()
	await process_frame
	board = _board()
	now = Time.get_ticks_usec()
	_submit(board, state, {})
	var later: int = Time.get_ticks_usec() - now
	renderer = board.unit_cutout_renderer(_unit(dragon))
	renderer.set_process(false)
	fx = renderer.body_fx
	now = Time.get_ticks_usec()
	_check(fx.bind_when_ready(), dragon + " cache immediately rebinds")
	var bind_warm: int = Time.get_ticks_usec() - now
	var perf: Dictionary = {"first_submit_us": first, "later_submit_us": later,
		"first_bind_us": bind_cold, "later_bind_us": bind_warm, "source_worker_us": fx._cache_entry.source.elapsed_usec,
		"first_source_ready_us": ready}
	report["perf"] = perf
	_report[dragon] = report
	print("DFX-02 START %s %s" % [dragon, JSON.stringify(perf)])
	board.free()
	await process_frame

func _check_view(dragon: String, facing: String, fx: Fx) -> Dictionary:
	var coverage: Dictionary
	var total: int = 0
	var surfaces: Array[Surface] = fx.frames[facing]["surfaces"]
	for surface: Surface in surfaces:
		coverage[surface.part.name] = surface.part.keys.size()
		total += surface.part.keys.size()
		if surface.part.mask != null: _check_mask(surface.part)
	print("DFX-02 KEY %s/%s total=%d %s" % [dragon, facing, total, JSON.stringify(coverage)])
	var path: String = _out.path_join("%s-%s-keys.png" % [dragon, facing])
	var atlas: Dictionary = _atlas(surfaces, path)
	print(path)
	var pools: Array[Pool] = fx.frames[facing]["pools"]
	var report: Dictionary = {"coverage": coverage, "total": total, "overlay": path, "atlas": atlas, "systems": {}}
	fx.rng.seed = SEED
	fx.reset_particles()
	var totals := PackedInt32Array()
	totals.resize(fx.systems.size())
	var times := PackedInt32Array()
	var peak: int = 0
	for tick: int in WARMUP_TICKS + SAMPLE_TICKS:
		var start: int = Time.get_ticks_usec()
		fx.on_board_frame(TICK)
		var elapsed: int = Time.get_ticks_usec() - start
		if tick < WARMUP_TICKS: continue
		times.append(elapsed)
		var total_live: int = 0
		for i: int in fx.systems.size():
			var count: int = fx.systems[i].alive.size()
			totals[i] += count
			total_live += count
		peak = maxi(peak, total_live)
	_check_grid(fx)
	times.sort()
	var cpu: Dictionary = {"mean_us": float(_sum(times)) / times.size(),
		"p95_us": times[floori(times.size() * 0.95)], "peak_live": peak}
	_check(peak <= Fx.MAX_LIVE, "Live cap for " + dragon)
	report["frame_cpu"] = cpu
	print("DFX-02 FRAME %s/%s %s" % [dragon, facing, JSON.stringify(cpu)])
	for i: int in fx.systems.size():
		var config: Dictionary = fx.systems[i].config
		var available: Dictionary = {"key": Pool.size_of(pools[i].key), "upper_edge": Pool.size_of(pools[i].edge), "inside": Pool.size_of(pools[i].inside)}
		var observed: float = float(totals[i]) / SAMPLE_TICKS
		var life: Variant = config["life"]
		var mean_life: float = (float(life[0]) + float(life[1])) * 0.5 if life is Array else float(life)
		var expected: float = float(config["rate"]) * mean_life
		var label: String = "%s/%s/%s" % [dragon, facing, config["name"]]
		if int(available["inside"]) + int(available["key"]) + int(available["upper_edge"]) > 0:
			_check(absf(observed - expected) <= expected * TOLERANCE, label + " steady-state count")
		else:
			_check(observed == 0.0, label + " empty pool falls silent")
		report["systems"][config["name"]] = {"pools": available, "mean": observed, "expected": expected}
		print("DFX-02 LIVE %s %.3f / %.3f %s" % [label, observed, expected, JSON.stringify(available)])
	return report

func _check_mask(part: Source.Part) -> void:
	var key_pixels: int = 0
	for y: int in part.size.y:
		for x: int in part.size.x:
			var value: float = part.mask.get_pixel(x, y).r
			if value > 0.75:
				key_pixels += 1
			elif value > 0.25:
				_check(((x + y + part.bind_offset.x + part.bind_offset.y) & 1) == 0, part.name + " halo uses checkerboard cells")
	_check(key_pixels == part.keys.size(), part.name + " shader mask matches the keyed pool")

func _check_grid(fx: Fx) -> void:
	var board: Board = fx.renderer.get_parent()
	var unit: Dictionary
	for actor: Dictionary in board._visible_units():
		if actor.get("key") == "enemy_1":
			unit = actor
			break
	var rect: Rect2 = board._unit_texture_draw_rect(unit, board._unit_center(unit))
	var pixel_size: Vector2 = fx._canvas_from_world.basis_xform(fx._board_cell)
	var board_scale: Vector2 = board.get_global_transform_with_canvas().get_scale().abs()
	var screen_size: Vector2 = pixel_size * rect.size / Vector2(fx._viewport.size) * board_scale
	_check(screen_size.is_equal_approx(Vector2(2, 2)), "Board placement submits two-pixel cells at 1080p")

func _check_body_motion(fx: Fx, facing: String, direction: Vector2i) -> void:
	var pools: Array[Pool] = fx.frames[facing]["pools"]
	var found: bool = false
	for pool: Pool in pools:
		var source_sets: Array = [pool.key, pool.inside, pool.edge]
		for source_set: Array in source_sets:
			for source: Pool.Pool in source_set:
				if not source.surface.paint.is_visible_in_tree(): continue
				var surface: Surface = source.surface
				var cell: Vector2i = surface.part.cell(source.cells[0])
				var before: Vector2 = surface.canvas_point(cell, surface.pose())
				var rig: Node2D = fx.renderer.rigs[facing]
				var root_bone: Bone2D = rig.skeleton.get_bone(0)
				var start: Vector2 = root_bone.position
				root_bone.position += BONE_SHIFT
				var after: Vector2 = surface.canvas_point(cell, surface.pose())
				root_bone.position = start
				_check((after - before).is_equal_approx(BONE_SHIFT), facing + " source follows the moved bone")
				fx.renderer.present({"clip": "walk", "direction": Vector2i(direction.y, 0)}, false)
				var mirrored: Vector2 = surface.canvas_point(cell, surface.pose())
				_check(is_equal_approx(before.x + mirrored.x, 511.0) and is_equal_approx(before.y, mirrored.y),
					facing + " source follows the reflected rig")
				found = true
				break
			if found: break
		if found: break
	_check(found, facing + " has a source to move")

func _check_states(board: Board, state: Dictionary, renderer: Node) -> void:
	var fx: Fx = renderer.body_fx
	var glow: Dictionary = fx.definition_data["glow"]
	var expected: float = float(glow["amp"]) * (float(glow["floor"]) + (1.0 - float(glow["floor"])) * 0.5)
	_submit(board, state, {"reduced_motion": true})
	for tick: int in 90:
		fx.on_board_frame(TICK)
		_check(is_equal_approx(fx.level, expected) and fx._cells.is_empty(), "Reduced motion has steady glow and no drawn cells")
	for system: Fx.ParticleSystem in fx.systems:
		_check(system.alive.is_empty(), "Reduced motion has zero live particles")
	_submit(board, state, {})
	var burrowed: Dictionary = state.duplicate(true)
	burrowed["enemies"][0]["burrowed"] = true
	_submit(board, burrowed, {})
	fx.on_board_frame(TICK)
	_check(fx.level == 0.0 and fx._cells.is_empty(), "Burrow disables FX")
	_submit(board, state, {"visible_enemy_ids": []})
	_check(fx.level == 0.0 and fx._cells.is_empty(), "Off-board actor is disabled")
	renderer.present({"clip": "death"}, false, false)
	_check(fx.level == 0.0 and fx._cells.is_empty(), "Death disables FX")
	print("DFX-02 STATES %s reduced_k=%.6f particles=0 burrow/off-board/death=off" % [state["enemies"][0]["type"], expected])

func _atlas(surfaces: Array[Surface], path: String) -> Dictionary:
	var cursor := Vector2i(ATLAS_MARGIN, ATLAS_MARGIN)
	var tallest: int = 0
	var rects: Dictionary
	for surface: Surface in surfaces:
		var part: Source.Part = surface.part
		if cursor.x + part.size.x + ATLAS_MARGIN > ATLAS_WIDTH:
			cursor = Vector2i(ATLAS_MARGIN, cursor.y + tallest + ATLAS_MARGIN)
			tallest = 0
		rects[part.name] = [cursor.x, cursor.y, part.size.x, part.size.y]
		cursor.x += part.size.x + ATLAS_MARGIN
		tallest = maxi(tallest, part.size.y)
	var atlas := Image.create_empty(ATLAS_WIDTH, cursor.y + tallest + ATLAS_MARGIN, false, Image.FORMAT_RGBA8)
	atlas.fill(Color("#221f27"))
	for surface: Surface in surfaces:
		var part: Source.Part = surface.part
		var source: Image = Source.original_image(part.path)
		if source == null: continue
		source.convert(Image.FORMAT_RGBA8)
		for index: int in part.keys:
			var pixel: Vector2i = part.cell(index)
			source.set_pixelv(pixel, Color.MAGENTA)
		var rect: Array = rects[part.name]
		atlas.blend_rect(source, Rect2i(Vector2i.ZERO, part.size), Vector2i(rect[0], rect[1]))
	_check(atlas.save_png(path) == OK, "Write " + path)
	return rects

static func _sum(samples: PackedInt32Array) -> int:
	var result: int = 0
	for sample: int in samples: result += sample
	return result

func _board() -> Board:
	var board := Board.new()
	board.size = Vector2(1920, 1080)
	root.add_child(board)
	return board

static func _unit(dragon: String) -> Dictionary:
	return {"key": "enemy_1", "role": "enemy", "id": 1, "type": dragon}

static func _state(dragon: String) -> Dictionary:
	var state: Dictionary = Fixture.fixture_state()
	state["enemies"].resize(1)
	state["enemies"][0]["type"] = dragon
	state["player"]["pos"] = Vector2i(3, 6)
	return state

static func _submit(board: Board, state: Dictionary, shown: Dictionary) -> void:
	board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, shown)

func _check(condition: bool, message: String) -> bool:
	if not condition:
		_failed = true
		printerr("DFX-02 CHECK FAILED: " + message)
	return condition
