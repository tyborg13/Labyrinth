extends SceneTree

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Badges = preload("res://scripts/intent_badges.gd")
const Fixture = preload("fixture.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Clock = preload("res://scripts/presentation_clock.gd")
const NO_TILE := Vector2i(-1, -1)
const MID_RISE := 0.425
const MID_COLLAPSE := 0.2
const CRATE_TILE := Vector2i(3, 3)
const PROOF_BLOCK := 1
const SCREEN_EPSILON := 2.0
const RELEASE_FRAME_SIZE := Vector2(76.0, 17.0)
const RELEASE_TOP_OFFSET := 14.5

var failures: int = 0

func _initialize() -> void:
	Runtime.apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	root.size = Fixture.SIZE
	Settings._applied_board_health_bars = Settings.BOARD_HEALTH_ALWAYS
	var run: Dictionary = Fixture.raised_encounter(Fixture.CRAGHIDE, "craghide", 1)
	var state: Dictionary = run.get("combat_state", {})
	var outcrops: Array[Dictionary] = Fixture.owned_outcrops(state, "craghide")
	if outcrops.is_empty():
		printerr("FEL70 CHECK: FAIL seed-1 Craghide fixture has no enemy-raised Outcrop")
		quit(1)
		return
	var opening: Dictionary = Fixture.encounter(Fixture.ROUTE[0])
	var crates: Array = (opening.get("combat_state", {}).get("terrain", []) as Array).filter(
		func(terrain: Dictionary) -> bool: return terrain.get("kind") == "wooden_crate")
	if crates.is_empty():
		printerr("FEL70 CHECK: FAIL seed-1 opening fixture has no wooden crate")
		quit(1)
		return
	var crate: Dictionary = crates[0].duplicate()
	crate["pos"] = CRATE_TILE
	state["terrain"].append(crate)
	var board := Board.new()
	board.size = Vector2(Fixture.SIZE)
	root.add_child(board)
	var outcrop: Dictionary = outcrops[0]
	var targets: Array[Vector2i] = [outcrop["pos"], crate["pos"]]
	# Using the normal attack-membership gate keeps the test independent of fades.
	board.set_combat_state(state, [], targets, NO_TILE, "", "", {}, {}, {})
	var canvas: Rect2 = board._terrain_rect_for_tile(outcrop["pos"], board._terrain_textures["crag_outcrop"], "crag_outcrop")
	var full_region: Rect2i = board._outcrop_paint_region(outcrop)
	var paint: Rect2 = board._outcrop_paint_rect(canvas, full_region)
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var row_scale: float = canvas.size.x / Board.OUTCROP_CANVAS_SIZE.x
	var expected_top: float = paint.position.y - (Board.OUTCROP_ART_TOP - Board.OUTCROP_BAR_TOP_ROW) * row_scale - RELEASE_TOP_OFFSET
	var expected_bottom_screen: float = (transform * Vector2(0.0, expected_top + RELEASE_FRAME_SIZE.y)).y
	var paint_screen_y: float = (transform * paint.position).y
	var frame: Rect2 = _draw_frame(board, outcrop)
	var bottom_screen: float = (transform * frame.end).y
	print("FEL70 CAUSE: room=%s tile=%s tile_width=%.3f bar_bottom_y=%.3f painting_top_y=%.3f expected_bottom_y=%.3f error_px=%.3f" % [
		state["room_coord"], outcrop["pos"], board._tile_width(), bottom_screen, paint_screen_y,
		expected_bottom_screen, bottom_screen - expected_bottom_screen,
	])
	_expect("full rise frame top", is_equal_approx(frame.position.y, expected_top))
	_expect("screen bottom within 2 px", absf(bottom_screen - expected_bottom_screen) <= SCREEN_EPSILON)
	_expect("collision equals draw frame", Badges.terrain_health_rects(board).has(frame))
	var fortified: Dictionary = outcrop.duplicate()
	fortified["role"] = "terrain"
	fortified["block"] = PROOF_BLOCK
	var plates: Array[Dictionary] = board.plate_visibility.status_entries(fortified)
	_expect("status plate tracks frame", plates.size() == 1 and is_equal_approx(
		(plates[0]["rect"] as Rect2).get_center().y, frame.get_center().y))
	var crate_canvas: Rect2 = board._terrain_rect_for_tile(crate["pos"], board._terrain_textures["wooden_crate"], "wooden_crate")
	_expect("crate equals release", _draw_frame(board, crate) == _release_frame(crate_canvas))

	board.presentation["surface_feedback_events"] = [{"kind": "terrain_created", "terrain_id": outcrop["id"]}]
	board.presentation["surface_feedback_progress"] = MID_RISE
	_expect("mid-rise paint moved", board._outcrop_paint_region(outcrop).size.y < full_region.size.y)
	_expect("mid-rise frame top", is_equal_approx(_draw_frame(board, outcrop).position.y, expected_top))

	var collapse: Dictionary = outcrop.duplicate()
	collapse["destruction_progress"] = MID_COLLAPSE
	collapse["hp"] = 0
	board.presentation["terrain_destruction_units"] = [collapse]
	board.combat_state["terrain"] = (state["terrain"] as Array).filter(
		func(terrain: Dictionary) -> bool: return terrain["id"] != outcrop["id"])
	_expect("mid-collapse paint moved", board._outcrop_paint_rect(canvas, board._outcrop_paint_region(collapse)).position.y > paint.position.y)
	_expect("mid-collapse frame top", is_equal_approx(_draw_frame(board, collapse).position.y, expected_top))

	print("FEL70 CHECK: %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	board.free()
	Clock.release_shutdown_callables()
	quit(0 if failures == 0 else 1)

func _release_frame(canvas: Rect2) -> Rect2:
	return Rect2(Vector2(canvas.get_center().x - RELEASE_FRAME_SIZE.x * 0.5, canvas.position.y - RELEASE_TOP_OFFSET), RELEASE_FRAME_SIZE)

func _draw_frame(board: Board, terrain: Dictionary) -> Rect2:
	for entry: Dictionary in board._health_bar_draw_entries([]):
		if not entry["terrain"] or entry["unit"]["id"] != terrain["id"]: continue
		var rect: Rect2 = entry["rect"]
		# The release entry hands a body rect to its painter, which applies the
		# legacy offsets internally. The fixed entry carries the actual frame.
		return Fixture.frame_for_draw_entry(board, rect)
	return Rect2()

func _expect(label: String, ok: bool) -> void:
	print("FEL70 %s: %s" % [label, "PASS" if ok else "FAIL"])
	if not ok: failures += 1
