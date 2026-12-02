extends SceneTree

const Cases = preload("res://tools/fix19/intent_cases.gd")
const Run = preload("res://scripts/run_engine.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Badges = preload("res://scripts/intent_badges.gd")
const SIZE := Vector2i(1920, 1080)
const SEED := 83
const SETTLE_FRAMES := 2
const FRAMING_TIMEOUT_MSEC := 12000
const SUBJECT_BOUNDS := Rect2(200, 200, 1520, 700)
const PROOF_FIT_RECT := Rect2(200, 52, 1520, 658)
const HUD_EDGE_CLEARANCE := 12.0
const PROOF_ENTRY_DIRECTION := Vector2i.RIGHT

var _native: bool

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_native = DisplayServer.get_name() != "headless"
	if not _native: process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Settings.set_storage_path("user://fix19-intent-capture-settings.json")
	Store.set_storage_path("user://fix19-intent-capture-profile.json")
	Store.set_run_storage_path("user://fix19-intent-capture.save")
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = 1.0
	Settings.save_settings(settings)
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_factor = 1.0
	_run.call_deferred()

func _run() -> void:
	var output: String = OS.get_environment("FIX19_CAPTURE_OUTPUT")
	var engine := Run.new()
	for label: String in Cases.CASES:
		var scene: Node = load("res://scenes/run_scene.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
		await process_frame
		var battle: Dictionary = Cases.build(label, false)
		var run: Dictionary = engine.create_new_run(SEED, Store.default_data())
		if label in ["capacitor-shocked-details", "petrified-mover-details"]:
			if not _use_room_data(engine, run, battle):
				print("FIX19 DETAILS CAPTURE %s: FAIL (room data)" % label)
				quit(1)
				return
		run["mode"] = "combat"
		run["current_room_layout"] = engine._room_layout_from_combat_state(battle)
		run["combat_state"] = battle
		scene._load_run_state(run)
		scene._close_dialogue()
		if label == "petrified-mover-details":
			# The checkpoint repair strips retired statuses. Use the retained
			# Petrify resolver on the live board, including its Block drawback.
			var staged: Dictionary = scene._combat_state.duplicate(true)
			Cases.petrify(staged)
			scene._combat_state = staged
			scene._refresh_stage_view_with_state()
		scene._set_show_all_enemy_intents(true)
		scene._sync_board_view_rect()
		scene.board_view.reset_navigation()
		if not await _wait_for_framing(scene, label):
			quit(1)
			return
		if scene.room_title.text != battle["room_name"]:
			print("FIX19 DETAILS CAPTURE %s: FAIL (room title %s)" % [label, scene.room_title.text])
			quit(1)
			return
		if not _verify(scene.board_view, label):
			print("FIX19 DETAILS CAPTURE %s: FAIL" % label)
			quit(1)
			return
		if _native:
			var image: Image = root.get_texture().get_image()
			var path: String = output.path_join(label + ".png")
			if image == null or image.get_size() != SIZE or image.save_png(path) != OK:
				print("FIX19 DETAILS CAPTURE %s: FAIL (framebuffer)" % label)
				quit(1)
				return
			print(path)
		current_scene = null
		scene.queue_free()
		await process_frame
	print("FIX19 DETAILS CAPTURE FIXTURES: PASS (%d/4 boards, mode=%s)" % [Cases.CASES.size(), "native" if _native else "headless"])
	quit()

func _use_room_data(engine: RefCounted, run: Dictionary, battle: Dictionary) -> bool:
	for room: Dictionary in run["rooms"].values():
		if room.get("type") != "combat" or room.get("depth") != 1: continue
		var layout: Dictionary = engine._display_layout_for_room(SEED, room, PROOF_ENTRY_DIRECTION)
		if str(layout.get("name", "")).is_empty(): return false
		run["current_room"] = room["coord"]
		battle["room_coord"] = room["coord"]
		battle["room_depth"] = room["depth"]
		battle["room_name"] = layout["name"]
		return true
	return false

func _wait_for_framing(scene: Node, label: String) -> bool:
	var deadline: int = Time.get_ticks_msec() + FRAMING_TIMEOUT_MSEC
	var board: Control = scene.board_view
	var settled: int = 0
	var framing: Dictionary
	var no_exclusions: Array[Rect2]
	while Time.get_ticks_msec() < deadline:
		await process_frame
		# Deferred HUD measurements can replace the fit during room setup. Keep
		# the proof camera within the reference board area above the hand.
		if board.presentation.get("board_fit_rect") != PROOF_FIT_RECT:
			board.set_room_framing(PROOF_FIT_RECT, no_exclusions, PROOF_FIT_RECT)
			settled = 0
		if _native: await RenderingServer.frame_post_draw
		framing = _framing(board)
		var target: Vector2 = scene._board_centering_target
		var camera_settled: bool = target.is_finite() and board.position.is_equal_approx(target)
		var proof_fit: bool = board.presentation.get("board_fit_rect") == PROOF_FIT_RECT
		if camera_settled and proof_fit and framing.get("ok", false):
			settled += 1
			if settled >= SETTLE_FRAMES:
				print("FIX19 FRAMING %s: PASS subject=%s floor=%s hud_clamped=false room=%s" % [
					label, framing["subject"], framing["floor"], scene.room_title.text])
				return true
		else:
			settled = 0
	print("FIX19 FRAMING %s: FAIL position=%s target=%s %s" % [label, board.position, scene._board_centering_target, framing])
	return false

func _framing(board: Control) -> Dictionary:
	var transform: Transform2D = board.get_global_transform_with_canvas()
	# The dummy display has a tiny backing surface. Rehearse with the logical
	# 1920×1080 canvas, and use real framebuffer pixels for native captures.
	if _native: transform = root.get_stretch_transform() * transform
	var viewport := Rect2(Vector2.ZERO, Vector2(SIZE))
	var hud_area: Rect2 = viewport.grow(-HUD_EDGE_CLEARANCE)
	var floor := Rect2()
	for rect: Rect2 in board.rendered_visual_rects(false, false):
		floor = floor.merge(rect) if floor.has_area() else rect
	floor = transform * floor
	for unit: Dictionary in board._visible_units():
		if unit.get("key") != "enemy_1": continue
		var center: Vector2 = board._intent_compass_center(unit)
		var subject: Vector2 = transform * center
		var body: Rect2 = transform * (board._unit_draw_rect(unit) as Rect2)
		# The base ring fits inside the subject's ground tile.
		var ground_size: Vector2 = Vector2(1.0, 0.5) * board._tile_width()
		var compass := Rect2(center - ground_size * 0.5, ground_size)
		var group: Dictionary = board._status_plate_layout.cached_group("enemy_1")
		var hud: Array[Rect2]
		hud.assign(group.get("group_rects", []))
		var home: Rect2 = group.get("raw", {}).get("bounds", Rect2())
		var anchor: Rect2 = group.get("anchor_frame", Rect2())
		var raw_anchor: Rect2 = group.get("raw", {}).get("anchor", Rect2())
		home.position += anchor.position - raw_anchor.position
		var title_lines: Array = []
		for entry: Dictionary in board._hud_layout_entries_cache:
			if entry.get("actor_key") == "enemy_1": title_lines = entry.get("layout", {}).get("line_rects", [])
		hud.append_array(title_lines)
		var badge_rect := Rect2()
		for badge: Dictionary in Badges.layouts(board, board.presentation.get("threats_at_rest", {}).get("badges", [])):
			if badge.get("key") == "enemy_1": badge_rect = badge["rect"]
		var covers_status: bool = false
		for status: Rect2 in group.get("status_rects", []):
			if badge_rect.intersects(status): covers_status = true
		hud.append(badge_rect)
		var hud_ok: bool = not covers_status and home.has_area() and hud_area.encloses(transform * home) and title_lines.size() > 1
		for rect: Rect2 in hud:
			hud_ok = hud_ok and rect.has_area() and hud_area.encloses(transform * rect)
		var on_screen: bool = SUBJECT_BOUNDS.has_point(subject) and viewport.encloses(body) and viewport.encloses(transform * compass)
		return {"ok": on_screen and floor.has_area() and viewport.encloses(floor) and hud_ok,
			"subject": subject, "floor": floor, "hud_ok": hud_ok, "badge_covers_status": covers_status}
	return {"ok": false, "floor": floor}

func _verify(board: Control, label: String) -> bool:
	if not bool(board.presentation.get("show_all_enemy_intents", false)): return false
	for unit: Dictionary in board._visible_units():
		if unit.get("role") != "enemy": continue
		var rows: Array = board._enemy_intent_rows_for_display(unit, unit["intent"])
		var cancelled: Array = rows.map(board._intent_row_cancelled)
		var compass: Array = board._intent_compass_paint_descriptor(unit, board.presentation)
		print("FIX19 DETAILS CAPTURE %s rows=%s compass=%s" % [label, cancelled, compass])
		match label:
			"shock-waiting-details": return cancelled == [true] and compass == ["attack", "", true]
			"mortar-unshocked-details": return cancelled == [false] and compass == ["attack", ""]
			"capacitor-shocked-details": return cancelled == [true, false] and compass == ["support", ""]
			"petrified-mover-details":
				var no_reach: bool = board.move_tiles.is_empty() and board.attack_tiles.is_empty()
				print("FIX19 PETRIFIED DETAILS FLOOR: move=%d attack=%d" % [board.move_tiles.size(), board.attack_tiles.size()])
				return cancelled == [true, true] and compass == ["attack", "", true] and no_reach
	return false
