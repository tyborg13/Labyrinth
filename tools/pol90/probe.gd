extends "res://tests/pre_battle_fixture.gd"

const CombatProbe = preload("./combat_probe.gd")
const LiveFights = preload("./live_fights.gd")
const KitProbe = preload("./kit_probe.gd")
const Chronicle = preload("res://tests/chronicle_probe.gd")
const EventFixture = preload("res://tests/suites/event_view_suite.gd")
const EventView = preload("res://scripts/event_view.gd")
const METEOR_EXPECTED := "At the start of your next turn this tile takes 8 damage and becomes Fire."
const METEOR_STANDING := "You are standing on it."
const EVENT_CROP := Rect2(1200, 230, 550, 640)
const CROP_MARGIN := 12.0
const STILLS := ["placed_light", "meteorfall", "boss_area", "event_wrap", "chronicle_empty", "your_kit", "noctyrax_lineup"]

var _capture_dir: String
var _capture_before: bool
var _dry_capture: bool
var _crops: Dictionary = {}
var _observations: Dictionary = {}
var _release: Dictionary = {}

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_capture_before = args.has("--release") or OS.get_environment("LABYRINTH_POL90_RELEASE") == "1"
	_capture_dir = OS.get_environment("LABYRINTH_POL90_OUTPUT")
	_dry_capture = args.has("--dry-capture")
	_run.call_deferred()

func _run() -> void:
	_setup()
	root.size = PROBE_VIEWPORT
	root.content_scale_size = PROBE_VIEWPORT
	root.content_scale_factor = 1.0
	_viewport.gui_embed_subwindows = true
	_viewport.notify_mouse_entered()
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var capture: bool = not _capture_dir.is_empty()
	var reference_path: String = OS.get_environment("LABYRINTH_POL90_BASELINE")
	if not _capture_before:
		if reference_path.is_empty():
			reference_path = get_script().resource_path.get_base_dir().path_join("release_observations.json")
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(reference_path))
		_expect(data is Dictionary and data.size() == 6, "Read the six release observations")
		if data is Dictionary: _release = data
	if capture:
		if not _dry_capture:
			_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			var preview := TextureRect.new()
			preview.texture = _viewport.get_texture()
			preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(preview)
		_expect(await LiveFights.new().run(self), "Reach the three live combat captures")
	else:
		var combat := CombatProbe.new()
		combat.proof = self
		await combat.run()
	await _event_case()
	await _chronicle_case()
	await KitProbe.run(self)
	if capture:
		for name: String in STILLS:
			_expect(_crops.has(name), name + " must reach a matching draw boundary")
		_write_json(_capture_dir.path_join("crops.json"), _crops)
	else:
		_expect(_observations.size() == 6, "Observe all six fixes")
		if _capture_before and not reference_path.is_empty(): _write_json(reference_path, _observations)
	_viewport.queue_free()
	await process_frame
	if capture:
		print("POL90 CAPTURE %s states=%d" % ["FAIL" if _failed else "PASS", _crops.size()])
	else:
		print("POL90 %s cases=%d" % ["FAIL" if _failed else "PASS", _observations.size()])
	quit(1 if _failed else 0)

func _decision(number: int, observed: String, passed: bool) -> void:
	var key: String = str(number)
	_observations[key] = observed
	var release: String = observed if _capture_before else str(_release.get(key, "see --release run"))
	print("POL90 %d release=%s branch=%s %s" % [number, JSON.stringify(release),
		"(release run)" if _capture_before else JSON.stringify(observed), "PASS" if passed else "FAIL"])
	if _capture_before:
		print("POL90 %d release=%s %s" % [number, JSON.stringify(observed), "STALE" if passed else "REPRODUCES"])
	_expect(passed != _capture_before, "Expected %s result for fix %d" % ["release" if _capture_before else "branch", number])

func _round2(case_id: String, passed: bool, observed: String) -> void:
	print("POL90 R2 %s %s %s" % [case_id, "PASS" if passed else "FAIL", observed])
	_expect(passed, "Round 2 " + case_id)

func _write_json(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_expect(file != null, "Write " + path)
	if file != null: file.store_string(JSON.stringify(data, "\t") + "\n")

func _event_case() -> void:
	var view := EventView.new()
	_viewport.add_child(view)
	view.present(EventFixture.fixture("twin_doors"), Settings.applied_reduced_motion_enabled())
	view.finish_animation_for_test()
	await _settle()
	var row: RichTextLabel
	for choice: Button in view.choices:
		if choice.choice_id != "warm": continue
		for candidate: RichTextLabel in choice.rows:
			if str(candidate.get_meta("event_source_text", "")).begins_with("Bane: Kindled"): row = candidate
	_expect(row != null, "Twin Doors shows the Kindled choice detail")
	if row != null:
		var lines: Array[String] = _event_lines(row)
		var last: String = lines.back() if not lines.is_empty() else ""
		var passed: bool = lines.size() == 2 and last.ends_with("(2 fights)")
		_decision(4, " | ".join(lines), passed)
		if not _capture_dir.is_empty():
			await _still("event_wrap", EVENT_CROP, func() -> bool:
				return row.is_visible_in_tree() and _event_lines(row) == lines \
					and (last == "fights)" if _capture_before else passed))
	view.free()

static func _event_lines(row: RichTextLabel) -> Array[String]:
	var lines: Array[String]
	var parsed: String = row.get_parsed_text()
	for index: int in range(row.get_line_count()):
		var span: Vector2i = row.get_line_range(index)
		lines.append(parsed.substr(span.x, span.y - span.x).strip_edges().replace("\u00a0", " "))
	return lines

func _chronicle_case() -> void:
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	_viewport.add_child(menu)
	await _settle()
	var profile: Dictionary = Chronicle.seeded_profile()
	var panel: Control = menu.get_node("ChroniclePanel")
	panel.open(profile, false)
	await _settle()
	var row: Control = panel.find_child("ChronicleBuildRow", true, false)
	var full_ok: bool = not row.find_children("Gear_*", "Button", true, false).is_empty() \
		and not row.find_children("Relic_*", "Button", true, false).is_empty()
	var record: Dictionary = profile[ProgressionStore.CHRONICLE_RECORDS_KEY][0]
	record["gear"] = []
	record["relics"] = []
	panel.open(profile, false)
	await _settle()
	row = panel.find_child("ChronicleBuildRow", true, false)
	var gear: Control = row.get_node("ChronicleGear")
	var relics: Control = row.get_node("ChronicleRelics")
	var gear_text: String = _labels_text(gear)
	var relic_text: String = _labels_text(relics)
	var expected := func() -> bool:
		if _capture_before: return _labels_text(gear) == "GEAR" and _labels_text(relics) == "RELICS"
		return _empty_column(gear, "No gear this time.") and _empty_column(relics, "No relics this time.")
	_decision(5, gear_text.replace("\n", " ") + " | " + relic_text.replace("\n", " "),
		full_ok and _empty_column(gear, "No gear this time.") and _empty_column(relics, "No relics this time."))
	if not _capture_dir.is_empty():
		await _still("chronicle_empty", row.get_global_rect(), func() -> bool:
			return row.is_visible_in_tree() and expected.call())
	menu.free()

func _empty_column(column: Control, expected: String) -> bool:
	for label: Label in column.find_children("*", "Label", true, false):
		if label.text != expected: continue
		return label.get_theme_font_size("font_size") == 17 and label.get_theme_color("font_color") == Palette.TEXT_3 \
			and label.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT \
			and is_equal_approx(label.global_position.x, column.global_position.x)
	return false

func _entry_text(encoded: String, title: String) -> String:
	for entry: Dictionary in CombatProbe.TileTooltip.decode(encoded):
		if entry["title"] == title: return entry["description"]
	return ""

func _tile_popup(board: Control) -> Window:
	for child: Node in board.get_children():
		if child is Window and child.visible and child.get_theme_type_variation() == &"TooltipPanel":
			return child
	return null

func _standing_still(name: String, scene: Node, tile: Vector2i, frame_matches: Callable) -> bool:
	var board: Control = scene.get("board_view")
	board.dismiss_tooltip_popups()
	await _pointer(Vector2.ZERO)
	var router: Node = root.get_node("InputRouter")
	router.call("set_forced_state_for_test", "controller", "xbox")
	scene.call("_controller_enter_board", true)
	scene.call("_controller_set_board_tile", tile)
	var cursor: Control = scene.get("_controller_analog_cursor")
	await process_frame
	await process_frame
	var detail: Control = cursor.get("_detail_panel")
	var captured: bool = detail != null and detail.is_visible_in_tree() \
		and await _still(name, detail.get_global_rect(), frame_matches)
	router.call("set_forced_state_for_test", "pointer", "xbox")
	router.call("clear_forced_state_for_test")
	return captured

func _still(name: String, rect: Rect2, frame_matches: Callable) -> bool:
	if not _dry_capture:
		await RenderingServer.frame_pre_draw
		if not frame_matches.call(): return false
		await RenderingServer.frame_post_draw
	else:
		await process_frame
		await process_frame
	if not frame_matches.call(): return false
	var frame: Rect2 = _viewport.get_visible_rect()
	var crop: Rect2 = rect.grow(CROP_MARGIN).intersection(frame)
	if not crop.has_area(): return false
	if not _dry_capture:
		var image: Image = _viewport.get_texture().get_image()
		var path: String = _capture_dir.path_join(name + ".png")
		if image == null or image.get_size() != PROBE_VIEWPORT or image.save_png(path) != OK:
			return false
		print(path)
	_crops[name] = [floori(crop.position.x), floori(crop.position.y), ceili(crop.end.x), ceili(crop.end.y)]
	return true
