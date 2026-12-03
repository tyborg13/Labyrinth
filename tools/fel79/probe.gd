extends "res://tools/inspection_fixture.gd"
## Real RunScene, resumed through the same isolated save and Continue as fel-77.
const Cases = preload("res://tools/fel79/cases.gd")
const Inputs = preload("res://tools/fel79/inputs.gd")
const FollowInputs = preload("res://tools/fel79/follow_inputs.gd")
const Observe = preload("res://tools/fel79/observe.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Biomes = preload("res://scripts/biome_library.gd")
const Clock = preload("res://scripts/presentation_clock.gd")

var _headless: bool
var _output: String
var _host: Control
var _board: Control
var _observer: RefCounted

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	call_deferred("_run_census")

func _run_census() -> void:
	_headless = DisplayServer.get_name() == "headless"
	_output = OS.get_environment("FEL79_OUTPUT")
	if _output.is_empty() or ParallelRuntime.current_namespace().is_empty() or OS.get_environment("LABYRINTH_CEL_LOOK") != "all":
		_fail("Launch the isolated census using tools/fel79/native.sh.")
		return
	if not _headless and (Engine.get_write_movie_path().is_empty() or Clock._read_movie_fps() != Cases.FPS):
		_fail("Native census requires a 60 fps MovieWriter.")
		return
	if _headless:
		Clock.use_headless_fixed_fps(Cases.FPS)
		process_frame.connect(_headless_boundary)
	else:
		RenderingServer.frame_post_draw.connect(_sample)
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = 1.0
	if not Settings.save_settings(settings):
		_fail("Could not save isolated census settings.")
		return
	Settings.apply_settings(settings, root, false)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Cases.SIZE
	root.content_scale_factor = 1.0
	root.mode = Window.MODE_WINDOWED
	root.size = Cases.SIZE
	var selection: PackedStringArray = OS.get_environment("FEL79_CASE").split(",", false)
	var which_board: String = OS.get_environment("FEL79_BOARD")
	var batch: String = OS.get_environment("FEL79_BATCH")
	var repeats: int = Cases.REPEATS if OS.get_environment("FEL79_ONCE").is_empty() else 1
	var rows: Array[Dictionary]
	var missing: int = 0
	for fixture: Dictionary in Cases.BOARDS:
		if not which_board.is_empty() and fixture["id"] != which_board: continue
		for recipe: Dictionary in Cases.all():
			if not selection.is_empty() and not selection.has(recipe["id"]): continue
			if not batch.is_empty() and Cases.batch_for(recipe) != batch: continue
			for repeat: int in range(1, repeats + 1):
				var tag: String = "%s-%s-r%d" % [fixture["id"], recipe["id"], repeat]
				print("FEL80 TRIAL " + tag)
				var row: Dictionary = await _trial(fixture, recipe, repeat, tag)
				rows.append(row)
				if not row.get("found", false):
					missing += 1
					print("FEL80 UNRESOLVED %s | %s" % [tag, row.get("error", "production milestones missing")])
				await _close_trial()
				if _failed: break
			if _failed: break
		if _failed: break
	var path: String = _output.path_join("manifest.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("Could not write census manifest.")
		return
	file.store_string(JSON.stringify({"version": 1, "fps": Cases.FPS, "size": [Cases.SIZE.x, Cases.SIZE.y],
		"ui_scale": 1.0, "cel_look": "all", "native": not _headless, "seed": Cases.SEED,
		"filtered": not selection.is_empty() or not which_board.is_empty() or not batch.is_empty() or repeats != Cases.REPEATS,
		"repeats": repeats, "rows": rows}, "\t") + "\n")
	file.close()
	print("FEL80 %s %s | %d/%d trials found | %s" % [
		"HEADLESS" if _headless else "NATIVE", "PASS" if missing == 0 and not rows.is_empty() else "INCOMPLETE",
		rows.size() - missing, rows.size(), path])
	# The report validates completeness after writing diagnostics, including on misses.
	quit(1 if _failed or rows.is_empty() else 0)

func _trial(fixture: Dictionary, recipe: Dictionary, repeat: int, tag: String) -> Dictionary:
	var row: Dictionary = {"id": recipe["id"], "group": recipe["group"], "action": recipe["action"],
		"route": recipe["route"], "board": fixture["id"], "biome": fixture["biome"], "repeat": repeat, "tag": tag}
	if recipe.has("card"): row["card"] = recipe["card"]
	if recipe.has("delivery"): row["delivery"] = recipe["delivery"]
	if recipe.has("reduced_motion"): row["reduced_motion"] = true
	var settings: Dictionary = Settings.load_settings()
	settings["reduced_motion"] = recipe.get("reduced_motion", false)
	if not Settings.save_settings(settings): return _error(row, "could not set fixture motion preference")
	var battle: Dictionary = _save_fight(fixture, recipe)
	if battle.is_empty(): return _error(row, "could not save production fixture")
	var menu: Control = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu.call("_on_continue_button_pressed")
	if not await _ready_fight(): return _error(row, "Continue did not reach an interactive fight")
	var live: Dictionary = _host.get("_combat_state")
	row["fixture"] = {"enemies": (live.get("enemies", []) as Array).size(),
		"terrain": (live.get("terrain", []) as Array).size(), "traps": (live.get("traps", []) as Array).size(),
		"biome": _board.get("_biome_id")}
	var props: int = 1 if fixture["count"] == 5 else 0
	if row["fixture"] != {"enemies": fixture["count"], "terrain": props, "traps": props, "biome": fixture["biome"]}:
		return _error(row, "resumed board differs from contract: %s" % str(row["fixture"]))
	if recipe["action"] == "heal" and int(live["player"]["hp"]) >= int(live["player"]["max_hp"]):
		return _error(row, "targetless heal needs a wounded hero")
	var inputs := Inputs.new(_host, _board, root)
	if not await inputs.stage(recipe): return _error(row, inputs.failure)
	row["input"] = inputs.receipt()
	if recipe["action"] == "pass": row["pass_wait_time"] = _combat_engine.pending_wait_time(live)
	if recipe.has("tile"): row["board_tile"] = [recipe["tile"].x, recipe["tile"].y]
	if recipe["action"] == "move":
		var action: Dictionary = _combat_engine.player_movement_action(live)
		var route: Array[Vector2i] = _combat_engine.path_for_player_action(live, action, recipe["tile"])
		row["walk_steps"] = route.size() - 1
		if row["walk_steps"] != (1 if recipe["id"] == "move-1" else 3):
			return _error(row, "production path does not have the requested step count")
	_observer = Observe.new(_host, _board, inputs, recipe, row, _output, _headless)
	var follow: RefCounted = FollowInputs.new(inputs, recipe) if recipe.has("follow") else null
	_observer.follow_inputs = follow
	while _observer.samples.size() < Cases.LEAD and _observer.failure.is_empty():
		await process_frame
	if _observer.failure.is_empty():
		_observer.start()
		inputs.deliver()
		_observer.end_dispatch()
		for frame: int in Cases.FRAME_LIMIT:
			await process_frame
			if follow != null and not _observer.samples.is_empty():
				follow.drive(Engine.get_process_frames() - _observer.input_frame, _observer.previous)
			if _observer.done() or not _observer.failure.is_empty(): break
	var result: Dictionary = _observer.finish()
	_observer = null
	if not _headless and result.get("found", false):
		var failure: String = _write_native_witness(result)
		if not failure.is_empty(): return _error(result, failure)
	return result

func _write_native_witness(result: Dictionary) -> String:
	var witness: String = _output.path_join("witness-input.png")
	if FileAccess.file_exists(witness): return ""
	var input: String = _output.path_join(result["tag"]).path_join(result["capture"]["input_image"])
	if DirAccess.copy_absolute(input, witness) != OK: return "could not copy proof-contract witness"
	print(witness)
	return ""

func _save_fight(fixture: Dictionary, recipe: Dictionary) -> Dictionary:
	Biomes.set_inspection_override(fixture["biome"])
	var primary: Vector2i = Cases.primary(recipe)
	var roster: Array[Vector2i] = [primary]
	roster.append_array(Cases.CROWDED_BACKLINE if fixture["count"] == 5 else Cases.LIGHT_BACKLINE)
	var types: PackedStringArray
	var positions: PackedStringArray
	for tile: Vector2i in roster:
		types.append(Cases.ENEMY)
		positions.append(_coord(tile))
	_options = {"scenario": "combat", "seed": Cases.SEED, "enemy_types": ",".join(types),
		"enemy_positions": ",".join(positions), "player_position": _coord(Cases.HERO),
		"hand": "%s,%s" % [recipe.get("card", "quick_stab"), Cases.FILLERS], "draw": Cases.DRAW_PILE,
		"relics": Cases.MOVEMENT_RELIC, "umbra_stage": "clear",
		"equip": recipe.get("weapon", "")}
	if recipe["action"] == "heal": _options["player_hp"] = Cases.HEAL_START_HP
	var progression: Dictionary = _build_progression()
	for prompt: String in Tutorial.prompt_ids():
		progression = Tutorial.resolve_progression(progression, prompt)
	var run: Dictionary = _build_run_state("combat", progression)
	if _failed: return {}
	var battle: Dictionary = run["combat_state"]
	var open: Array[Vector2i] = [Cases.HERO, Cases.TERRAIN, Cases.TRAP]
	open.append_array(Cases.LANE)
	open.append_array(roster)
	for tile: Vector2i in open:
		battle["grid"][tile.y][tile.x] = "stone"
	battle = _clear_fixture_occupant_tiles(battle, open)
	if fixture["count"] == 5:
		_options["trap_elements"] = "fire"
		_options["trap_positions"] = _coord(Cases.TRAP)
		_options["terrain"] = "wooden_crate@" + _coord(Cases.TERRAIN)
		battle = _apply_trap_overrides(battle)
		battle = _apply_terrain_overrides(battle)
	else:
		battle["terrain"] = []
		battle["traps"] = []
	if recipe.get("follow") == "illegal":
		battle["enemies"][0]["hp"] = Cases.ILLEGAL_FOLLOW_TARGET_HP
	if recipe["action"] == "pass" or recipe.get("follow") in ["pass-click", "pass-key", "latest"]:
		# Keep the authored enemy queue. Stage an already-in-progress activation
		# so this Pass actually hands over to enemies, with unused Card Plays.
		battle["player_turn_time_spent"] = Cases.PASS_SPENT_TIME
	run["combat_state"] = battle
	if _failed or not ProgressionStore.save_data(progression) or not ProgressionStore.save_run_state(run):
		return {}
	return battle

func _ready_fight() -> bool:
	var deadline: int = Time.get_ticks_msec() + Cases.READY_MS
	var stable: int = 0
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if not is_instance_valid(current_scene) or not current_scene.has_method("initial_presentation_is_ready"):
			continue
		_host = current_scene
		_board = _host.get("board_view")
		var state: Dictionary = _host.get("_combat_state")
		var banner: Control = _host.get("_turn_banner")
		var ready: bool = _host.call("initial_presentation_is_ready") and not state.is_empty() and _combat_engine.is_player_turn(state)
		ready = ready and not bool(_host.get("_animation_lock")) and not bool(_host.get("_dialogue_active"))
		ready = ready and int(_host.get("_animating_hand_card_index")) < 0 and (banner == null or not banner.visible)
		stable = stable + 1 if ready else 0
		if stable >= Cases.LEAD: return true
	return false

func _close_trial() -> void:
	if is_instance_valid(_host):
		var deadline: int = Time.get_ticks_msec() + Cases.CLOSE_MS
		while bool(_host.get("_animation_lock")) and Time.get_ticks_msec() < deadline:
			await process_frame
		for property: String in ["_grimoire_scrim", "_upgrade_scrim"]:
			var overlay: Control = _host.get(property)
			if Inputs.available(overlay):
				var driver := Inputs.new(_host, _board, root)
				driver.set_key(KEY_ESCAPE)
				driver.deliver()
				await process_frame
	if is_instance_valid(current_scene):
		current_scene.queue_free()
		await process_frame
	_host = null
	_board = null

func _sample() -> void:
	if _observer != null: _observer.sample()

func _headless_boundary() -> void:
	# Sample the just-completed process tick before advancing production
	# coroutines waiting on their post-draw boundary.
	_sample()
	RenderingServer.frame_post_draw.emit()

static func _error(row: Dictionary, message: String) -> Dictionary:
	row["found"] = false
	row["error"] = message
	return row

static func _coord(tile: Vector2i) -> String:
	return "%d:%d" % [tile.x, tile.y]
