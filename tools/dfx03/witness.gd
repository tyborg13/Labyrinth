extends "res://tools/dfx03/regression.gd"

const Coverage = preload("res://tools/dfx03/coverage.gd")
const ParticleChecks = preload("res://tools/dfx03/particle_checks.gd")
const NEW_DRAGONS: Array[String] = ["tharokh", "noctyrax", "vaeloryx"]
const PROOF_ROOT: String = "/private/tmp/labyrinth_codex/dfx-03"
const SHARE_DRAWS: int = 512
const REDUCED_TICKS: int = 90

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else PROOF_ROOT.path_join("witness")
	var baseline: String = args[1] if args.size() > 1 else PROOF_ROOT.path_join("dfx-02.cells")
	if not _check(DirAccess.make_dir_recursive_absolute(_out) == OK, "Create " + _out):
		quit(1)
		return
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = root.size
	ApprovedFx.include_held(PackedStringArray(ALL_DRAGONS))
	var maps: String = _out.path_join("dfx-03.cells")
	await _capture_maps(maps)
	var original: PackedByteArray = FileAccess.get_file_as_bytes(baseline)
	if _check(not original.is_empty() and original == FileAccess.get_file_as_bytes(maps), "Legacy cell maps are byte-identical"):
		print("DFX-03 REGRESSION: %d frames byte-identical" % (DRAGONS.size() * DIRECTIONS.size() * REGRESSION_TICKS))
	ParticleChecks.falling_grit(ApprovedFx.definition("tharokh")["systems"][0], _check)
	ParticleChecks.streak_raster(ApprovedFx.definition("vaeloryx")["systems"][0], _check)
	for dragon: String in NEW_DRAGONS: await _check_dragon(dragon)
	var path: String = _out.path_join("witness.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if _check(file != null, "Write " + path):
		file.store_string(JSON.stringify(_report, "\t"))
		_check(file.get_error() == OK, "Write witness report")
		file.close()
		print(path)
	print("DFX-03 WITNESS: %s" % ("FAIL" if _failed else "PASS"))
	quit(int(_failed))

func _check_view(dragon: String, facing: String, fx: Fx) -> Dictionary:
	var surfaces: Array[Surface] = fx.frames[facing]["surfaces"]
	var pools: Array[Pool] = fx.frames[facing]["pools"]
	var source_pool: Pool = pools[0]
	var config: Dictionary = fx.systems[0].config
	var normal: Vector2i = Vector2i.DOWN if facing == "front" else Vector2i.UP
	var label: String = "%s/%s" % [dragon, facing]
	var report: Dictionary
	var keyed: Dictionary
	for surface: Surface in surfaces:
		var part: Source.Part = surface.part
		keyed[part.name] = part.keys
		if dragon == "noctyrax":
			if part.mask != null: _check_mask(part)
		else:
			_check(part.mask == null and surface.material == null, label + " has no glow mask or shader material")
	if dragon == "vaeloryx":
		_check(Pool.size_of(source_pool.key) == 0, label + " has no key source")
		for cells: PackedInt32Array in keyed.values(): _check(cells.is_empty(), label + " has no keyed pixels")
		Coverage.check_inside(source_pool, config["min_part_interior"], _check)
		_check_inside_weighting(fx, facing, surfaces, source_pool)
		ParticleChecks.streak_facing(fx, normal, TICK, SEED, _check)
		report["inside"] = _overlay(label, "inside", surfaces, Coverage.by_part(source_pool.inside))
	else:
		report["keys"] = _overlay(label, "keys", surfaces, keyed)
	if dragon == "tharokh":
		var uses_key: bool = float(config["source"].get("key", 0.0)) > 0.0
		_check(int(report["keys"]["total"]) > 0, label + " still classifies the key with glow disabled")
		_check((Pool.size_of(source_pool.key) > 0) == uses_key, label + " key pool matches the configured spawn sources")
		Coverage.check_lower_edge(surfaces, source_pool, config["source"], _check)
		_check_grit_shares(source_pool, config["source"]["lower_edge"])
		report["lower-edge"] = _overlay(label, "lower-edge", surfaces, Coverage.by_part(source_pool.lower_edge))
	if dragon == "noctyrax": _check_sine(fx, label)
	else: _check(fx._materials.is_empty() and fx._cache_entry.textures.is_empty(), label + " has no glow resources")
	_measure(fx, label, report)
	return report

func _overlay(label: String, kind: String, surfaces: Array[Surface], entries: Dictionary) -> Dictionary:
	var path: String = _out.path_join("%s-%s.png" % [label.replace("/", "-"), kind])
	var report: Dictionary = Coverage.atlas(surfaces, entries, path, _check)
	print("DFX-03 COVERAGE %s %s total=%d %s" % [label, kind, report["total"], JSON.stringify(report["counts"])])
	print(path)
	return report

func _measure(fx: Fx, label: String, report: Dictionary) -> void:
	fx.rng.seed = SEED
	fx.reset_particles()
	var times := PackedInt32Array()
	var total: int = 0
	var peak: int = 0
	var system: Fx.ParticleSystem = fx.systems[0]
	for tick: int in WARMUP_TICKS + SAMPLE_TICKS:
		var start: int = Time.get_ticks_usec()
		fx.on_board_frame(TICK)
		var elapsed: int = Time.get_ticks_usec() - start
		if tick < WARMUP_TICKS: continue
		times.append(elapsed)
		var live: int = system.alive.size()
		total += live
		peak = maxi(peak, live)
	_check_grid(fx)
	times.sort()
	var cpu: Dictionary = {"mean_us": float(_sum(times)) / times.size(),
		"p95_us": times[floori(times.size() * 0.95)], "peak_live": peak}
	report["frame_cpu"] = cpu
	print("DFX-03 FRAME %s %s" % [label, JSON.stringify(cpu)])
	var life: Variant = system.config["life"]
	var mean_life: float = (float(life[0]) + float(life[1])) * 0.5 if life is Array else float(life)
	var expected: float = float(system.config["rate"]) * mean_life
	var observed: float = float(total) / SAMPLE_TICKS
	report["system"] = {"name": system.config["name"], "mean": observed, "expected": expected}
	_check(absf(observed - expected) <= expected * TOLERANCE, label + " steady-state count")
	_check(peak <= Fx.MAX_LIVE, label + " live cap")
	print("DFX-03 LIVE %s/%s %.3f / %.3f peak=%d" % [label, system.config["name"], observed, expected, peak])

func _check_grit_shares(pools: Pool, lower_share: float) -> void:
	var actual := RandomNumberGenerator.new()
	var expected := RandomNumberGenerator.new()
	actual.seed = SEED
	expected.seed = SEED
	var valid: bool = true
	for draw: int in SHARE_DRAWS:
		var choice: Array[Pool.Pool] = pools.lower_edge if lower_share >= 1.0 or expected.randf() < lower_share else pools.key
		valid = valid and pools.sample(actual) == Pool._sample(choice, expected)
	_check(valid, "Grit sampling follows the configured shares and leaves a sole pool unweighted")

func _check_body_motion(fx: Fx, facing: String, direction: Vector2i) -> void:
	var pools: Array[Pool] = fx.frames[facing]["pools"]
	if fx.systems[0].config["name"] != "grit":
		super._check_body_motion(fx, facing, direction)
		return
	for candidate: Pool.Pool in pools[0].lower_edge:
		var surface: Surface = candidate.surface
		if not surface.paint.is_visible_in_tree(): continue
		var cell: Vector2i = surface.part.cell(candidate.cells[0])
		var before: Vector2 = surface.canvas_point(cell, surface.pose())
		var rig: Node2D = fx.renderer.rigs[facing]
		var root_bone: Bone2D = rig.skeleton.get_bone(0)
		root_bone.position += BONE_SHIFT
		var after: Vector2 = surface.canvas_point(cell, surface.pose())
		root_bone.position -= BONE_SHIFT
		_check((after - before).is_equal_approx(BONE_SHIFT), facing + " lower edge follows the moved bone")
		fx.renderer.present({"clip": "walk", "direction": Vector2i(direction.y, 0)}, false)
		var mirrored: Vector2 = surface.canvas_point(cell, surface.pose())
		_check(is_equal_approx(before.x + mirrored.x, 511.0) and is_equal_approx(before.y, mirrored.y),
			facing + " lower edge follows the reflected rig")
		return
	_check(false, facing + " has a visible lower edge to move")

func _check_inside_weighting(fx: Fx, facing: String, surfaces: Array[Surface], streak_pool: Pool) -> void:
	var config: Dictionary = fx.systems[0].config
	var view: Source.View = fx._cache_entry.source.views[facing]
	var width: int = config["min_part_interior"]
	var generic := Pool.new(view, surfaces, {"type": "glint", "source": {"inside": 1.0}, "min_part_interior": width})
	var expected: Array = []
	for surface: Surface in surfaces:
		if not surface.paint.is_visible_in_tree() or surface.part.interior_width < width: continue
		for index: int in surface.part.interior: expected.append([surface, index])
	if not _check(not expected.is_empty(), "An arbitrary system can use the interior"): return
	var sampler := RandomNumberGenerator.new()
	var reference := RandomNumberGenerator.new()
	var streak_sampler := RandomNumberGenerator.new()
	sampler.seed = SEED
	reference.seed = SEED
	streak_sampler.seed = SEED
	var valid: bool = true
	for draw: int in SHARE_DRAWS:
		var picked: Array = expected[reference.randi_range(0, expected.size() - 1)]
		valid = valid and generic.sample(sampler) == picked and streak_pool.sample(streak_sampler) == picked
	_check(valid, "Interior points weight each eligible start part by area for any system")

func _check_sine(fx: Fx, label: String) -> void:
	var glow: Dictionary = fx.definition_data["glow"]
	var period: float = glow["period"]
	var floor_level: float = glow["floor"]
	fx.reset_particles()
	_check(not fx._materials.is_empty(), label + " has glow materials")
	var valid: bool = true
	for tick: int in ceili(period / TICK) + 1:
		fx.on_board_frame(TICK)
		var phase: float = (1.0 + sin(TAU * fx.time / period)) * 0.5
		var expected: float = float(glow["amp"]) * (floor_level + (1.0 - floor_level) * phase)
		valid = valid and is_equal_approx(fx.level, expected)
		for material: ShaderMaterial in fx._materials:
			valid = valid and is_equal_approx(material.get_shader_parameter("level"), expected)
	_check(valid and fx.time >= period, label + " shader level follows a full sine cycle")

func _check_states(board: Board, state: Dictionary, renderer: Node) -> void:
	var fx: Fx = renderer.body_fx
	var glow: Dictionary = fx.definition_data.get("glow", {})
	var expected: float = 0.0
	if Source.shows_glow(glow):
		expected = float(glow["amp"]) * (1.0 + float(glow["floor"])) * 0.5
	_submit(board, state, {"reduced_motion": true})
	var valid: bool = true
	for tick: int in REDUCED_TICKS:
		fx.on_board_frame(TICK)
		valid = valid and is_equal_approx(fx.level, expected) and fx._cells.is_empty() and _no_particles(fx)
		for material: ShaderMaterial in fx._materials:
			valid = valid and is_equal_approx(material.get_shader_parameter("level"), expected)
	_check(valid and not fx._had_cells, "Reduced motion holds steady glow with no live or submitted cells")
	_submit(board, state, {})
	var burrowed: Dictionary = state.duplicate(true)
	burrowed["enemies"][0]["burrowed"] = true
	_submit(board, burrowed, {})
	fx.on_board_frame(TICK)
	_check(fx.level == 0.0 and _no_particles(fx), "Burrow disables body FX")
	_submit(board, state, {"visible_enemy_ids": []})
	_check(fx.level == 0.0 and _no_particles(fx), "Leaving board visibility disables body FX")
	renderer.present({"clip": "death"}, false, false)
	_check(fx.level == 0.0 and _no_particles(fx), "Death disables body FX")
	print("DFX-03 STATES %s reduced_k=%.6f particles=0 burrow/off-board/death=off" % [state["enemies"][0]["type"], expected])

static func _no_particles(fx: Fx) -> bool:
	for system: Fx.ParticleSystem in fx.systems:
		if not system.alive.is_empty(): return false
	return fx._cells.is_empty()
