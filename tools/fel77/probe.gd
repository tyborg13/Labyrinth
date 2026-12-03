extends "res://tools/inspection_fixture.gd"
## Resume each saved inspection fight through MainMenu Continue, then drive
## the existing card/board clicks or the existing Pass action.
const Cases = preload("res://tools/fel77/cases.gd")
const Observe = preload("res://tools/fel77/observe.gd")
const Wind = preload("res://scripts/enemy_mechanics/wind.gd")
const Terrain = preload("res://scripts/terrain_card_rules.gd")
const IceRules = preload("res://scripts/ice_contact_rules.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Biomes = preload("res://scripts/biome_library.gd")
const GuardianRules = preload("res://scripts/guardian_combat_rules.gd")
const Clock = preload("res://scripts/presentation_clock.gd")
const SIZE := Vector2i(1920, 1080)
const AWAIT_READY_MS := 60000
const FRAME_LIMIT := 1200
const EXIT_WAIT_MS := 8000
const PASS_LIMIT := 8
const PASS_RETRY_GAP := 12

var _dry: bool
var _realtime: bool
var _output: String
var _scene: Node
var _board: Control
var _recipe: Dictionary
var _errors: Array[String]

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	_dry = DisplayServer.get_name() == "headless"
	_realtime = OS.get_environment("FEL78_REALTIME") == "1"
	_output = OS.get_environment("FEL77_OUTPUT")
	if _dry: process_frame.connect(_headless_draw_boundary)
	if _output.is_empty() or ParallelRuntime.current_namespace().is_empty() or OS.get_environment("LABYRINTH_CEL_LOOK") != "all":
		_fail("Use tools/fel77/native.sh with a fresh output directory.")
		return
	if not _dry and not _realtime and (Engine.get_write_movie_path().is_empty() or Clock._read_movie_fps() != 60):
		_fail("Native census requires the 60 fps MovieWriter clock.")
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = SIZE
	root.content_scale_factor = 1.0
	root.mode = Window.MODE_WINDOWED
	root.size = SIZE
	var selection: String = OS.get_environment("FEL77_CASE")
	var comparison: String = OS.get_environment("FEL78_COMPARE")
	var comparison_cases := ["eye-of-storm-open", "enemy-walk-air-trap", "yoke-blocked-3", "keg-chain-crate",
		"millstone-wall", "lethal-wall", "crowded-push"]
	if comparison.ends_with("-depth"): comparison_cases.assign(preload("res://tools/fel78/round1.gd").DEPTH_CASES)
	var rows: Array[Dictionary]
	var requested: int = 0
	for recipe: Dictionary in Cases.all():
		if not selection.is_empty() and recipe["id"] != selection: continue
		if selection.is_empty() and not comparison.is_empty() and not comparison_cases.has(recipe["id"]): continue
		requested += 1
		_recipe = recipe
		print("FEL77 CASE " + str(recipe["id"]))
		var row: Dictionary = await _take()
		await _close_fight()
		if not row.is_empty():
			rows.append(row)
			for issue: String in row.get("clock", {}).get("issues", []):
				if _realtime: continue
				_errors.append("%s: %s" % [recipe["id"], issue])
		if _failed: break
	var saved: bool = Observe.write_json(_output.path_join("manifest.json"), {"version": 2, "native": not _dry,
		"fps": 60, "realtime": _realtime, "size": [SIZE.x, SIZE.y], "ui_scale": 1.0, "cases": rows, "errors": _errors,
		"comparison_revision": comparison})
	for row: Dictionary in rows:
		print("FEL77 FOUND %s start=%d impact=%d rest=%d" % [row["case_id"], row["start_frame"], row["impact_frame"], row["rest_frame"]])
	for issue: String in _errors: printerr("FEL77 " + issue)
	if not saved: printerr("FEL77 could not write manifest")
	var passed: bool = saved and requested > 0 and requested == rows.size() and not _failed and _errors.is_empty()
	print("FEL77 %s %s: %d/%d cases | %s" % ["HEADLESS" if _dry else "NATIVE",
		"PASS" if passed else "FAIL", rows.size(), requested, _output.path_join("manifest.json")])
	quit(0 if passed else 1)

func _close_fight() -> void:
	if is_instance_valid(current_scene):
		if is_instance_valid(_scene):
			var deadline: int = Time.get_ticks_msec() + EXIT_WAIT_MS
			while bool(_scene.get("_animation_lock")) and Time.get_ticks_msec() < deadline:
				await process_frame
		current_scene.queue_free()
		await process_frame
	_scene = null
	_board = null

func _take() -> Dictionary:
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = 1.0
	settings["reduced_motion"] = _recipe.get("reduced", false)
	if not Settings.save_settings(settings):
		return _issue("could not save isolated settings")
	Settings.apply_settings(settings, root, false)
	root.size = SIZE
	Biomes.set_inspection_override(_recipe["biome"])
	var run: Dictionary = _fixture()
	if run.is_empty() or _failed: return {}
	var menu: Control = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu.call("_on_continue_button_pressed")
	if not await _ready_fight(): return _issue("production Continue or player hand did not settle")
	if _recipe["id"] == "crowded-push": _board.set_submission_performance_instrumentation_enabled(true)
	var sampler: Node
	if _realtime:
		sampler = load("res://tests/runtime_frame_performance_benchmark.gd").FrameSampler.new()
		root.add_child(sampler)
		sampler.measured_viewport_rid = root.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(sampler.measured_viewport_rid, true)
		await RenderingServer.frame_post_draw
		sampler.begin()
	var observed: RefCounted = Observe.new()
	observed.begin(_scene, _board, _recipe, _output, _dry)
	for frame: int in Observe.LEAD:
		await process_frame
	var staged: bool = true
	if _recipe.has("card"):
		staged = await _play_card(_recipe["card"], _recipe.get("aim", _recipe["tile"]))
	elif _recipe.has("walk"):
		_click_tile(_recipe["hero"])
		await process_frame
		staged = bool(_scene.get("_player_movement_selected"))
		if staged: _click_tile(_recipe["walk"])
	if not staged:
		observed.stop()
		return _issue("card or Move click flow did not stage")
	var pass_case: bool = _recipe.get("pass_after_card", false) or (not _recipe.has("card") and not _recipe.has("walk"))
	var passes: int = 0
	var last_pass: int = -PASS_RETRY_GAP
	for frame: int in FRAME_LIMIT:
		if pass_case and not observed.has_movement() and passes < PASS_LIMIT and frame - last_pass >= PASS_RETRY_GAP:
			if not _scene.get("_animation_lock") and _combat_engine.is_player_turn(_scene.get("_combat_state")):
				_scene.call("_on_pass_turn_pressed")
				passes += 1
				last_pass = frame
		await process_frame
		if observed.done: break
	observed.stop()
	var row: Dictionary = observed.finish()
	if sampler != null:
		var samples: Dictionary = sampler.finish()
		sampler.queue_free()
		if not row.is_empty():
			row["realtime"] = samples
			print("FEL78 REALTIME %s: %d frames, %d slide submissions, %d extra board submissions" % [
				row["case_id"], samples["frame_ids"].size(), row["clock"]["slide_render_calls"], row["clock"]["extra_render_calls"]])
	if row.is_empty(): return _issue(observed.failure)
	return row

func _fixture() -> Dictionary:
	var types: PackedStringArray = [_recipe["enemy"]]
	var positions: PackedStringArray = [_coord(_recipe["tile"])]
	if _recipe.has("extra_tile"):
		types.append("warden")
		positions.append(_coord(_recipe["extra_tile"]))
	for standby: Vector2i in _recipe.get("extras", []):
		types.append("warden")
		positions.append(_coord(standby))
	_options = {"scenario": "combat", "seed": Cases.SEED,
		"enemy_types": ",".join(types), "enemy_positions": ",".join(positions),
		"enemy_intents": _recipe.get("intent", ""), "player_position": _coord(_recipe["hero"]),
		"hand": _recipe.get("card", "brace"), "umbra_stage": "clear",
		"relics": _recipe.get("relic", "")}
	var progression: Dictionary = _build_progression()
	for prompt: String in Tutorial.prompt_ids():
		progression = Tutorial.resolve_progression(progression, prompt)
	var run: Dictionary = _build_run_state("combat", progression)
	if _failed: return {}
	var battle: Dictionary = run["combat_state"]
	var open: Array[Vector2i]
	open.assign([_recipe["hero"], _recipe["tile"], _recipe["end"]])
	var primary: Dictionary = battle["enemies"][0]
	var footprint: Array = _combat_engine._enemy_footprint_tiles(primary)
	open.append_array(footprint)
	if _recipe.get("mover", "enemy_1") == "player":
		_open_line(open, _recipe["hero"], _recipe["end"])
	else:
		_open_line(open, _recipe["tile"], _recipe["end"])
		if footprint.size() > 1:
			for tile: Vector2i in footprint:
				_open_line(open, tile, tile + (_recipe["end"] as Vector2i) - (_recipe["tile"] as Vector2i))
	if _recipe.get("card") == "vortex": _open_line(open, _recipe["hero"], _recipe["aim"])
	for field: String in ["extra_tile", "second_end", "prop", "trap_tile", "waypoint"]:
		if _recipe.has(field): open.append(_recipe[field])
	open.append_array(_recipe.get("extras", []))
	open.append_array(_recipe.get("props", {}).keys())
	if _recipe.has("headwind"): open.append(Cases.NEAR)
	# Keep the generated room. Make only the staging lane and footprint passable.
	for tile: Vector2i in open:
		if not PathUtils.is_passable(battle["grid"], tile):
			battle["grid"][tile.y][tile.x] = "stone"
	battle = _clear_fixture_occupant_tiles(battle, open)
	if _recipe.has("wall"):
		var wall: Vector2i = _recipe["wall"]
		battle["grid"][wall.y][wall.x] = "wall"
	if _recipe.has("prop"):
		var tile: Vector2i = _recipe["prop"]
		var props: Dictionary = _recipe.get("props", {tile: _recipe["stop"]})
		var terrain_options: PackedStringArray
		for at: Vector2i in props:
			terrain_options.append("%s@%s" % [props[at], _coord(at)])
		_options["terrain"] = ",".join(terrain_options)
		battle = _apply_terrain_overrides(battle)
		for piece: Dictionary in battle["terrain"]:
			if piece["kind"] != "powder_keg": continue
			piece.merge(Terrain.raise_fields(GameData.card_def("powder_keg")["actions"][0]), true)
			piece["owner_kind"] = "player"
			if _recipe.has("props") and piece["pos"] == tile: piece["hp"] = Cases.KEG_CHAIN_CONTACT_HP
	if _recipe.has("trap"):
		_options["trap_elements"] = _recipe["trap"]
		_options["trap_positions"] = _coord(_recipe["trap_tile"])
		battle = _apply_trap_overrides(battle)
	if _recipe.has("surface"):
		_options["surfaces"] = "%s@%s" % [_recipe["surface"], _coord(_recipe["end"])]
		_apply_surface_overrides(battle)
	if _recipe.has("headwind"):
		battle["snare_entry"] = Vector2i(Cases.HERO.x, (battle["grid"] as Array).size() - 2)
		Wind.install_headwind(_combat_engine, battle, Vector2i.DOWN, _recipe["amount"])
	primary = battle["enemies"][0]
	if _recipe.get("lethal", false): primary["hp"] = Cases.LETHAL_WITNESS_HP
	if _recipe.get("pass_after_card", false): battle["turn_queue"][0]["time"] = Cases.RETALIATE_ATTACKER_TIME
	# A prior Ice Expose gives the slide a real status-chip witness.
	if _recipe.get("witness_expose", false):
		IceRules.apply_expose(_combat_engine, battle, "enemy", int(primary["id"]), primary, true)
	if _recipe.has("intent") and GuardianRules.has_authored_actions(primary["intent"]):
		primary["intent"] = GuardianRules.commit(_combat_engine, battle, 0, primary["intent"])
	run["combat_state"] = battle
	if not ProgressionStore.save_data(progression) or not ProgressionStore.save_run_state(run):
		return _issue("could not save the isolated fight")
	return run

static func _open_line(tiles: Array[Vector2i], from: Vector2i, to: Vector2i) -> void:
	if from.x == to.x:
		for y: int in range(mini(from.y, to.y), maxi(from.y, to.y) + 1):
			tiles.append(Vector2i(from.x, y))
	elif from.y == to.y:
		for x: int in range(mini(from.x, to.x), maxi(from.x, to.x) + 1):
			tiles.append(Vector2i(x, from.y))

func _ready_fight() -> bool:
	var deadline: int = Time.get_ticks_msec() + AWAIT_READY_MS
	var stable: int = 0
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if not is_instance_valid(current_scene) or not current_scene.has_method("initial_presentation_is_ready"):
			continue
		_scene = current_scene
		_board = _scene.get("board_view")
		var state: Dictionary = _scene.get("_combat_state")
		var ready: bool = _scene.call("initial_presentation_is_ready") and not state.is_empty() and _combat_engine.is_player_turn(state)
		ready = ready and not bool(_scene.get("_animation_lock")) and not bool(_scene.get("_dialogue_active"))
		ready = ready and int(_scene.get("_animating_hand_card_index")) < 0
		stable = stable + 1 if ready else 0
		if stable >= Observe.LEAD: return true
	return false

func _play_card(card: String, target: Vector2i) -> bool:
	var state: Dictionary = _scene.get("_combat_state")
	var slot: int = state["deck"]["hand"].find(card)
	if slot < 0: return false
	var widget: Control = _scene.call("_hand_card_control", slot)
	if not is_instance_valid(widget): return false
	var spot: Vector2 = widget.get_global_transform_with_canvas() * (widget.size * 0.5)
	_click(spot)
	await process_frame
	if int(_scene.get("_selected_card_index")) != slot: return false
	if _scene.call("_pending_card_requires_confirmation"):
		if _recipe.get("pass_after_card", false): _click(spot)
		else: _click_tile(state["player"]["pos"])
	else:
		_click_tile(target)
		await process_frame
		if _scene.call("_pending_card_requires_confirmation"):
			_click_tile(state["player"]["pos"])
	return true

func _click_tile(tile: Vector2i) -> void:
	_click(_board.get_global_transform_with_canvas() * Vector2(_board.call("_tile_center", tile)))

func _click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for pressed: bool in [true, false]:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.position = point
		button.global_position = point
		button.pressed = pressed
		root.push_input(button, true)

func _issue(message: String) -> Dictionary:
	_errors.append("%s: %s" % [_recipe["id"], message])
	print("FEL77 ISSUE " + _errors.back())
	return {}

static func _coord(tile: Vector2i) -> String:
	return "%d:%d" % [tile.x, tile.y]

func _headless_draw_boundary() -> void:
	# Production Pass and feedback coroutines wait for this boundary. The
	# dummy renderer does not emit it. No pixels are read in the dry run.
	RenderingServer.frame_post_draw.emit()
