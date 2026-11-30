extends SceneTree

const Fixture = preload("res://tools/snare_inspection.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Run = preload("res://scripts/run_engine.gd")
const Rules = preload("res://scripts/snare_room_rules.gd")
const Countdown = preload("res://scripts/board_snare_countdown.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Renderer = preload("res://tests/suites/encounter_tables_suite.gd")
const Cel = preload("res://scripts/cel_look.gd")
const TooltipProof = preload("res://tests/suites/empower_seal_tooltip_suite.gd")
const SIZE := Vector2i(1920, 1080)
const UI_SCALE := 1.0
const AIM_CARD := "quick_stab"
const POINTER_OFF_BOARD := Vector2(1, 1)
const SETTLE_SECONDS := 0.35
const READY_TIMEOUT_SECONDS := 20.0
const PROBE_ZOOM := 1.25
const STATES := ["rest", "hover", "aim", "show_all"]

var _canvas: SubViewport
var _scene: Node
var _board: Control
var _binder: Dictionary
var _key: String
var _tile: Vector2i
var _reference: bool
var _output: String
var _release_images: String
var _failures: Array[String]

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	_reference = OS.get_cmdline_user_args().has("--reference")
	_output = _arg("--output")
	_release_images = _arg("--release-images")
	var snapshot := _arg("--snapshot")
	if not _output.is_empty():
		if DisplayServer.get_name() == "headless" or Cel.mode != "all" or not FileAccess.file_exists("res://cel_look_variants/manifest.json"):
			push_error("FEL50 captures require a native renderer and the cel-look manifest in all mode")
			quit(1)
			return
		if DirAccess.make_dir_recursive_absolute(_output) != OK:
			push_error("FEL50 cannot create the capture directory")
			quit(1)
			return
	elif snapshot.is_empty():
		push_error("FEL50 headless proof requires --snapshot")
		quit(1)
		return

	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = UI_SCALE
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	Settings.save_settings(settings)
	Settings.apply_settings(settings, root, false)
	root.content_scale_size = SIZE
	root.size = SIZE
	_canvas = SubViewport.new()
	_canvas.size = SIZE
	_canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_canvas.gui_embed_subwindows = true
	root.add_child(_canvas)
	_canvas.notify_mouse_entered()

	var run := Run.new()
	var combat := Combat.new()
	var profile: Dictionary = Tutorial.complete_tutorial(Store.default_data())
	Store.save_data(profile)
	var source: Dictionary = run.create_new_run(Fixture.FIXTURE_SEED, profile)
	var state: Dictionary = Fixture.build(run, combat, source, {})
	var battle: Dictionary = state["combat_state"]
	if not _stage_aim(battle):
		push_error("FEL50 fixture has no adjacent floor for the aim card")
		quit(1)
		return
	_scene = load("res://scenes/run_scene.tscn").instantiate()
	_canvas.add_child(_scene)
	await process_frame
	_scene.call("_load_run_state", state)
	if bool(_scene.get("_dialogue_active")): _scene.call("_close_dialogue")
	_board = _scene.get("board_view")
	await _move_pointer(POINTER_OFF_BOARD)
	if not _output.is_empty(): await _wait_for_renderer(battle)
	var reference_facts: Dictionary = {}
	if not _reference and not snapshot.is_empty():
		var file := FileAccess.open(snapshot, FileAccess.READ)
		if file == null:
			push_error("FEL50 cannot read the release snapshot " + snapshot)
			quit(1)
			return
		reference_facts = file.get_var()
	var facts: Dictionary = {}
	for state_name: String in STATES:
		await _enter_state(state_name)
		var count_before := _failures.size()
		var fact := _facts(state_name)
		facts[state_name] = fact
		if not reference_facts.is_empty():
			var old: Dictionary = reference_facts[state_name]
			_expect(old["chip"] == fact["chip"] and old["tooltip"] == fact["tooltip"], state_name + " keeps the countdown and its tooltip")
			_expect(old["lethal"] == fact["lethal"] and old["health_rect"] == fact["health_rect"], state_name + " keeps the health layout and lethal forecast")
			if _failures.size() == count_before:
				print("FEL50 SEAL state=%s release_text=%s branch_text=none PASS" % [state_name, old["text"]])
			_check_chip(state_name, old, fact)
		if not _output.is_empty() and state_name in ["rest", "aim"] and _failures.is_empty():
			await _capture(state_name)
	if not _reference and _failures.is_empty():
		var rest: Rect2 = facts["rest"]["geometry"]["chip"]
		_check_chip_still(facts, rest)
		await _check_chip_hover(rest, facts["rest"]["tooltip"])
		_check_chip_zoom()
	if _reference and not snapshot.is_empty() and _failures.is_empty():
		var file := FileAccess.open(snapshot, FileAccess.WRITE)
		_expect(file != null, "release snapshot is writable")
		if file != null:
			file.store_var(facts)
			print("FEL50 RELEASE snapshot=%s states=%d" % [snapshot, facts.size()])
	_canvas.queue_free()
	await process_frame
	for failure: String in _failures: push_error(failure)
	quit(0 if _failures.is_empty() else 1)

func _stage_aim(battle: Dictionary) -> bool:
	# Staging only: place the hero on an unoccupied floor by the door so the
	# starter card can reproduce the lethal aim without advancing the countdown.
	var occupied: Dictionary = {}
	var combat := Combat.new()
	for enemy: Dictionary in battle["enemies"]: occupied[enemy["pos"]] = true
	for prop: Dictionary in battle["terrain"]: occupied[prop["pos"]] = true
	for enemy: Dictionary in battle["enemies"]:
		if str(enemy.get("intent", {}).get("id", "")) != "snare_seal": continue
		var tile: Vector2i = enemy["pos"]
		for step: Vector2i in preload("res://scripts/path_utils.gd").DIRS_4:
			var adjacent := tile + step
			if not combat._tile_is_passable(battle, adjacent) or occupied.has(adjacent): continue
			_binder = enemy
			_key = "enemy_%d" % int(enemy["id"])
			_tile = tile
			battle["player"]["pos"] = adjacent
			battle["deck"]["hand"] = [AIM_CARD]
			return true
	return false

func _enter_state(state_name: String) -> void:
	match state_name:
		"hover":
			await _move_pointer(_board.get_global_transform_with_canvas() * _board.call("_tile_center", _tile))
		"aim":
			await _move_pointer(POINTER_OFF_BOARD)
			_scene.call("_on_card_pressed", 0)
			await _move_pointer(_board.get_global_transform_with_canvas() * _board.call("_tile_center", _tile))
		"show_all":
			await _move_pointer(POINTER_OFF_BOARD)
			_scene.call("_cancel_card_selection")
			_scene.call("_set_show_all_enemy_intents", true)
			await _settle()

func _facts(state_name: String) -> Dictionary:
	var board_state: Dictionary = _board.get("combat_state")
	var units: Dictionary = _board.call("_units_by_key", _board.call("_visible_units"))
	var unit: Dictionary = units.get(_key, {})
	var expanded: bool = _board.call("_enemy_intent_expanded", unit)
	var aimed: bool = _scene.call("_targeted_card_aiming_active")
	_expect(not unit.is_empty() and expanded == (state_name != "rest") and aimed == (state_name == "aim"), state_name + " reaches the expected presentation state")
	var expected_tooltip := Rules.seal_tooltip(board_state["objective"], _binder)
	var countdown: Array[Dictionary] = Countdown.entries(_board, unit)
	var chip := _countdown_chip()
	var label: String = "" if chip == null else (chip.get_node("Title") as Label).text
	_expect(chip != null and chip.is_visible_in_tree() and label == "Seals" + expected_tooltip.get_slice("\n", 0).trim_prefix("Seal"), state_name + " shows the live Seals chip")
	_expect(countdown.size() == 1 and countdown[0]["tooltip"] == expected_tooltip, state_name + " preserves the registered chip tooltip")
	_expect(_board.call("enemy_intent_tooltip", _key) == expected_tooltip, state_name + " preserves the Sealbinder inspection text")
	if state_name == "rest":
		var entries: Array = _scene.get("_turn_order_all_entries")
		_expect(entries.any(func(entry: Dictionary) -> bool: return str(entry.get("actor_key", "")) == _key), "the Sealbinder keeps its turn order entry")
	var layout: Dictionary = {}
	for entry: Dictionary in _board.get("_hud_layout_entries_cache"):
		if entry["actor_key"] == _key:
			layout = entry["layout"]
			break
	var lines: Array = layout.get("line_rects", [])
	var title: String = "none" if lines.is_empty() else layout["intent_name"]
	var expected_title: String = expected_tooltip.get_slice("\n", 0) if _reference and expanded else "none"
	var health_rect: Rect2 = layout.get("health_rect", Rect2())
	var lethal: bool = _board.call("_unit_is_preview_lethal", unit)
	_expect(health_rect.has_area() and lethal == aimed, state_name + " keeps the health layout and expected lethal preview")
	_expect(title == expected_title and lines.size() == (0 if expected_title == "none" else 1), state_name + " submits the expected floating text (got %s)" % title)
	var geometry := _live_chip_geometry()
	_expect(geometry["slot"] == _board.get_global_transform_with_canvas() * health_rect, state_name + " samples the published health slot")
	_expect(_bar_is_painted() == (state_name != "rest"), state_name + " has the expected bar visibility")
	return {"text": title, "chip": label, "tooltip": expected_tooltip, "health_rect": health_rect, "lethal": lethal, "geometry": geometry}

func _countdown_chip() -> Control:
	return _board.get_node_or_null("SnareSealChips/Door%d" % int(_binder["id"]))

func _live_chip_geometry() -> Dictionary:
	var chip := _countdown_chip()
	var rects: Dictionary = _board.get("_hud_health_rects_cache")
	var xform := _board.get_global_transform_with_canvas()
	var chip_rect := Rect2()
	if chip != null: chip_rect = chip.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, chip.size)
	var local_slot: Rect2 = rects.get(_key, Rect2())
	var slot: Rect2 = xform * local_slot if local_slot.has_area() else Rect2()
	var overlap := slot.intersection(chip_rect)
	var gap: float = slot.position.y - chip_rect.end.y if slot.has_area() else 0.0
	return {"chip": chip_rect, "slot": slot, "overlap": overlap.size.y, "gap": gap,
		"min_gap": _board.SNARE_CHIP_MEDALLION_GAP * (1.0 if chip == null else chip.scale.y) * xform.y.y}

func _bar_is_painted() -> bool:
	return _board.get("plate_visibility").opacity(_key) > 0.0

func _check_chip(state_name: String, old: Dictionary, fact: Dictionary) -> void:
	var before: Dictionary = old["geometry"]
	var after: Dictionary = fact["geometry"]
	var original: Rect2 = before["chip"]
	var actual: Rect2 = after["chip"]
	var slot: Rect2 = after["slot"]
	var expected_y := minf(original.position.y, slot.position.y - actual.size.y - float(after["min_gap"]))
	var count_before := _failures.size()
	_expect(slot.has_area() and before["slot"] == slot, state_name + " preserves the health slot")
	_expect(actual.size == original.size and actual.position.x == original.position.x, state_name + " preserves chip size and horizontal anchor")
	_expect(is_equal_approx(actual.position.y, expected_y) and is_zero_approx(after["overlap"]), state_name + " clears the bar by the existing gap")
	_expect(float(before["overlap"]) > 0.0, state_name + " reproduces the release chip-slot overlap")
	if _failures.size() == count_before:
		print("FEL50 CHIP state=%s release_overlap_px=%d branch_overlap_px=0 gap_px=%d PASS" % [state_name, roundi(before["overlap"]), roundi(after["gap"])])

func _check_chip_still(facts: Dictionary, rest: Rect2) -> void:
	for state_name: String in STATES:
		_expect(facts[state_name]["geometry"]["chip"] == rest, state_name + " keeps the exact resting chip rectangle")
	if _failures.is_empty(): print("FEL50 CHIP_STILL states=4 max_move_px=0 PASS")

func _check_chip_hover(rest: Rect2, expected_tooltip: String) -> void:
	_scene.call("_set_show_all_enemy_intents", false)
	await _move_pointer(POINTER_OFF_BOARD)
	_expect(not _bar_is_painted() and _live_chip_geometry()["chip"] == rest, "chip holds its position when the bar fades out")
	var point := rest.get_center()
	await _move_pointer(point)
	var popup: Window = await TooltipProof.wait_for_tooltip(self, _canvas, expected_tooltip)
	var actual: Rect2 = _live_chip_geometry()["chip"]
	_expect(_bar_is_painted() and actual == rest and actual.has_point(point), "pointer remains on the chip after revealing the bar")
	_expect(popup != null, "the original pointer position opens the exact Seal tooltip")
	if _failures.is_empty():
		print("FEL50 CHIP_HOVER pointer_on_chip_after_settle=true tooltip=%s PASS" % expected_tooltip.get_slice("\n", 0))
	await _move_pointer(POINTER_OFF_BOARD)

func _check_chip_zoom() -> void:
	# Sample the published layout before the engine processes another frame.
	var before := _live_chip_geometry()
	_board.call("set_navigation_zoom", PROBE_ZOOM)
	var moved := _live_chip_geometry()
	_expect(moved["slot"] != before["slot"] and moved["chip"] != before["chip"] and is_equal_approx(moved["gap"], moved["min_gap"]), "chip follows the zoomed health slot in the same frame")
	# The production Snare visibility rule always reveals its living Sealbinders.
	if _failures.is_empty(): print("FEL50 CHIP_SYNC zoom=true umbra=n/a PASS")

func _move_pointer(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	_canvas.push_input(motion, true)
	await _settle()

func _settle() -> void:
	await process_frame
	await create_timer(SETTLE_SECONDS).timeout

func _wait_for_renderer(battle: Dictionary) -> void:
	var deadline := Time.get_ticks_msec() + int(READY_TIMEOUT_SECONDS * 1000.0)
	var visible: Dictionary = battle.duplicate(false)
	visible["enemies"] = (battle["enemies"] as Array).filter(func(enemy: Dictionary) -> bool: return Combat.new().is_enemy_visible_to_player(battle, enemy))
	while Time.get_ticks_msec() < deadline:
		if Renderer.renderer_readiness_errors(_board, visible).is_empty(): return
		await process_frame
	_expect(false, "native actor renderer is ready")

func _capture(state_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := _canvas.get_texture().get_image()
	var filename := state_name + ".png"
	var path := _output.path_join(filename)
	_expect(image.get_size() == SIZE and image.save_png(path) == OK, "write exact-size " + state_name + " screenshot")
	print(path)
	if _release_images.is_empty(): return
	var release := Image.load_from_file(_release_images.path_join(filename))
	if release == null or release.get_size() != SIZE:
		_expect(false, "release image has the same capture size for " + state_name)
		return
	release.convert(image.get_format())
	var pair := Image.create_empty(SIZE.x * 2, SIZE.y, false, image.get_format())
	var bounds := Rect2i(Vector2i.ZERO, SIZE)
	pair.blit_rect(release, bounds, Vector2i.ZERO)
	pair.blit_rect(image, bounds, Vector2i(SIZE.x, 0))
	var pair_path := _output.path_join("comparison_" + filename)
	_expect(pair.save_png(pair_path) == OK, "write release-left, branch-right " + state_name + " comparison")
	print("FEL50 comparison: " + pair_path)

func _arg(key: String) -> String:
	var args := OS.get_cmdline_user_args()
	var index := args.find(key)
	return args[index + 1] if index >= 0 and index + 1 < args.size() else ""

func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append(message)
