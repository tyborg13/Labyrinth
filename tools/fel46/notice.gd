extends SceneTree

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Cel = preload("res://scripts/cel_look.gd")
const Grimoire = preload("res://scripts/grimoire_library.gd")
const Run = preload("res://scripts/run_engine.gd")
const Transition = preload("res://scripts/section_transition.gd")
const Persistence = preload("res://scripts/run_persistence.gd")
const Notifications = preload("res://scripts/run_notification_queue.gd")
const Hearth = preload("res://tests/suites/ember_hearth_suite.gd")
const Fight = preload("res://tools/fel28/fixtures.gd")
const RESOLUTION := Vector2i(1920, 1080)
const UI_SCALE := 1.0
const FRAME_COUNT := 5
const SETTLE_FRAMES := 4
const FIXTURE_SETTLE_SECONDS := 0.3
const CROP_PADDING := 80
const WIDTH := 398.0
const GAP := 12.0
const TOLERANCE := 1.0
const RELEASE_HEIGHT := 106.0
const FIXTURE_SEED := 88100
const LONG_RAIL_EXTRA_TILES := [Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2), Vector2i(7, 2)]
const LONG_RAIL_MIN_UNITS := 8
const RAIL_PROBE_SHIFT := 30.0
const COMBAT_HUD_IDS := ["card_plays", "movement", "hand", "pass", "draw", "discard"]
const HEARTH_HP := 8
const HEARTH_EMBERS := 180
const DEPARTURE_NOTICE := "Could not save. Try again before leaving."
const GRIMOIRE_IDS := ["basic:run", "combat:turn_clock", "character:emaciated_man", "enemy:crawler"]
const NATIVE_CASES := ["grimoire_1", "notice_plus_grimoire", "combat_2", "combat_long_rail", "campfire"]

var _canvas: SubViewport
var _scene: Node
var _panel: Control
var _label: RichTextLabel
var _baseline: bool
var _bottoms: Dictionary = {}
var _output: String
var _failed := false
var _cases := 0
var _short_rail_left := INF

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	_baseline = OS.get_cmdline_user_args().has("--baseline")
	var bottoms_path := _arg("--bottoms")
	_output = _arg("--output")
	if not _baseline:
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(bottoms_path))
		if not data is Dictionary:
			push_error("FEL46 requires --bottoms from its --baseline run")
			quit(1)
			return
		_bottoms = data
	if not _output.is_empty() and (DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(_output) != OK):
		push_error("FEL46 captures require a native renderer and a writable output directory")
		quit(1)
		return
	if not _output.is_empty() and (Cel.mode != "all" or not FileAccess.file_exists("res://cel_look_variants/manifest.json")):
		push_error("FEL46 native proof requires the cel-look manifest and LABYRINTH_CEL_LOOK=all")
		quit(1)
		return
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = UI_SCALE
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	Settings.save_settings(settings)
	Settings.apply_settings(settings, root, false)
	root.size = RESOLUTION
	root.content_scale_size = RESOLUTION
	_canvas = SubViewport.new()
	_canvas.size = RESOLUTION
	_canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_canvas)

	var grimoire := Grimoire.notice_for_added_entries(GRIMOIRE_IDS)
	await _open_scene()
	_state()["notice"] = ""
	_state()[Grimoire.NOTICE_KEY] = grimoire
	await _check_case("grimoire_1", grimoire, _scene._refresh_persistent_run_notice, true)
	_state()["notice"] = Run.MISSED_EQUIPMENT_NOTICE
	await _check_case("notice_plus_grimoire", Run.MISSED_EQUIPMENT_NOTICE + "\n" + grimoire, _scene._refresh_persistent_run_notice)

	if not await _open_combat(false):
		push_error("FEL46 could not prepare a combat room")
		quit(1)
		return
	var combat: Dictionary = _scene.get("_combat_state")
	var lines: Array = combat.get("log", [])
	var one_line: String = lines.back() if not lines.is_empty() else Run.MISSED_EQUIPMENT_NOTICE
	var two_lines := one_line + "\n" + Run.MISSED_EQUIPMENT_NOTICE
	await _check_case("combat_1", one_line, _scene._show_combat_log_message.bind(one_line), true)
	await _check_case("combat_2", two_lines, _scene._show_combat_log_message.bind(two_lines), true)
	_short_rail_left = _rail_paint_rect().position.x
	if not _baseline and _output.is_empty():
		await _check_live_rail(two_lines)
	if not await _open_combat(true):
		push_error("FEL46 could not prepare the long-rail combat room")
		quit(1)
		return
	await _check_case("combat_long_rail", two_lines, _scene._show_combat_log_message.bind(two_lines))

	await _open_scene()
	Hearth.setup(_scene, HEARTH_HP, HEARTH_EMBERS, false, true)
	_scene.call("_close_large_map")
	await Hearth.wait_ready(self)
	_require(Hearth.panel(_scene, 0).is_visible_in_tree(), "live Hearth choices")
	_state()["notice"] = ""
	_state()[Grimoire.NOTICE_KEY] = grimoire
	await _check_case("campfire", grimoire, _scene._refresh_persistent_run_notice)

	if _output.is_empty():
		await _open_scene()
		var room: Dictionary = _scene.get("_run_engine").room_metadata(_state(), _state()["current_room"])
		var dialogue: Dictionary = _scene.get("_dialogue_engine").build_room_dialogue(room, _state(), _scene.get("_progression"))
		_scene.call("_start_dialogue", dialogue)
		_scene.call("_complete_current_dialogue_line")
		await _settle()
		var speaker: Label = _scene.get("_dialogue_name_label")
		_require(bool(_scene.get("_dialogue_active")) and speaker.text == "Emaciated Man", "dialogue fixture")
		_state()["notice"] = ""
		_state()[Grimoire.NOTICE_KEY] = grimoire
		await _check_case("dialogue", grimoire, _scene._refresh_persistent_run_notice)

		await _open_scene()
		_scene.call("_show_run_end_recap", "embrace")
		var recap: Control = _scene.get("_run_end_recap")
		recap.call("skip_presentation")
		await _settle()
		_require(recap.is_visible_in_tree(), "recap fixture")
		await _check_case("departure", DEPARTURE_NOTICE, Notifications.show_departure_failure.bind(_scene, DEPARTURE_NOTICE))

		await _open_scene()
		_scene.call("_open_menu_overlay")
		_scene.call("_show_combat_log_message", Run.MISSED_EQUIPMENT_NOTICE)
		var queue: Node = _scene.get_node(Notifications.NODE_NAME)
		queue.fixed_clock = true
		_require(not _panel.visible and not queue.queued.is_empty(), "full panel holds queued notice")
		await _check_case("queued", Run.MISSED_EQUIPMENT_NOTICE, _scene._close_menu_overlay, true)

		await _open_scene()
		_scene.set("_victory_checkpoint_failed", true)
		_scene.set("_reward_save_key", Persistence.reward_checkpoint_key(_state()))
		_state()[Grimoire.NOTICE_KEY] = ""
		await _check_case("longest", Transition.SAVE_FAILURE_NOTICE, _scene._refresh_persistent_run_notice)
		if not _baseline:
			await _check_growth()

	if _baseline and not _failed:
		var output_file := FileAccess.open(bottoms_path, FileAccess.WRITE)
		_require(output_file != null, "write baseline bottoms")
		if output_file != null:
			output_file.store_string(JSON.stringify(_bottoms, "\t", true) + "\n")
	_scene.queue_free()
	await process_frame
	print("FEL46 %s%s cases=%d" % ["BASELINE " if _baseline else "", "FAIL" if _failed else "PASS", _cases])
	quit(1 if _failed else 0)

func _open_scene() -> void:
	if is_instance_valid(_scene):
		_scene.queue_free()
		await process_frame
	Store.clear_saved_run()
	Store.save_data(Store.default_data())
	_scene = load("res://scenes/run_scene.tscn").instantiate()
	_canvas.add_child(_scene)
	_panel = _scene.get("log_overlay")
	_label = _scene.get("log_label")
	await process_frame
	_scene.call("_close_dialogue")
	await _settle()
	_scene.call("_close_large_map")
	await _settle_placement()
	_state()["notice"] = ""
	_state()[Grimoire.NOTICE_KEY] = ""
	_scene.call("_refresh_persistent_run_notice")
	await _settle()

func _combat_run() -> Dictionary:
	var engine := Run.new()
	var profile: Dictionary = _scene.get("_progression")
	var run := engine.create_new_run(FIXTURE_SEED, profile)
	for room: Vector2i in engine.available_moves(run):
		var next := engine.move_to_room(run, room)
		if next.get("mode") == "combat" and not next.get("combat_state", {}).is_empty():
			return next
	return {}

func _open_combat(long_rail: bool) -> bool:
	await _open_scene()
	var fight := _combat_run()
	if fight.is_empty(): return false
	_scene.call("_load_run_state", fight)
	Fight.stage(_scene, "midfight")
	if long_rail:
		var state := _state().duplicate(true)
		var layout: Dictionary = state["current_room_layout"]
		var enemies: Array = layout["enemies"]
		for tile: Vector2i in LONG_RAIL_EXTRA_TILES:
			enemies.append(Fight.unit(enemies.size() + 1, "crawler", tile))
		var combat: Dictionary = _scene._combat_engine.create_combat(Fight.FIXTURE_SEED, layout, {
			"hp": Fight.TEST_HEALTH, "max_hp": Fight.TEST_HEALTH, "deck_cards": ["whirlwind_slash"], "hand_size": 1,
		})
		combat["umbra"]["radius"] = 99
		state["combat_state"] = combat
		_scene.call("_load_run_state", state)
	_scene.call("_close_large_map")
	await _settle_placement()
	return _state().get("mode") == "combat"

func _state() -> Dictionary:
	return _scene.get("_run_state")

func _check_case(id: String, expected: String, paint: Callable, first_frame: bool = false) -> void:
	var frames_ok := true
	var samples := FRAME_COUNT if first_frame else 1
	var sample: Dictionary
	var combat := id.begins_with("combat_")
	var hud_minima: Dictionary = {}
	for i in range(samples):
		await process_frame
		if i == 0: paint.call()
		await _draw_boundary()
		sample = _measure()
		var rail: Rect2 = sample.rail
		var rect: Rect2 = sample.rect
		if combat:
			for key: String in COMBAT_HUD_IDS:
				hud_minima[key] = minf(hud_minima.get(key, INF), _hud_gap(key, rect))
		var horizontal_ok := _combat_clearance(rect, rail, hud_minima) if combat else not rail.has_area() and _close(rect.end.x, _home_right(id))
		var frame_ok := _geometry_matches(sample) and horizontal_ok and _panel.is_visible_in_tree() and _label.text == expected
		frames_ok = frames_ok and frame_ok
		if first_frame:
			print("FEL46 FRAME case=%s frame=%d rect=%s text=%s text_h=%s gap_top=%s gap_bottom=%s rail_gap=%s" % [
				id, i + 1, rect, JSON.stringify(_label.text), sample.text_h, sample.top, sample.bottom_gap, _rail_gap_text(rect, rail)])
	if first_frame:
		print("FEL46 FIRST_FRAME case=%s frames=%d %s" % [id, samples, "PASS" if frames_ok else "FAIL"])
	var rect: Rect2 = sample.rect
	if _baseline:
		_bottoms[id] = {"bottom": rect.end.y, "right": rect.end.x}
	var base_bottom := float((_bottoms.get(id, {}) as Dictionary).get("bottom", INF))
	var rail: Rect2 = sample.rail
	var matches_case := _panel.is_visible_in_tree() and _label.text == expected and _close(rect.size.x, WIDTH)
	matches_case = matches_case and combat == rail.has_area()
	if id == "combat_long_rail":
		var combat_state: Dictionary = _scene.get("_combat_state")
		var units: int = (combat_state["enemies"] as Array).size() + 1
		var extends_past_top := _paint_rect(_scene.get("_turn_order_bar")).end.y > rect.position.y
		var same_column := _close(rail.position.x, _short_rail_left)
		print("FEL46 LONG_RAIL units=%d extends_past_notice_top=%s same_column=%s" % [units, extends_past_top, same_column])
		matches_case = matches_case and units >= LONG_RAIL_MIN_UNITS and extends_past_top and same_column
	var passed := matches_case and (_baseline or (frames_ok and _close(rect.end.y, base_bottom)))
	print("FEL46 NOTICE case=%s lines=%d panel=%sx%s text_h=%s gap_top=%s gap_bottom=%s bottom=%s base_bottom=%s right=%s rail_left=%s rail_gap=%s %s" % [
		id, _label.get_line_count(), rect.size.x, rect.size.y, sample.text_h, sample.top, sample.bottom_gap,
		rect.end.y, base_bottom, rect.end.x, str(rail.position.x) if combat else "none", _rail_gap_text(rect, rail),
		"PASS" if passed else "FAIL"])
	if combat:
		print("FEL46 HUD_GAPS case=%s card_plays=%.2f movement=%.2f hand=%.2f pass=%.2f draw=%.2f discard=%.2f" % [
			id, hud_minima.card_plays, hud_minima.movement, hud_minima.hand, hud_minima.pass, hud_minima.draw, hud_minima.discard])
	_require(passed, id)
	if _output.is_empty() or id in NATIVE_CASES:
		_cases += 1
	if not _output.is_empty() and id in NATIVE_CASES:
		_capture(id, rect)

func _measure() -> Dictionary:
	var rect := _paint_rect(_panel)
	var label_top := _paint_rect(_label).position.y
	var text_height := _label.get_content_height()
	return {"rect": rect, "text_h": text_height, "top": label_top - rect.position.y,
		"bottom_gap": rect.end.y - label_top - text_height, "rail": _rail_paint_rect()}

func _paint_rect(control: Control) -> Rect2:
	if not is_instance_valid(control) or not control.is_visible_in_tree(): return Rect2()
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)

func _rail_paint_rect() -> Rect2:
	var portraits := _paint_rect(_scene.get("_turn_order_bar"))
	var details := _paint_rect(_scene.get("_enemy_intent_toggle_button"))
	if not portraits.has_area(): return details
	return portraits.merge(details) if details.has_area() else portraits

func _rail_gap_text(notice: Rect2, rail: Rect2) -> String:
	return str(rail.position.x - notice.end.x) if rail.has_area() else "none"

func _home_right(id: String) -> float:
	return float((_bottoms.get(id, {}) as Dictionary).get("right", INF))

func _combat_clearance(notice: Rect2, rail: Rect2, hud_minima: Dictionary) -> bool:
	if not rail.has_area() or notice.intersects(rail) or not _close(rail.position.x - notice.end.x, GAP):
		return false
	for gap: float in hud_minima.values():
		if not is_finite(gap) or gap < 0.0: return false
	return true

func _hud_gap(key: String, notice: Rect2) -> float:
	var controls: Array[Node]
	match key:
		"card_plays": controls.append(_scene.get("_play_meter"))
		"movement": controls.append(_scene.get("_movement_meter"))
		"hand": controls = _scene.get("hand_box").get_children()
		"pass": controls.append(_scene.find_child("PassPreviewChip", true, false))
		"draw": controls.append(_scene.get("draw_pile"))
		"discard": controls.append(_scene.get("discard_pile"))
	var smallest := INF
	for control: Node in controls:
		var other := _paint_rect(control as Control)
		if not other.has_area(): continue
		var separation := notice.position.max(other.position) - notice.end.min(other.end)
		var gap := maxf(separation.x, separation.y) if notice.intersects(other) else separation.max(Vector2.ZERO).length()
		smallest = minf(smallest, gap)
	return smallest

func _check_live_rail(expected: String) -> void:
	var anchor: Control = _scene.get("_turn_order_anchor")
	var start := anchor.position
	var original := _paint_rect(_panel)
	await process_frame
	anchor.position.x += RAIL_PROBE_SHIFT
	await _draw_boundary()
	var moved := _paint_rect(_panel)
	var rail := _rail_paint_rect()
	var followed := _close(moved.end.x - original.end.x, RAIL_PROBE_SHIFT) and _close(rail.position.x - moved.end.x, GAP)
	await process_frame
	anchor.hide()
	await _draw_boundary()
	var hidden := _paint_rect(_panel)
	var restored_home := _close(hidden.end.x, _home_right("grimoire_1")) and not _rail_paint_rect().has_area()
	await process_frame
	anchor.position = start
	anchor.show()
	await _draw_boundary()
	var shown := _paint_rect(_panel)
	var restored_combat := shown.is_equal_approx(original) and _close(_rail_paint_rect().position.x - shown.end.x, GAP)
	var fixed_size := moved.size.is_equal_approx(original.size) and hidden.size.is_equal_approx(original.size)
	var fixed_bottom := _close(moved.end.y, original.end.y) and _close(hidden.end.y, original.end.y)
	var ok := followed and restored_home and restored_combat and fixed_size and fixed_bottom and _label.text == expected
	print("FEL46 LIVE_RAIL original_right=%s moved_right=%s hidden_right=%s shown_right=%s %s" % [
		original.end.x, moved.end.x, hidden.end.x, shown.end.x, "PASS" if ok else "FAIL"])
	_require(ok, "live rail follows movement and visibility on the first frame")

func _check_growth() -> void:
	# Two wrapped lines on each side of the explicit break exceed the old box.
	var text := Transition.SAVE_FAILURE_NOTICE + "\n" + Transition.SAVE_FAILURE_NOTICE
	var home := _panel.get_global_rect().end
	await process_frame
	_scene._show_combat_log_message(text)
	await _draw_boundary()
	var grown := _measure()
	var grown_rect: Rect2 = grown.rect
	var growth_ok := _geometry_matches(grown) and _label.text == text and _panel.visible \
		and grown_rect.size.y > RELEASE_HEIGHT and grown_rect.end.is_equal_approx(home)
	print("FEL46 GROW_UP rect=%s text_h=%s bottom=%s home_bottom=%s %s" % [
		grown_rect, grown.text_h, grown_rect.end.y, home.y, "PASS" if growth_ok else "FAIL"])
	_require(growth_ok, "grow upward beyond release height")
	await process_frame
	_scene._show_combat_log_message(Run.MISSED_EQUIPMENT_NOTICE)
	await _draw_boundary()
	var shrunk := _measure()
	var shrunk_rect: Rect2 = shrunk.rect
	var shrink_ok := _geometry_matches(shrunk) and _label.text == Run.MISSED_EQUIPMENT_NOTICE and _panel.visible \
		and _label.get_line_count() == 1 and shrunk_rect.end.is_equal_approx(home)
	print("FEL46 SHRINK rect=%s text_h=%s bottom=%s home_bottom=%s %s" % [
		shrunk_rect, shrunk.text_h, shrunk_rect.end.y, home.y, "PASS" if shrink_ok else "FAIL"])
	_require(shrink_ok, "shrink immediately when the visible text changes")
	await process_frame
	_scene.set("_victory_checkpoint_failed", false)
	_scene._refresh_persistent_run_notice()
	await _draw_boundary()
	var floor_ok := not _panel.visible and _label.text.is_empty() and _panel.size.y >= shrunk_rect.size.y - TOLERANCE
	print("FEL46 LINE_FLOOR height=%s one_line=%s %s" % [
		_panel.size.y, shrunk_rect.size.y, "PASS" if floor_ok else "FAIL"])
	_require(floor_ok, "one-line floor when the notice is empty")

func _geometry_matches(sample: Dictionary) -> bool:
	var rect: Rect2 = sample.rect
	return _close(rect.size.x, WIDTH) and _close(rect.size.y, sample.text_h + 2.0 * GAP) and \
		_close(sample.top, GAP) and _close(sample.bottom_gap, GAP)

func _close(a: float, b: float) -> bool:
	return absf(a - b) <= TOLERANCE

func _capture(id: String, notice: Rect2) -> void:
	var full := _canvas.get_texture().get_image()
	var padded := notice.grow(CROP_PADDING)
	var start := Vector2i(padded.position.floor())
	var end := Vector2i(padded.end.ceil())
	var crop_rect := Rect2i(start, end - start).intersection(Rect2i(Vector2i.ZERO, RESOLUTION))
	var crop := full.get_region(crop_rect)
	var full_path := _output.path_join(id + ".png")
	var crop_path := _output.path_join(id + "_crop.png")
	_require(full.get_size() == RESOLUTION and full.save_png(full_path) == OK, "write " + full_path)
	_require(crop_rect.has_area() and crop.get_size() == crop_rect.size and crop.save_png(crop_path) == OK, "write " + crop_path)
	print(full_path)
	print(crop_path)
	print("FEL46 CROP case=%s rect=%s path=%s" % [id, crop_rect, crop_path])

func _require(ok: bool, description: String) -> void:
	if not ok:
		_failed = true
		print("FEL46 CHECK FAILED " + description)

func _draw_boundary() -> void:
	if DisplayServer.get_name() == "headless":
		# Deferred container sorts and minimum-size updates flush before this callback.
		await create_timer(0.0).timeout
	else:
		await RenderingServer.frame_post_draw


func _settle_placement() -> void:
	await create_timer(FIXTURE_SETTLE_SECONDS).timeout
	await _settle()

func _settle() -> void:
	for i in range(SETTLE_FRAMES):
		await process_frame

func _arg(flag: String) -> String:
	var args := OS.get_cmdline_user_args()
	var index := args.find(flag)
	return args[index + 1] if index >= 0 and index + 1 < args.size() else ""
