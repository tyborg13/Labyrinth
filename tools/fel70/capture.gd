extends SceneTree
## Resume the generated run after the boss raises stone. Select a card through
## RunScene, then record the same frame geometry used for the pixel comparison.

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Cel = preload("res://scripts/cel_look.gd")
const Clock = preload("res://scripts/presentation_clock.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Fixture = preload("fixture.gd")
const READY_FRAMES := 120
const SELECTION_FRAMES := 18
const PROOF_TIME := 0.0

var output: String
var headless: bool

func _initialize() -> void:
	Runtime.apply_from_environment()
	seed(Fixture.SEED)
	call_deferred("_run")

func _run() -> void:
	headless = DisplayServer.get_name() == "headless"
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--out="): output = arg.trim_prefix("--out=")
	if headless != args.has("--dry-run"):
		_fail("Use --dry-run for headless setup verification.")
		return
	if not headless and (Cel.mode != "all" or Cel._files.is_empty() or not DirAccess.dir_exists_absolute(output)):
		_fail("Native capture needs an existing output directory and installed cel variants.")
		return
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = Fixture.UI_SCALE
	settings["reduced_motion"] = true
	# Always exposes attack-covered props using their existing terrain gate.
	settings["board_health_bars"] = Settings.BOARD_HEALTH_ALWAYS
	if not Settings.save_settings(settings) or not Fixture.Store.save_data(Fixture.profile()):
		_fail("Could not write proof settings to the isolated profile.")
		return
	root.size = Fixture.SIZE
	root.content_scale_size = Fixture.SIZE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_factor = Fixture.UI_SCALE
	root.gui_disable_input = true
	for label: String in ["tharokh", "craghide"]:
		var room: Vector2i = Fixture.THAROKH if label == "tharokh" else Fixture.CRAGHIDE
		var minimum: int = 2 if label == "tharokh" else 1
		if not await _capture_encounter(room, label, minimum):
			_fail("Could not verify " + label)
			return
	Clock.release_shutdown_callables()
	print("FEL70 CAPTURE SETUP: PASS headless=", headless)
	quit()

func _capture_encounter(room: Vector2i, enemy: String, minimum: int) -> bool:
	var run: Dictionary = Fixture.raised_encounter(room, enemy, minimum)
	if run.is_empty() or not Fixture.Store.save_run_state(run): return false
	root.set_meta("labyrinth_resume_saved_run", true)
	if change_scene_to_file("res://scenes/run_scene.tscn") != OK: return false
	await _frames(READY_FRAMES)
	var scene: Node = current_scene
	var board: Board = scene.get("board_view")
	var state: Dictionary = scene.get("_combat_state")
	var mounted: Dictionary = scene.get("_run_state")
	var outcrops: Array[Dictionary] = Fixture.owned_outcrops(state, enemy)
	if mounted.get("seed") != Fixture.SEED or mounted.get("current_room") != room or mounted.get("mode") != "combat":
		printerr("FEL70 wrong checkpoint: ", mounted.get("current_room"), " mode=", mounted.get("mode"))
		return false
	if not scene.initial_presentation_is_ready() or scene.get("_animation_lock") or outcrops.size() < minimum:
		printerr("FEL70 checkpoint not ready: ", enemy, " outcrops=", outcrops.size(), " locked=", scene.get("_animation_lock"))
		return false
	if enemy == "tharokh":
		if scene.get("_selected_card_index") != -1 or not _visible_bar_ids(board, _all_outcrops(board)).is_empty():
			printerr("FEL70 Tharokh idle witness still has a selection or visible Outcrop bars.")
			return false
		if not await _save_frame("tharokh_idle", board, outcrops, "", minimum): return false

	var hand: Array = state.get("deck", {}).get("hand", [])
	for index: int in hand.size():
		await scene.call("_on_card_pressed", index, false, false)
		await _frames(SELECTION_FRAMES)
		if scene.get("_selected_card_index") == index:
			var ids: Array[String] = _visible_bar_ids(board, outcrops, true)
			if ids.size() >= minimum:
				return await _save_frame(enemy + "_card", board, outcrops, str(hand[index]), minimum)
		scene.call("_cancel_card_selection")
		await _frames(SELECTION_FRAMES)
	printerr("FEL70 no selected card covered enough Outcrops: ", enemy, " hero=", state["player"]["pos"], " outcrops=", outcrops)
	return false

func _all_outcrops(board: Board) -> Array[Dictionary]:
	var result: Array[Dictionary]
	for terrain: Dictionary in board.combat_state.get("terrain", []):
		if terrain.get("kind") == "crag_outcrop": result.append(terrain)
	return result

func _visible_bar_ids(board: Board, outcrops: Array[Dictionary], require_attack: bool = false) -> Array[String]:
	var ids: Array[String]
	for terrain: Dictionary in outcrops:
		var tile: Vector2i = terrain["pos"]
		if require_attack and not board.attack_tiles.has(tile): continue
		if not board._board_tile_is_visible_to_player(tile) or not board._should_show_terrain_health_bar(terrain): continue
		if board.plate_visibility.opacity(board.plate_visibility.terrain_key(terrain)) > 0.0:
			ids.append(str(terrain["id"]))
	return ids

func _save_frame(label: String, board: Board, outcrops: Array[Dictionary], card: String, minimum: int) -> bool:
	var ids: Array[String] = _visible_bar_ids(board, outcrops, not card.is_empty())
	print("FEL70 WITNESS: ", label, " seed=", Fixture.SEED, " room=", board.combat_state["room_coord"],
		" turn=", board.combat_state["turn"], " card=", card, " bars=", ids)
	if not card.is_empty() and ids.size() < minimum: return false
	var all_ids: Array[String] = _visible_bar_ids(board, _all_outcrops(board))
	var rects: Array[Dictionary]
	var frame_count: int = 0
	var transform: Transform2D = board.get_global_transform_with_canvas()
	for entry: Dictionary in board._health_bar_draw_entries([]):
		if not entry["terrain"] or not all_ids.has(str(entry["unit"]["id"])): continue
		var terrain: Dictionary = entry["unit"]
		var frame: Rect2 = Fixture.frame_for_draw_entry(board, entry["rect"])
		if not frame.has_area(): return false
		frame_count += 1
		rects.append(_rect_record("bar", str(terrain["id"]), transform * frame))
		var actor: Dictionary = terrain.duplicate(false)
		actor["role"] = "terrain"
		actor["key"] = board.plate_visibility.terrain_key(terrain)
		for plate: Dictionary in board.plate_visibility.status_entries(actor):
			rects.append(_rect_record("plate", str(terrain["id"]), transform * (plate["rect"] as Rect2)))
	if frame_count != all_ids.size(): return false
	if headless: return true
	board.presentation["threats_proof_seconds"] = PROOF_TIME
	board.presentation["torch_mote_proof_seconds"] = PROOF_TIME
	board.queue_redraw()
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = output.path_join(label + ".png")
	if image == null or image.get_size() != Fixture.SIZE or image.save_png(path) != OK: return false
	var receipt := FileAccess.open(output.path_join(label + ".json"), FileAccess.WRITE)
	if receipt == null: return false
	receipt.store_string(JSON.stringify({"rects": rects, "card": card, "attack_bars": ids}, "  ") + "\n")
	print(path)
	return true

func _rect_record(kind: String, id: String, rect: Rect2) -> Dictionary:
	return {"kind": kind, "id": id, "rect": [rect.position.x, rect.position.y, rect.end.x, rect.end.y]}

func _frames(count: int) -> void:
	for _frame: int in count: await process_frame

func _fail(message: String) -> void:
	Clock.release_shutdown_callables()
	push_error("FEL70: " + message)
	quit(1)
