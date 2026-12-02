extends "res://tools/inspection_fixture.gd"
## Resume each saved inspection fight through MainMenu Continue, then drive
## the existing card/board clicks or the existing Pass action.
const Cases = preload("res://tools/fel75/cases.gd")
const Observe = preload("res://tools/fel76/observe.gd")
const Comparison = preload("res://tools/fel76/comparison.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Biomes = preload("res://scripts/biome_library.gd")
const GuardianRules = preload("res://scripts/guardian_combat_rules.gd")
const Clock = preload("res://scripts/presentation_clock.gd")
const SIZE := Vector2i(1920, 1080)
const AWAIT_READY_MS := 60000
const FRAME_LIMIT := 1200
const PASS_LIMIT := 8
const PASS_RETRY_GAP := 12
const EXIT_WAIT_MS := 8000

var _dry: bool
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
	_output = OS.get_environment("FEL76_OUTPUT")
	if _dry: process_frame.connect(_headless_draw_boundary)
	if _output.is_empty() or ParallelRuntime.current_namespace().is_empty() or OS.get_environment("LABYRINTH_CEL_LOOK") != "all":
		_fail("Use tools/fel76/native.sh with a fresh output directory.")
		return
	if not _dry and (Engine.get_write_movie_path().is_empty() or Clock._read_movie_fps() != 60):
		_fail("Native census requires the 60 fps MovieWriter clock.")
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = SIZE
	root.content_scale_factor = 1.0
	root.mode = Window.MODE_WINDOWED
	root.size = SIZE
	var selection: String = OS.get_environment("FEL76_STRIKE")
	var rows: Array[Dictionary]
	var requested: int = 0
	for recipe: Dictionary in Cases.all():
		if not selection.is_empty() and recipe["id"] != selection: continue
		requested += 1
		_recipe = recipe
		var row: Dictionary = await _take(Comparison.FULL)
		await _close_fight()
		if not row.is_empty():
			if not _dry:
				var paired: Dictionary = {}
				var isolated: bool = row["kind"] != "bespoke" or not row["contact_painters"].is_empty()
				var modes: Array = Comparison.PASSES if isolated else [Comparison.FLOOR]
				for mode: String in modes:
					var diagnostic: Dictionary = await _take(mode)
					await _close_fight()
					if not diagnostic.is_empty(): paired[mode] = diagnostic
				row["comparisons"] = paired
			rows.append(row)
		if _failed: break
	var saved: bool = Observe.write_json(_output.path_join("manifest.json"), {"version": 1, "native": not _dry,
		"fps": 60, "size": [SIZE.x, SIZE.y], "ui_scale": 1.0, "strikes": rows, "errors": _errors})
	for row: Dictionary in rows:
		print("FEL76 FOUND %s contact_frame=%d" % [row["strike_id"], row["contact_frame"]])
	for issue: String in _errors: printerr("FEL76 " + issue)
	if not saved: printerr("FEL76 could not write manifest")
	var passed: bool = saved and requested > 0 and requested == rows.size() and not _failed and _errors.is_empty()
	print("FEL76 %s %s: %d/%d contacts | %s" % ["HEADLESS" if _dry else "NATIVE",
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

func _take(mode: String) -> Dictionary:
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
	if _recipe["id"] == "crowd-sweep":
		var details: Button = _scene.get("_enemy_intent_toggle_button")
		var point: Vector2 = details.get_global_transform_with_canvas() * (details.size * 0.5)
		_click(point)
		await process_frame
		if not bool(_scene.get("_show_all_enemy_intents")): return _issue("Details click did not open the crowd intents")
	if not _recipe.get("illuminate", "").is_empty():
		if not await _play_card(_recipe["illuminate"], _recipe["tile"]):
			return _issue("Illuminate click flow did not stage")
		if not await _ready_fight(): return _issue("Illuminate did not finish")
		var live: Dictionary = _scene.get("_combat_state")
		if not _combat_engine._light_source_covers_tile(live, _recipe["tile"]):
			return _issue("Illuminate did not light the target tile")
	var observer: RefCounted = Observe.new()
	observer.begin(_board, _recipe, _output, _dry, mode)
	var comparison: RefCounted
	if mode != Comparison.FULL:
		comparison = Comparison.new()
		comparison.begin(_board, mode, _recipe["hero"] if _recipe.has("intent") else _recipe["tile"])
	# Bank a full pre-contact strip before input. Reduced motion can publish
	# its only attack pose on the first frame after the click.
	for frame: int in Observe.LEAD:
		await process_frame
	if _recipe.has("card"):
		if not await _play_card(_recipe["card"], _recipe["tile"]):
			observer.stop()
			if comparison != null: comparison.end()
			return _issue("card click flow did not stage")
	var passes: int = 0
	var last_pass: int = -PASS_RETRY_GAP
	for frame: int in FRAME_LIMIT:
		if not _recipe.has("card") and observer.contact.is_empty() and passes < PASS_LIMIT and frame - last_pass >= PASS_RETRY_GAP:
			var state: Dictionary = _scene.get("_combat_state")
			if not _scene.get("_animation_lock") and _combat_engine.is_player_turn(state):
				_scene.call("_on_pass_turn_pressed")
				passes += 1
				last_pass = frame
		await process_frame
		if observer.done: break
	observer.stop()
	if comparison != null: comparison.end()
	if not observer.failure.is_empty(): return _issue(observer.failure)
	if not observer.done:
		var state: Dictionary = _scene.get("_combat_state")
		return _issue("no completed sampled strike | last=%s | lock=%s | turn=%s | enemies=%s" % [
			observer.last_effect, _scene.get("_animation_lock"), state.get("active_actor", ""),
			state.get("enemies", []).map(func(enemy: Dictionary) -> Array:
				return [enemy["type"], enemy["pos"], enemy["intent"].get("id", "")])])
	var row: Dictionary = observer.finish()
	if row.is_empty(): return _issue(observer.failure)
	return row

func _fixture() -> Dictionary:
	var extra: Array = _recipe.get("extra", [])
	var types: PackedStringArray = [_recipe["enemy"]]
	var positions: PackedStringArray = [_coord(_recipe["tile"])]
	for unit: Dictionary in extra:
		types.append(unit["type"])
		positions.append(_coord(unit["tile"]))
	var hand: PackedStringArray = [_recipe.get("card", "brace")]
	if _recipe.has("illuminate"): hand.append(_recipe["illuminate"])
	_options = {"scenario": "combat", "seed": Cases.SEED,
		"enemy_types": ",".join(types), "enemy_positions": ",".join(positions),
		"enemy_intents": _recipe.get("intent", ""), "player_position": _coord(_recipe["hero"]),
		"hand": ",".join(hand), "equip": _recipe.get("gear", ""),
		"umbra_stage": _recipe.get("umbra", "clear"),
		"relics": "mirror_triptych" if _recipe.has("echo") else ""}
	var progression: Dictionary = _build_progression()
	for prompt: String in Tutorial.prompt_ids():
		progression = Tutorial.resolve_progression(progression, prompt)
	var run: Dictionary = _build_run_state("combat", progression)
	if _failed: return {}
	var battle: Dictionary = run["combat_state"]
	var occupied: Array[Vector2i]
	occupied.append(_recipe["hero"])
	for entrant: Dictionary in battle["enemies"]:
		occupied.append_array(_combat_engine._enemy_footprint_tiles(entrant))
	if _recipe.has("echo"): occupied.append(_recipe["echo"])
	# The real generated room stays in place. Clear only fixture footprints.
	for tile: Vector2i in occupied:
		if not PathUtils.is_passable(battle["grid"], tile):
			battle["grid"][tile.y][tile.x] = "stone"
	battle = _clear_fixture_occupant_tiles(battle, occupied)
	var primary: Dictionary = battle["enemies"][0]
	if _recipe.has("intent") and GuardianRules.has_authored_actions(primary["intent"]):
		primary["intent"] = GuardianRules.commit(_combat_engine, battle, 0, primary["intent"])
	if _recipe.has("echo"):
		battle = _combat_engine._create_illusion(battle, _recipe["echo"], 1)
	run["combat_state"] = battle
	if not ProgressionStore.save_data(progression) or not ProgressionStore.save_run_state(run):
		return _issue("could not save the isolated fight")
	return run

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
		_click_tile(state["player"]["pos"])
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
	print("FEL76 ISSUE " + _errors.back())
	return {}

static func _coord(tile: Vector2i) -> String:
	return "%d:%d" % [tile.x, tile.y]

func _headless_draw_boundary() -> void:
	# Production Pass and feedback coroutines wait for this boundary. The
	# dummy renderer does not emit it. No pixels are read in the dry run.
	RenderingServer.frame_post_draw.emit()
