extends SceneTree
## Compare retained draw inputs headlessly and capture the same seeded cases natively.

const Real = preload("res://tools/ptf09/real_fixture.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Sources = preload("res://scripts/board_occlusion_sources.gd")
const MaquetteAction = preload("res://scripts/maquette_cutout_runtime/action.gd")
const Pathing = preload("res://scripts/path_utils.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const FixedPacing = preload("res://tools/fx15/native_capture.gd").FixedPacing
const FIXTURE_ROOT := "res://tools/fel13/fixtures"
const FIGHT := "04-s0-seed8-0--3_2-t5"
const SUBJECT_ID := "fel65_subject"
const SUBJECT_TILE := Vector2i(4, 2)
const BLOCKER_TILE := Vector2i(5, 3)
const WALK_START := Vector2i(3, 3)
const WALK_END := Vector2i(7, 3)
const RELOCATED_ENEMY_TILE := Vector2i(4, 1)
const PILLAR_CASE_ENEMY_TILE := Vector2i(6, 2)
const HERO_TILE := Vector2i(1, 4)
const GEAR := "ward_kite"
const ITEM := "nail_bomb"
const EMBERS := 6
const CRATE_HP := 3
const TRAP_DAMAGE := 8
const FRAME_SECONDS := 1.0 / 60.0
const READY_FRAMES := 600
const SETTLE_FRAMES := 16
const FOCUS_SETTLE_SECONDS := 0.35
const WALK_FRAMES := 128
const WALK_HOLD := 16
const CAPTURE_STRIDE := 4
const PERF_REPEATS := 8
const CROP_PADDING := 12
const CASES := [
	["gear_enemy", "equipment", "enemy"],
	["item_enemy", "item", "enemy"],
	["embers_enemy", "dropped_embers", "enemy"],
	["pickup_pillar", "item", "pillar"],
	["crate_enemy", "wooden_crate", "enemy"],
	["crate_pillar", "wooden_crate", "pillar"],
	["pickup_umbra", "item", "enemy"],
	["trap_enemy", "trap", "enemy"],
	["crate_dead", "wooden_crate", "enemy"],
	["death_site_enemy", "death_site", "enemy"],
	["trap_pillar", "trap", "pillar"],
	["crate_destroying", "wooden_crate", "enemy"],
]

var _headless: bool
var _release: bool
var _perf: bool
var _dry_run: bool
var _out: String
var _canvas: SubViewport
var _scene: Control
var _board: CombatBoardView
var _rims: Node2D
var _fight: Dictionary
var _shown: Dictionary
var _enemy_key: String
var _rects: Dictionary
var _capture_failed: bool

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	_headless = DisplayServer.get_name() == "headless"
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_release = args.has("--release")
	_perf = args.has("--perf")
	_dry_run = args.has("--dry-run")
	var output_index: int = args.find("--out")
	if output_index >= 0 and output_index + 1 < args.size(): _out = args[output_index + 1]
	call_deferred("_run")

func _run() -> void:
	if not _headless and (_out.is_empty() or DirAccess.make_dir_recursive_absolute(_out) != OK
			or OS.get_environment("LABYRINTH_CEL_LOOK") != "all"):
		_fail("Native proof requires --out and LABYRINTH_CEL_LOOK=all.")
		return
	if not await _mount():
		_fail("Could not resume the seed-8 combat save at 1920x1080 and 100% UI scale.")
		return
	if _perf:
		var timings: Dictionary = {}
		for test: Array in [CASES[1], CASES[4]]:
			var samples: Array[float]
			for repeat: int in PERF_REPEATS:
				if not await _walk(test, samples):
					_fail("Timing walk lost its subject.")
					return
			timings[test[0]] = samples
		var data := FileAccess.open(_out.path_join("frame_ms.json"), FileAccess.WRITE)
		if data == null:
			_fail("Could not write frame timings.")
			return
		data.store_string(JSON.stringify(timings))
		quit()
		return
	var passed: int = 0
	for test: Array in CASES:
		var evidence: Dictionary = await _case(test)
		if evidence.get("pass", false): passed += 1
		if _headless and not _release and evidence.get("pass", false):
			if test[0] == "crate_pillar" and not await _check_focus(evidence):
				_fail("Focus parity or idle mask reuse failed.")
				return
			if test[0] == "crate_enemy" and not _check_retirement(evidence):
				_fail("Destroyed terrain kept visible ink after submission.")
				return
		if not _headless and not evidence.is_empty():
			if not await _capture_case(test, evidence): _capture_failed = true
	if passed != CASES.size() or _capture_failed:
		_fail("cases=%d/%d" % [passed, CASES.size()])
		return
	for test: Array in [CASES[1], CASES[4]]:
		var samples: Array[float]
		if not await _walk(test, samples):
			_fail("Motion strip lost its subject or did not exercise both fades.")
			return
	if not _headless:
		var layout := FileAccess.open(_out.path_join("rects.json"), FileAccess.WRITE)
		if layout == null:
			_fail("Could not write crop coordinates.")
			return
		layout.store_string(JSON.stringify(_rects))
	print("FEL65 PASS cases=%d" % passed)
	quit()

func _mount() -> bool:
	var fixture: String = FIXTURE_ROOT.path_join(FIGHT)
	var run_path := "user://fel65-run.save"
	var profile_path := "user://fel65-progression.json"
	for paths: Array in [[fixture.path_join("run.save"), run_path], [fixture.path_join("progression.json"), profile_path]]:
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(paths[0]), ProjectSettings.globalize_path(paths[1])) != OK:
			return false
	Store.set_run_storage_path(run_path)
	Store.set_storage_path(profile_path)
	Settings.set_storage_path("user://fel65-settings.json")
	var options: Dictionary = Settings.default_settings()
	options["ui_scale"] = 1.0
	options["display_mode"] = Settings.DISPLAY_WINDOWED
	options["reduced_motion"] = false
	if not Settings.save_settings(options): return false
	_canvas = Real.make_canvas(self)
	_canvas.disable_3d = true
	if _headless: _canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.set_meta("labyrinth_resume_saved_run", true)
	_scene = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	if _headless:
		_scene.get("_combat_pacing").free()
		var pacing := FixedPacing.new()
		_scene.set("_combat_pacing", pacing)
		pacing.install(_scene)
	_canvas.add_child(_scene)
	_scene.call("_close_dialogue")
	_board = _scene.get("board_view")
	_rims = _board._occlusion_silhouettes
	for frame: int in READY_FRAMES:
		await _frame()
		var centering: Tween = _scene.get("_board_centering_tween")
		if _scene.call("initial_presentation_is_ready") and not _scene.get("_animation_lock") 				and (centering == null or not centering.is_running()):
			_fight = _scene.get("_combat_state").duplicate(true)
			_shown = _board.presentation.duplicate(true)
			print("FEL65 FIXTURE seed=8 fight=", FIGHT, " foes=", _fight["enemies"].map(func(enemy: Dictionary) -> Array:
				return [enemy["type"], enemy["pos"], enemy.get("footprint", Vector2i.ONE)]))
			return _canvas.size == Real.SIZE and is_equal_approx(Typography.ui_scale(_scene), 1.0)
	return false

func _stage(test: Array) -> Dictionary:
	var state: Dictionary = _fight.duplicate(true)
	var shown: Dictionary = _shown.duplicate(true)
	var enemy: Dictionary = state["enemies"][0]
	_enemy_key = "enemy_%d" % int(enemy["id"])
	enemy["pos"] = BLOCKER_TILE if test[2] == "enemy" else PILLAR_CASE_ENEMY_TILE
	state["player"]["pos"] = HERO_TILE
	for actor: Dictionary in state["enemies"]:
		if actor["pos"] == SUBJECT_TILE: actor["pos"] = RELOCATED_ENEMY_TILE
	state["terrain"].clear()
	state["loot"].clear()
	state["traps"].clear()
	var grid: Array = state["grid"]
	for row: Array in grid:
		for x: int in row.size():
			if row[x] == "pillar": row[x] = "stone"
	if test[2] == "pillar": grid[BLOCKER_TILE.y][BLOCKER_TILE.x] = "pillar"
	var subject := {"id": SUBJECT_ID, "pos": SUBJECT_TILE, "kind": test[1]}
	match test[1]:
		"trap":
			subject.merge({"element": "fire", "damage": TRAP_DAMAGE, "base_damage": TRAP_DAMAGE})
			state["traps"].append(subject)
		"wooden_crate":
			subject.merge({"hp": 0 if test[0] == "crate_dead" else CRATE_HP, "max_hp": CRATE_HP})
			state["terrain"].append(subject)
			if test[0] == "crate_destroying": shown["terrain_destruction_units"] = [subject]
		"death_site":
			shown["death_site_embers"] = {"tile": SUBJECT_TILE, "amount": EMBERS}
		_:
			subject.merge({"equipment_id": GEAR, "card_id": ITEM, "amount": EMBERS})
			state["loot"].append(subject)
	if test[0] == "pickup_umbra":
		var visible: Array[Vector2i]
		for y: int in grid.size():
			for x: int in grid[y].size():
				var tile := Vector2i(x, y)
				if tile != SUBJECT_TILE: visible.append(tile)
		shown["umbra_visible_tiles"] = visible
	var occupied: Dictionary = {}
	var actors: Array = [state["player"]]
	actors.append_array(state["enemies"])
	for actor: Dictionary in actors:
		var tile: Vector2i = actor["pos"]
		if not Pathing.is_passable(grid, tile) or occupied.has(tile) or tile == SUBJECT_TILE: return {}
		occupied[tile] = true
	if not Pathing.is_passable(grid, SUBJECT_TILE): return {}
	return {"state": state, "shown": shown, "subject": subject}

func _submit(stage: Dictionary) -> void:
	_board.set_combat_state(stage["state"], [], [], Vector2i(-1, -1), "", "",
		_board.exit_tiles, _board.exit_icon_ids, stage["shown"])

func _case(test: Array) -> Dictionary:
	var stage: Dictionary = _stage(test)
	if stage.is_empty():
		printerr("FEL65 illegal fixture positions: ", test[0])
		return {}
	_submit(stage)
	for frame: int in SETTLE_FRAMES: await _frame()
	# The dummy renderer has no framebuffer. Measure board-space pixel centers
	# using the exact retained passed, blocker masks, checker grid and rim kernel.
	_rims.sync_coverage()
	_rims._advance_rims(_rims.FADE_SECONDS)
	_rims._fade_content(_rims.FADE_SECONDS)
	var kind: String = "terrain" if test[1] == "wooden_crate" else "trap" if test[1] == "trap" else "loot"
	var key: String = _key(test)
	var source: Dictionary = _source(key)
	var blocker: Dictionary = _occluder(test[2])
	var entry: Dictionary = _rims.entries.get(key, {})
	var content: Dictionary = _rims._content_entries.get(key, {})
	var subject_data: Dictionary = source.get("data", stage["subject"])
	var draw: Dictionary = Sources.drawing(_board, {"tile": SUBJECT_TILE, "kind": kind, "data": subject_data})
	if test[1] == "death_site" and draw.is_empty():
		draw = Sources.drawing(_board, {"tile": SUBJECT_TILE, "kind": kind, "data": {"kind": "dropped_embers"}})
	var rect: Rect2 = entry.get("rim_draw", draw).get("rect", Rect2())
	var result: Dictionary = _count(source, rect, blocker, entry, content)
	var inactive: bool = test[0] in ["pickup_umbra", "crate_dead", "crate_destroying"]
	var ink: ShaderMaterial = entry["sprite"].material if not entry.is_empty() else null
	var tint: Color = ink.get_shader_parameter("rim_color") if ink != null else Color.TRANSPARENT
	var flat: bool = not _release and kind != "trap" and not inactive
	var expected_color: Color = Palette.GOLD if kind == "terrain" else Palette.TEXT
	var expected_fill: float = 0.60 if kind == "terrain" else 0.50
	var art_expected: bool = test[0] == "trap_pillar" or (_release and kind == "loot" and test[2] == "pillar")
	var passed: bool = rect.has_area() and not blocker.is_empty()
	if inactive:
		passed = passed and result["art"] == 0 and result["rim"] == 0 and result["checker"] == 0
		if test[0] == "pickup_umbra": passed = passed and source.is_empty() and not _board._board_tile_is_visible_to_player(SUBJECT_TILE)
		elif test[0] == "crate_dead": passed = passed and source.is_empty()
	elif flat:
		var installed_blocker: bool = false
		if not entry.is_empty():
			if test[2] == "enemy":
				installed_blocker = _enemy_key in entry["body_blockers"] and int(ink.get_shader_parameter("body_count")) > 0
			else:
				installed_blocker = entry["fill_blockers"].any(func(mask: Dictionary) -> bool:
					return mask["tile"] == BLOCKER_TILE and mask["category"] == "pillar")
		passed = (passed and installed_blocker and result["hidden"] > 0 and result["art"] == 0 and result["rim"] > 0 and result["checker"] > 0
			and tint.to_html(false) == expected_color.to_html(false) and is_equal_approx(tint.a, 0.70)
			and is_equal_approx(float(ink.get_shader_parameter("fill_alpha")), expected_fill)
			and ink.get_shader_parameter("fill_grid") == _rims._board_fill_grid()
			and ink.shader == _rims._object_rim_shader)
	else:
		passed = (passed and result["hidden"] > 0 and (result["art"] > 0) == art_expected
			and (result["rim"] > 0) == (kind != "terrain") and result["checker"] == 0)
	print("FEL65 %s subject=%s occluder=%s hidden_px=%d art_px_shown=%d rim_px=%d checker_px=%d color=%s %s" % [
		test[0], test[1], test[2], result["hidden"], result["art"], result["rim"], result["checker"],
		"#" + tint.to_html(false) if ink != null else "none", "PASS" if passed else "FAIL"])
	if not passed:
		print("FEL65 DETAIL source=%s blocker=%s coverage=%s rect=%s" % [
			source.get("key", "none"), blocker.get("key", blocker.get("prop_kind", "none")), entry.get("coverage", -1), rect])
	return {"pass": passed, "rect": rect, "entry": entry, "content": content, "result": result}

func _check_focus(evidence: Dictionary) -> bool:
	var entry: Dictionary = evidence["entry"]
	var sprite: Sprite2D = entry["sprite"]
	var ink: ShaderMaterial = sprite.material
	var coverage_builds: int = _rims.coverage_builds
	var mask_builds: int = _rims.alpha_masks.builds
	var texture: Texture2D = ink.get_shader_parameter("fill_atlas")
	for frame: int in SETTLE_FRAMES: await _frame()
	var reused: bool = (coverage_builds == _rims.coverage_builds and mask_builds == _rims.alpha_masks.builds
		and ink.get_shader_parameter("fill_atlas") == texture and sprite.visible)
	var reveal: Node = _board._occlusion_reveal
	# The saved run owns the surrounding HUD. Keep its deferred hover refresh
	# from replacing the staged board while testing its two input entry points.
	var listener: Callable = _scene._on_board_tile_hovered
	var scene_processing: bool = _scene.is_processing()
	_scene.set_process(false)
	_board.tile_hovered.disconnect(listener)
	var cursor := InputEventMouseMotion.new()
	cursor.position = _board._tile_center(SUBJECT_TILE)
	_board._gui_input(cursor)
	reveal._process(FOCUS_SETTLE_SECONDS)
	var mouse: float = reveal.prop_alpha("pillar", BLOCKER_TILE)
	var mouse_rows: PackedVector4Array = ink.get_shader_parameter("fill_objects_values")
	cursor.position = Vector2(-1, -1)
	_board._gui_input(cursor)
	reveal._process(FOCUS_SETTLE_SECONDS)
	var unfocused: float = reveal.prop_alpha("pillar", BLOCKER_TILE)
	_board.set_controller_focus_tile(SUBJECT_TILE)
	reveal._process(FOCUS_SETTLE_SECONDS)
	var controller: float = reveal.prop_alpha("pillar", BLOCKER_TILE)
	var controller_rows: PackedVector4Array = ink.get_shader_parameter("fill_objects_values")
	_board.set_controller_focus_tile(Vector2i(-1, -1))
	reveal._process(FOCUS_SETTLE_SECONDS)
	_board.tile_hovered.connect(listener)
	_scene.set_process(scene_processing)
	var passed: bool = (reused and is_equal_approx(mouse, 0.30) and is_equal_approx(mouse, controller)
		and is_equal_approx(unfocused, 1.0) and mouse_rows == controller_rows
		and _focus_row_matches(entry, mouse_rows, mouse))
	print("FEL65 FOCUS mouse=%.2f controller=%.2f unfocused=%.2f idle_masks_reused=%s %s" % [
		mouse, controller, unfocused, reused, "PASS" if passed else "FAIL"])
	return passed

func _focus_row_matches(entry: Dictionary, rows: PackedVector4Array, alpha: float) -> bool:
	var blockers: Array = entry["fill_blockers"]
	for index: int in blockers.size():
		var mask: Dictionary = blockers[index]
		if mask["tile"] == BLOCKER_TILE and mask["category"] == "pillar":
			var row: int = 3 * index + 2
			return row < rows.size() and is_equal_approx(rows[row].x, alpha)
	return false

func _check_retirement(evidence: Dictionary) -> bool:
	var sprite: Sprite2D = evidence["entry"]["sprite"]
	_submit(_stage(CASES[11]))
	var passed: bool = not sprite.visible
	print("FEL65 RETIRE synchronous=%s %s" % [passed, "PASS" if passed else "FAIL"])
	return passed

func _count(source: Dictionary, rect: Rect2, blocker: Dictionary, entry: Dictionary, content: Dictionary) -> Dictionary:
	var result := {"hidden": 0, "art": 0, "rim": 0, "checker": 0}
	if source.is_empty() or blocker.is_empty() or not rect.has_area(): return result
	var placed: Dictionary = source.merged({"rect": rect}, true)
	var grid: Vector4 = _rims._board_fill_grid()
	var ink: ShaderMaterial = entry["sprite"].material if not entry.is_empty() else null
	var rim_visible: bool = ink != null and entry["alpha"] > 0.0
	var flat: bool = rim_visible and not _release and source.has("object_xray")
	var radius: float = _rims.WIDTH * _board._navigation_zoom
	var offsets := PackedVector2Array()
	if rim_visible:
		for ring: int in [16, 8]:
			for sample: int in ring: offsets.append(Vector2.from_angle(TAU * sample / ring) * radius * (1.0 if ring == 16 else 0.5))
	var bounds: Rect2 = rect.grow(radius).intersection(blocker["rect"])
	var start := Vector2i(bounds.position.floor())
	var end := Vector2i(bounds.end.ceil())
	var screen: Dictionary = _rims._content_tiles.get(SUBJECT_TILE, {})
	var art_visible: bool = content.get("alpha", 0.0) > 0.0 and screen.get("object_items", {}).has(source["key"])
	for y: int in range(start.y, end.y):
		for x: int in range(start.x, end.x):
			var point := Vector2(x + 0.5, y + 0.5)
			if not Alpha.opaque_at(blocker, point): continue
			var opaque: bool = Alpha.opaque_at(placed, point)
			if opaque:
				result["hidden"] += 1
				var checker: Vector2 = ((point - Vector2(grid.x, grid.y)) / Vector2(grid.z, grid.w)).floor()
				if posmod(int(checker.x + checker.y), 2) != 0: continue
				if flat: result["checker"] += 1
				if art_visible and Alpha.fill_contains(content["fill_geometry"], point) 						and not _rims._content_protected_at(content["protected"], point):
					result["art"] += 1
			elif rim_visible:
				for offset: Vector2 in offsets:
					if Alpha.opaque_at(placed, point + offset):
						result["rim"] += 1
						break
	return result

func _source(key: String) -> Dictionary:
	for source: Dictionary in _rims.latest_sources:
		if source.get("key", "") == key: return source
	return {}

func _occluder(kind: String) -> Dictionary:
	if kind == "enemy": return _source(_enemy_key)
	for source: Dictionary in _rims.latest_sources:
		if source.get("prop_kind", "") == "pillar" and source["tile"] == BLOCKER_TILE: return source
	return {}

func _key(test: Array) -> String:
	var kind: String = "terrain" if test[1] == "wooden_crate" else "trap" if test[1] == "trap" else "loot"
	var id: String = Sources.DEATH_SITE_ID if test[1] == "death_site" else SUBJECT_ID
	return "%s:%s:%s" % [kind, id, str(SUBJECT_TILE)]

func _capture_case(test: Array, evidence: Dictionary) -> bool:
	var name: String = test[0]
	var rect: Rect2i = _crop(evidence["rect"])
	var image: Image = await _read_image()
	if not _save(image, name + ".png", rect): return false
	if evidence["result"]["rim"] > 0 or evidence["result"]["art"] > 0:
		var sprite: Sprite2D = evidence["entry"].get("sprite")
		var screen: Dictionary = _rims._content_tiles.get(SUBJECT_TILE, {})
		var painter: Control = screen.get("object_items", {}).get(_key(test))
		if is_instance_valid(sprite): sprite.hide()
		if is_instance_valid(painter): painter.hide()
		var control: Image = await _read_image()
		if is_instance_valid(sprite): sprite.show()
		if is_instance_valid(painter): painter.show()
		if control == null or image.get_region(rect).get_data() == control.get_region(rect).get_data():
			printerr("FEL65 frame lacks visible subject ink: ", name)
			return false
	return true

func _walk(test: Array, samples: Array[float]) -> bool:
	var stage: Dictionary = _stage(test)
	if stage.is_empty(): return false
	_submit(stage)
	for frame: int in SETTLE_FRAMES: await _frame()
	if _perf: return await _walk_samples(test, stage, samples)
	# Redraw and preparation hooks can still call set_process(true). Disable
	# processing at the node level until the last rendered sample is complete.
	var previous_mode: Node.ProcessMode = _rims.process_mode
	_rims.process_mode = Node.PROCESS_MODE_DISABLED
	if not _headless: await process_frame
	var passed: bool = await _walk_samples(test, stage, samples)
	_rims.process_mode = previous_mode
	return passed

func _walk_samples(test: Array, stage: Dictionary, samples: Array[float]) -> bool:
	var enemy: Dictionary = stage["state"]["enemies"][0]
	var start: Vector2 = _board.world_position_for_unit_origin(enemy, WALK_START)
	var end: Vector2 = _board.world_position_for_unit_origin(enemy, WALK_END)
	var base: Dictionary = stage["shown"]
	var key: String = _key(test)
	var initial_samples: int = samples.size()
	var minimum: float = 1.0
	var maximum: float = 0.0
	var last: float = 0.0
	var fade_step_ok: bool = true
	var work: Dictionary = {}
	if _dry_run:
		work = {"sync_start": _rims.coverage_builds, "rest_start": _rims.alpha_masks.builds,
			"action_start": _rims.alpha_masks.action_builds, "standing": {}, "standing_builds": 0,
			"action_sizes": {}, "body_slots": {}, "atlas_sizes": {}, "max_body_rows": 0,
			"subject_masks": {}, "mask_keys_before": _rims.alpha_masks.masks.duplicate(),
			"standing_atlases": {}, "standing_atlas_sizes": {}}
	var direction: Vector2i = (WALK_END - WALK_START).sign()
	if not MaquetteAction.handles(enemy["type"]): return false
	for frame: int in WALK_FRAMES:
		var stamp: int = Time.get_ticks_usec()
		var progress: float = clampf(float(frame - WALK_HOLD) / (WALK_FRAMES - 2 * WALK_HOLD), 0.0, 1.0)
		var position: Vector2 = start.lerp(end, progress)
		var tile: Vector2i = _board._nearest_tile_for_world_position(position)
		var shown: Dictionary = _scene.call("_movement_actor_frame_presentation", base, _enemy_key, position, tile, enemy["pos"])
		MaquetteAction.movement_frame(shown, enemy["type"], _enemy_key, start, end, direction, progress, false)
		stage["shown"] = shown
		_submit(stage)
		if not _perf:
			_rims.sync_coverage()
			_rims._advance_rims(FRAME_SECONDS)
			if _dry_run:
				# Reproduce a preparation wake between the manual tick and the
				# engine's processing phase. Only the manual tick may run.
				_rims._wake_preparation()
				if not _rims.is_processing(): return false
			if _rims.can_process(): return false
			if not _headless: await RenderingServer.frame_post_draw
			var source: Dictionary = _source(key)
			if source.is_empty(): return false
			if not work.is_empty(): _record_walk_work(work, source)
			var next: float = _rims.entries.get(key, {}).get("alpha", 0.0)
			if frame > 0: fade_step_ok = fade_step_ok and absf(next - last) <= FRAME_SECONDS / _rims.FADE_SECONDS + 0.00001
			last = next
			minimum = minf(minimum, last)
			maximum = maxf(maximum, last)
			if not _headless:
				print("FEL65 WALK_STEP case=%s frame=%d alpha=%.6f delta=%.9f" % [test[0], frame, last, FRAME_SECONDS])
				if frame % CAPTURE_STRIDE == 0:
					var image: Image = _canvas.get_texture().get_image()
					var draw: Dictionary = Sources.drawing(_board, source)
					if draw.is_empty() or not _save(image, "%s-walk-%03d.png" % [test[0], frame], _crop(draw["rect"])): return false
			await process_frame
			if _rims.can_process() or last != float(_rims.entries.get(key, {}).get("alpha", 0.0)): return false
		else:
			await _frame()
			if _source(key).is_empty(): return false
			samples.append((Time.get_ticks_usec() - stamp) / 1000.0)
	if _perf: return samples.size() - initial_samples == WALK_FRAMES
	if _dry_run: print("FEL65 DRY_WALK case=%s frames=%d wake_blocked=true" % [test[0], WALK_FRAMES])
	var passed: bool = fade_step_ok and (_release or (minimum == 0.0 and maximum > 0.0 and last == 0.0))
	if not work.is_empty(): passed = passed and _report_walk_work(test[0], work)
	print("FEL65 WALK case=%s frames=%d min=%.3f max=%.3f last=%.3f fade_step=%s %s" % [
		test[0], WALK_FRAMES, minimum, maximum, last, fade_step_ok, "PASS" if passed else "FAIL"])
	return passed

func _record_walk_work(work: Dictionary, source: Dictionary) -> void:
	var key: String = source["key"]
	if not _release:
		var standing: Dictionary = _rims._object_standing_cache.get(key, {})
		if not is_same(standing, work["standing"]):
			work["standing"] = standing
			work["standing_builds"] += 1
	var standing_atlas: Texture2D = _rims._fill_atlas
	if standing_atlas != null:
		work["standing_atlases"][standing_atlas] = true
		work["standing_atlas_sizes"][Vector2i(standing_atlas.get_size())] = true
	work["subject_masks"][source["mask"]["key"]] = true
	work["subject_texture"] = Vector2i((source["mask_texture"] as Texture2D).get_size())
	work["subject_mask"] = source["mask"]["size"]
	var action: Dictionary = _rims.alpha_masks._action_masks.get(_enemy_key, {})
	if not action.is_empty(): work["action_sizes"][action["mask"]["size"]] = true
	var atlas: SubViewport = _rims._body_atlas
	if is_instance_valid(atlas) and atlas.regions.has(_enemy_key):
		work["body_slots"][atlas.regions[_enemy_key].size] = true
		work["atlas_sizes"][atlas.size] = true
	var entry: Dictionary = _rims.entries.get(key, {})
	work["max_body_rows"] = maxi(work["max_body_rows"], entry.get("body_blockers", []).size())

func _report_walk_work(case_name: String, work: Dictionary) -> bool:
	var rest_builds: int = _rims.alpha_masks.builds - int(work["rest_start"])
	var passed: bool = (_release or (work["standing_builds"] == 1 and not work["standing"].is_empty())) \
		and work["subject_masks"].size() == 1 and work["standing_atlases"].size() == 1
	print("FEL65 WALK_WORK case=%s syncs=%d standing_registrations=%d rest_builds=%d action_builds=%d subject_texture=%s subject_mask=%s action_masks=%s body_slots=%s body_atlases=%s max_body_rows=%d %s" % [
		case_name, _rims.coverage_builds - int(work["sync_start"]), work["standing_builds"], rest_builds,
		_rims.alpha_masks.action_builds - int(work["action_start"]), work["subject_texture"], work["subject_mask"],
		work["action_sizes"].keys(), work["body_slots"].keys(), work["atlas_sizes"].keys(), work["max_body_rows"], "PASS" if passed else "FAIL"])
	var new_rest: Array[String]
	for mask_key: String in _rims.alpha_masks.masks:
		if work["mask_keys_before"].has(mask_key): continue
		var mask: Dictionary = _rims.alpha_masks.masks[mask_key]
		var texture: Texture2D = mask.get("texture")
		var label: String = texture.get_meta("asset_source_path", texture.resource_path) if texture != null else "procedural"
		new_rest.append("%s %s" % [label, mask["size"]])
	print("FEL65 WALK_CACHE case=%s subject_masks=%d standing_atlas=%s new_rest=%s" % [
		case_name, work["subject_masks"].size(), work["standing_atlas_sizes"].keys(), new_rest])
	return passed

func _crop(rect: Rect2) -> Rect2i:
	var transform: Transform2D = _board.get_global_transform_with_canvas()
	var start: Vector2 = (transform * rect.position).floor()
	var end: Vector2 = (transform * rect.end).ceil()
	return Rect2i(start, end - start).grow(CROP_PADDING).intersection(Rect2i(Vector2i.ZERO, Real.SIZE))

func _save(image: Image, name: String, rect: Rect2i) -> bool:
	var path: String = _out.path_join(name)
	if image == null or image.get_size() != Real.SIZE or not rect.has_area() or image.save_png(path) != OK:
		printerr("FEL65 could not save frame or subject is out of view: ", name)
		return false
	_rects[name] = [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
	print(path)
	return true

func _read_image() -> Image:
	await RenderingServer.frame_post_draw
	return _canvas.get_texture().get_image()

func _frame() -> void:
	await process_frame
	if not _headless and not _perf: await RenderingServer.frame_post_draw

func _fail(message: String) -> void:
	printerr("FEL65 FAIL ", message)
	quit(1)
