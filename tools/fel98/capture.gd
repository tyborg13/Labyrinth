extends "res://tools/fel95/capture.gd"
## Same RunScene and fade witness as fel-95. Case 08 uses the approved
## clip's archived bundle. Later case numbers refer to the chosen tape turns.

const Tape = preload("res://tools/fel90/records.gd")
const CASES_PATH := "res://tools/fel98/capture_cases.json"
const CLIP_CASE := 8

var _images: int

func _run() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dry = args.has("--dry-run")
	_output = Sweep.option(args, "--output", "")
	var tapes: String = Sweep.option(args, "--tapes", "")
	var cases: Variant = JSON.parse_string(FileAccess.get_file_as_string(CASES_PATH))
	var ranks: PackedStringArray = Sweep.option(args, "--case-numbers", "").split(",", false)
	if _dry != (DisplayServer.get_name() == "headless") or OS.get_environment("LABYRINTH_CEL_LOOK") != "all":
		_fail("use LABYRINTH_CEL_LOOK=all and --dry-run only in headless Godot")
		return
	if not cases is Dictionary or ranks.is_empty() or (not _dry and (
		_output.is_empty() or DirAccess.make_dir_recursive_absolute(_output) != OK
	)):
		_fail("provide --case-numbers and, for native capture, a writable --output")
		return
	for rank: String in ranks:
		_rank = int(rank)
		var reference: Dictionary = cases.get(rank, {})
		var entry: Dictionary = _read_case(reference, tapes)
		if entry.is_empty() or entry["id"] != reference["id"]:
			_fail("configured turn unavailable. Check the case ID and --tapes")
			return
		if _host.scene == null and not await _host.mount(self, entry["run"]):
			_fail("could not mount RunScene")
			return
		if not await _host.install(entry["run"], entry["turn"], true):
			_fail("could not install " + entry["id"])
			return
		print("FEL98 CAPTURE CASE %02d id=%s room=%s" % [_rank, entry["id"], entry["turn"]["room_name"]])
		if not await _capture_case(entry["turn"], reference): return
	await _host.clear()
	print("FEL98 CAPTURE PASS cases=%d scenes=%d view=1920x1080 ui_scale=1.0 dry_run=%s" %
		[ranks.size(), _images, _dry])
	quit()

func _read_case(reference: Dictionary, tapes: String) -> Dictionary:
	if reference.is_empty(): return {}
	if _rank == CLIP_CASE:
		var file := FileAccess.open_compressed("res://tools/fel90/cases.bin", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		if file == null: return {}
		var bundle: Array = file.get_var()
		return bundle[CLIP_CASE - 1]
	var records := Tape.new()
	if tapes.is_empty() or not records.open(tapes.path_join(reference["input"])): return {}
	while records.next():
		if records.id() == reference["id"]:
			return {"id": records.id(), "run": records.run, "turn": records.turn}
	return {}

func _capture_case(state: Dictionary, reference: Dictionary) -> bool:
	var board: Control = _host.board
	var scene: Node = _host.scene
	var hero: Vector2i = state["player"]["pos"]
	if board._threat_connectors.parts_by_key.keys() != reference["arc_owners"]:
		return _fail("unexpected recorded arc owners " + str(board._threat_connectors.parts_by_key.keys()))
	if reference.has("area_owner") and not board._floor_threat_coverage["owners"].values().any(
			func(owners: Array) -> bool: return owners.has(reference["area_owner"])
	):
		return _fail("recorded area attack has no floor paint")
	if not await _take("rest", []): return false
	var visible: Array[String]
	for enemy: Dictionary in state["enemies"]:
		if int(enemy.get("hp", 0)) <= 0 or not scene._combat_engine.is_enemy_visible_to_player(state, enemy): continue
		var key: String = scene._enemy_key(enemy)
		visible.append(key)
		await _host.hover_tile(enemy["pos"])
		if not (board.presentation.get("isolated_enemy_actor_keys", []) as Array).has(key):
			return _fail("board hover did not focus " + key)
		if reference.get("walk", {}).has(key) and board.presentation.get("path_tiles", []).size() < int(reference["walk"][key]):
			return _fail("walking path was shorter than recorded for " + key)
		if not await _take(key.replace("_", "-"), [key], enemy["pos"]): return false
	if visible != reference["visible"]: return _fail("unexpected visible enemy list " + str(visible))
	await _host.hover_tile(hero)
	if not await _take("hover-player", board.presentation.get("isolated_enemy_actor_keys", []), hero): return false
	await _host.hover_tile(INVALID_TILE)
	scene._begin_player_movement_selection()
	for label: String in ["hit", "safe"]:
		var coordinate: Array = reference[label]
		var tile := Vector2i(int(coordinate[0]), int(coordinate[1]))
		if not scene._player_movement_target_tiles.has(tile) or absi(tile.x - hero.x) + absi(tile.y - hero.y) != 1:
			return _fail("configured move is not one legal hero step " + str(tile))
		await _host.hover_tile(tile)
		var keys: Array = live_keys(board, tile, state)
		if scene._hovered_board_tile != tile or keys.is_empty() != (label == "safe"):
			return _fail("configured " + label + " destination disagrees with live threat keys " + str(keys))
		if label == "hit" and reference.has("hit_arcs"):
			var hit_arcs: Array = keys.filter(func(key: String) -> bool: return board._threat_connectors.parts_by_key.has(key))
			if hit_arcs != reference["hit_arcs"]: return _fail("hit destination does not select the expected arc")
		if not await _take("move-" + label, keys, tile): return false
	scene._cancel_player_movement_selection()
	await _host.hover_tile(INVALID_TILE)
	scene._on_enemy_intent_toggle_toggled(true)
	if not await _take("all-intents", reference["arc_owners"]): return false
	scene._on_enemy_intent_toggle_toggled(false)
	return true

func _take(label: String, expected: Array, tile: Vector2i = INVALID_TILE) -> bool:
	var board: Control = _host.board
	if not board.find_children("ThreatConnectorFloor", "", true, false).is_empty():
		return _fail("floor connector canvas in " + label)
	for parts: Array in board._threat_connectors.parts_by_key.values():
		if not parts.all(func(part: Dictionary) -> bool: return part["kind"] in Style.CONNECTOR_KINDS):
			return _fail("floor connector part in " + label)
	if not await _record(label, expected, tile): return false
	_images += 1
	return true
