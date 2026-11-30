extends "res://tests/pre_battle_fixture.gd"

const Fight = preload("res://tests/suites/sta01_mechanics_suite.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Hover = preload("res://tools/txt43/native_hover.gd")
const BookData = preload("res://scripts/grimoire_library.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Cel = preload("res://scripts/cel_look.gd")
const RUN_SEED: int = 41027
const CAPTURE_COUNT: int = 4
const POPUP_TIMEOUT_MSEC: int = 3000
const CROP_MARGIN: float = 24.0
const CLEAR_POINTER := Vector2(8, 8)
const BURROW_TYPE: String = "burrow_grub"
const BURROW_TITLE: String = "Burrow"
const BURROW_ENTRY: String = "enemy:burrow_grub"

var _output: String
var _headless: bool
var _baseline: bool
var _captures: Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_output = OS.get_environment("FEL48_OUTPUT")
	_baseline = OS.get_environment("FEL48_BASELINE") == "1"
	_headless = DisplayServer.get_name() == "headless"
	_expect(_output.is_absolute_path() and DirAccess.dir_exists_absolute(_output), "Use a prepared FEL48_OUTPUT directory.")
	_expect(Cel.mode == "all" and FileAccess.file_exists("res://cel_look_variants/manifest.json"), "Use the release Cel Look variants.")
	if _failed:
		quit(1)
		return
	_setup()
	Hover.prepare(_viewport)
	var config: Dictionary = Settings.default_settings()
	config["ui_scale"] = 1.0
	config["reduced_motion"] = true
	Settings.set_storage_path("user://fel48_settings.json")
	Settings.save_settings(config)
	Settings.apply_settings(config, null, false)
	root.size = PROBE_VIEWPORT
	root.content_scale_size = PROBE_VIEWPORT
	root.get_node("InputRouter").call("set_forced_state_for_test", "pointer", "xbox")
	var engine := RunEngine.new()
	var profile: Dictionary = Tutorial.complete_tutorial(ProgressionStore.default_data())
	var descent: Dictionary = engine.create_new_run(RUN_SEED, profile)
	var scene: Node = await _instance(descent)
	_expect(_viewport.size == PROBE_VIEWPORT and is_equal_approx(Typography.ui_scale(scene.ui_root), 1.0),
		"Native proof uses 1920x1080 at 100% UI scale.")
	await _board_case(scene, descent, BURROW_TYPE, "burrow", BURROW_TITLE, "burrow_board")
	await _board_case(scene, descent, "tharokh", "worldspine_claw", "Worldspine Claw", "worldspine_control")
	await _grimoire_case(scene)
	await _popup_case(scene, engine)
	_viewport.queue_free()
	await process_frame
	_expect(_captures.size() == CAPTURE_COUNT, "Every requested state should be captured.")
	if not _failed:
		var receipt := FileAccess.open(_output.path_join("regions.json"), FileAccess.WRITE)
		if receipt == null:
			_fail("Could not write capture regions.")
		else:
			receipt.store_string(JSON.stringify(_captures, "\t") + "\n")
	print("FEL48 NATIVE %s %s captures=%d/%d" % ["FAIL" if _failed else "PASS",
		"headless-dry-run" if _headless else "renderer", _captures.size(), CAPTURE_COUNT])
	quit(int(_failed))

func _board_case(scene: Node, descent: Dictionary, enemy_type: String, intent_id: String, title: String, id: String) -> void:
	await _pointer(CLEAR_POINTER)
	var battle: Dictionary = Fight.state(enemy_type, intent_id)
	var run_state: Dictionary = descent.duplicate(true)
	run_state["mode"] = "combat"
	run_state["current_room"] = battle["room_coord"]
	run_state["current_room_layout"] = {"grid": battle["grid"], "element": "none",
		"type": "boss" if enemy_type == "tharokh" else "combat"}
	run_state["combat_state"] = battle
	await scene._load_run_state(run_state)
	scene._close_dialogue()
	scene._close_large_map()
	await _settle()

	var board: Control = scene.board_view
	var enemy: Dictionary = battle["enemies"][0]
	var actor_key: String = "enemy_%d" % int(enemy["id"])
	var tile: Vector2i = enemy["pos"]
	var point: Vector2 = board.get_global_transform_with_canvas() * board.world_position_for_tile(tile)
	await _pointer(point)
	await _settle()
	var bounds: Rect2 = board.enemy_intent_visual_global_rect(actor_key)
	var layout: Dictionary = _board_layout(board, actor_key)
	_expect(_viewport.gui_get_hovered_control() == board and scene._hovered_board_tile == tile,
		title + " uses real board hover input.")
	_expect(bounds.has_area() and not (layout.get("rows", []) as Array).is_empty() and layout.get("intent_name", "") == title,
		title + " must be expanded in the production board layout.")
	if enemy_type == BURROW_TYPE and not layout.get("rows", []).is_empty():
		var token: Dictionary = layout["rows"][0][0]
		_expect(token.get("icon") == "burrow" and Icons.token_value_text(token) == BURROW_TITLE
			and bool(token.get("hide_intent_title_word", false)) != _baseline and not Icons.token_tooltip(token).is_empty(),
			"The expanded board preserves the Burrow icon and tooltip and only hides the branch caption.")
	await _save(id, bounds)

func _board_layout(board: Control, actor_key: String) -> Dictionary:
	for entry: Dictionary in board._hud_layout_entries_cache:
		if entry.get("actor_key") == actor_key: return entry.get("layout", {})
	return {}

func _grimoire_case(scene: Node) -> void:
	await _pointer(CLEAR_POINTER)
	var unlocked: Dictionary = BookData.unlock_entries(scene._run_state, [BURROW_ENTRY])
	scene._run_state = unlocked["state"]
	scene._on_grimoire_button_pressed()
	scene._on_grimoire_entry_pressed(BURROW_ENTRY)
	await _settle()
	var book: Control = scene._grimoire_scrim
	var moves: Control = book.find_child("GrimoireMoves", true, false)
	_expect(book.is_visible_in_tree() and book._grimoire_selected_entry == BURROW_ENTRY and moves != null,
		"Open the real Burrow Grub bestiary page.")
	if moves != null:
		var row: Control = moves.get_child(1)
		_expect((row.get_child(0).find_children("*", "TextureRect", true, false)[0] as TextureRect).texture == Icons.icon_texture("burrow"),
			"The bestiary move retains the approved Burrow icon.")
		_check_burrow_words(row)
		await _save("burrow_grimoire", moves.get_global_rect().intersection(book._grimoire_detail_scroll.get_global_rect()))
	book.close()

func _popup_case(scene: Node, engine: RefCounted) -> void:
	var state: Dictionary = _run_with_available_combat(engine)
	var coord: Vector2i = _first_available_combat_coord(engine, state)
	_expect(coord != INVALID_COORD, "The seeded run must offer a pre-battle room.")
	if coord == INVALID_COORD: return
	await scene._load_run_state(_pre_battle_state_for_room(engine, state, coord))
	scene._close_dialogue()
	scene._close_large_map()
	await _settle()
	var preview: Dictionary = scene._pre_battle_preview_run_state.duplicate(true)
	preview["combat_state"]["enemies"] = Fight.state(BURROW_TYPE, "burrow")["enemies"]
	scene._pre_battle_preview_run_state = preview
	scene._live_pre_battle_view_key = {}
	scene._rebuild_pre_battle_overlay()
	await _settle()
	var source: Control = scene._pre_battle_panel.find_child("PreBattleEnemyCard", true, false)
	_expect(source != null and source.is_visible_in_tree(), "Pre-battle shows the real foe hover button.")
	if source == null: return
	await _pointer(source.get_global_rect().get_center())
	_expect(_viewport.gui_get_hovered_control() == source, "The native pointer must be over the Burrow Grub.")
	if _headless:
		# Headless Godot does not open the timed tooltip Window. Mount the
		# same tooltip returned by the foe button to exercise its layout.
		var panel: Control = source._make_custom_tooltip(source.tooltip_text)
		_expect(panel != null, "The foe hover must build its production tooltip.")
		if panel == null: return
		_viewport.add_child(panel)
		panel.position = source.get_global_rect().position
		await _settle()
		await _capture_popup_moves(panel, Vector2.ZERO)
		panel.free()
		return
	var deadline: int = Time.get_ticks_msec() + POPUP_TIMEOUT_MSEC
	while Time.get_ticks_msec() < deadline:
		for candidate: Node in source.find_children("*", "Window", true, false):
			var popup := candidate as Window
			if popup.visible and popup.is_embedded() and popup.theme_type_variation == &"TooltipPanel":
				await _capture_popup_moves(popup, Vector2(popup.position))
				return
		await process_frame
	_fail("The live Burrow Grub tooltip did not open.")

func _capture_popup_moves(popup: Node, offset: Vector2) -> void:
	var moves: Control = popup.find_child("PreBattleKnownMoves", true, false)
	_expect(moves != null, "The foe popup must show the Known Moves stack.")
	if moves == null: return
	var row: Control = moves.get_child(0)
	var icon: TextureRect = row.find_child("PreBattleKnownMoveIcon", true, false)
	_expect(icon != null and icon.get_meta("icon_key", "") == "burrow", "The popup retains the Burrow icon.")
	_check_burrow_words(row)
	await _save("burrow_popup", Rect2(offset + moves.get_global_position(), moves.size))

func _check_burrow_words(row: Control) -> void:
	var count: int = Hover.visible_text(row).split("\n").count(BURROW_TITLE)
	_expect(count == (2 if _baseline else 1), "Visible Burrow repetitions for %s: %d" % [row.name, count])

func _save(id: String, bounds: Rect2) -> void:
	_expect(bounds.has_area() and _viewport.get_visible_rect().intersects(bounds), id + " needs an on-screen crop.")
	if not bounds.has_area(): return
	var padded: Rect2 = bounds.grow(CROP_MARGIN)
	var rounded := Rect2i(Vector2i(padded.position.floor()), Vector2i(padded.end.ceil() - padded.position.floor()))
	rounded = rounded.intersection(Rect2i(Vector2i.ZERO, PROBE_VIEWPORT))
	var path: String = _output.path_join(id + "_1920x1080.png")
	if _headless:
		print("FEL48 WOULD CAPTURE %s %s" % [path, rounded])
	else:
		await _capture(path)
		var digest: String = FileAccess.get_sha256(path)
		_expect(not digest.is_empty(), id + " must write a PNG digest.")
		print(path)
		print("FEL48 IMAGE %s sha256=%s" % [path, digest])
	_captures[id] = [rounded.position.x, rounded.position.y, rounded.size.x, rounded.size.y]
