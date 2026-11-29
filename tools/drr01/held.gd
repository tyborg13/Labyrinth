extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const BoardFixture = preload("res://tests/suites/vyraketh_cutout_suite.gd")
const HELD: Array[String] = ["vyraketh", "zekarion", "tharokh", "noctyrax", "vaeloryx"]
const SIZE := Vector2i(1920, 1080)
const IDLE_SECONDS := 0.75
const FRAMES_TO_DRAW := 3
const OUTPUT := "user://probes/drr01_held"

var _canvas: SubViewport
var _dry: bool


func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dry = DisplayServer.get_name() == "headless"
	_setup()
	if args.has("--check-fx"):
		_check_mounts()
		return
	if args.size() != 2:
		_fail("pass the fixture list and the bounds JSON path")
		return
	var fixtures: PackedStringArray = FileAccess.get_file_as_string(args[0]).split("\n", false)
	if fixtures.size() != HELD.size():
		_fail("fixture list must contain the five directories in held order")
		return
	if not _dry and DirAccess.make_dir_recursive_absolute(OUTPUT) != OK:
		_fail("could not create the screenshot directory")
		return
	var rows: Dictionary
	for index: int in HELD.size():
		var dragon: String = HELD[index]
		var row: Dictionary = await _capture(dragon, fixtures[index])
		if row.is_empty():
			_fail("could not capture the fixed idle for " + dragon)
			return
		rows[dragon] = row
		print("DRR01 HELD IDLE %s PASS time=%.2fs phase=%.6f" % [dragon, IDLE_SECONDS, row["phase"]])
	var file := FileAccess.open(args[-1], FileAccess.WRITE)
	if file == null:
		_fail("could not write held bounds")
		return
	file.store_string(JSON.stringify(rows, "\t"))
	file.close()
	quit()


func _setup() -> void:
	var preferences: Dictionary = Settings.default_settings()
	preferences["display_mode"] = Settings.DISPLAY_WINDOWED
	preferences["ui_scale"] = 1.0
	Settings.save_settings(preferences)
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_factor = 1.0
	var container := SubViewportContainer.new()
	container.size = Vector2(SIZE)
	root.add_child(container)
	_canvas = SubViewport.new()
	_canvas.size = SIZE
	_canvas.disable_3d = true
	_canvas.msaa_2d = root.msaa_2d
	_canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED if _dry else SubViewport.UPDATE_ALWAYS
	container.add_child(_canvas)


func _board(state: Dictionary) -> Board:
	var board := Board.new()
	board.size = Vector2(SIZE)
	_canvas.add_child(board)
	board.set_combat_state(state)
	return board


func _check_mounts() -> void:
	var dragons: Array[String] = HELD.duplicate()
	dragons.append("iskaldra")
	for dragon: String in dragons:
		var state: Dictionary = BoardFixture.fixture_state()
		state["enemies"].resize(1)
		state["enemies"][0]["type"] = dragon
		var board: Board = _board(state)
		var renderer: Node = board.unit_cutout_renderer({"id": 1, "type": dragon, "role": "enemy", "key": "enemy_1"})
		var expected: bool = dragon == "iskaldra"
		if renderer == null or not "body_fx" in renderer:
			_fail(dragon + " production renderer is missing the FX slot")
			return
		var fx: Node = renderer.get("body_fx")
		var node: Node = renderer.find_child("DragonBodyFx", true, false)
		if is_instance_valid(fx) != expected or is_instance_valid(node) != expected or fx != node:
			_fail(dragon + " mounted the wrong body FX state")
			return
		print("DRR01 FX %s body_fx=%s DragonBodyFx=%s" % [dragon, fx != null, node != null])
		board.free()
	print("DRR01 FX HELD PASS")
	quit()


func _capture(dragon: String, fixture: String) -> Dictionary:
	Store.set_run_storage_path(fixture.path_join("current_run.save"))
	var run: Dictionary = Store.load_saved_run()
	var receipt: Dictionary = run.get("inspection_fixture", {}).get("state_contract", {})
	var digest: String = str(receipt.get("run_state_sha256", ""))
	if run.get("dragon_inspection", {}).get("id") != dragon or digest.is_empty():
		return {}
	var board: Board = _board(run["combat_state"])
	var actor: Dictionary = {}
	for unit: Dictionary in board._visible_units():
		if unit["type"] == dragon:
			actor = unit
			break
	var renderer: Node = board.unit_cutout_renderer(actor)
	if renderer == null or ("body_fx" in renderer and renderer.get("body_fx") != null):
		board.free()
		return {}
	renderer.set_process(false)
	renderer.set("_idle_seconds", IDLE_SECONDS)
	renderer.call("_apply_pose")
	var pose: Dictionary = renderer.call("snapshot")
	if pose["clip"] != "idle" or not is_equal_approx(float(pose["phase"]) * float(renderer.get("IDLE_CYCLE_SECONDS")), IDLE_SECONDS):
		board.free()
		return {}
	for frame: int in FRAMES_TO_DRAW:
		await process_frame
		if not _dry:
			await RenderingServer.frame_post_draw
	var row: Dictionary = {"fixture_sha256": digest, "phase": pose["phase"],
		"facing": pose["facing"], "mirrored": pose["mirrored"], "idle_seconds": IDLE_SECONDS}
	if not _dry:
		var bounds: Rect2i = _paint_bounds(board, actor, renderer)
		var path: String = OUTPUT.path_join(dragon + ".png")
		var image: Image = _canvas.get_texture().get_image()
		if not bounds.has_area() or image == null or image.get_size() != SIZE or image.save_png(path) != OK:
			board.free()
			return {}
		row["bounds"] = [bounds.position.x, bounds.position.y, bounds.end.x, bounds.end.y]
		print(ProjectSettings.globalize_path(path))
	board.free()
	return row


func _paint_bounds(board: Board, actor: Dictionary, renderer: Node) -> Rect2i:
	var texture: Texture2D = renderer.call("texture")
	var paint: Image = texture.get_image()
	if paint == null:
		return Rect2i()
	var used: Rect2i = paint.get_used_rect()
	if not used.has_area():
		return Rect2i()
	var rect: Rect2 = board._unit_texture_draw_rect(actor, board._unit_center(actor))
	var scale: Vector2 = rect.size / Vector2(paint.get_size())
	var xform: Transform2D = board.get_global_transform_with_canvas()
	var start: Vector2 = xform * (rect.position + Vector2(used.position) * scale)
	var end: Vector2 = xform * (rect.position + Vector2(used.end) * scale)
	return Rect2i(Vector2i(start.floor()), Vector2i(end.ceil() - start.floor())).intersection(Rect2i(Vector2i.ZERO, SIZE))


func _fail(message: String) -> void:
	push_error("DRR01 HELD FAIL: " + message)
	quit(1)
