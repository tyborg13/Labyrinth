extends SceneTree
## Replays native Variant snapshots and verifies their IDs against the fel-90
## census. Each movement aim goes through RunScene's normal stage compilation.

const Host = preload("res://tools/fel90/scene.gd")
const Records = preload("res://tools/fel90/records.gd")
const Sweep = preload("res://tools/encounter_sweep.gd")
const Isolation = preload("res://scripts/board_threat_isolation.gd")
const Capture = preload("res://tools/fel95/capture.gd")
const Style = preload("res://scripts/threat_connector_style.gd")
const INVALID_TILE := Vector2i(-1, -1)

var _host := Host.new()
var _failures: int
var _id: String
var _states: int
var _enemy_foci: int
var _hits: int
var _safe: int

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var input: String = Sweep.option(args, "--input", "")
	var records := Records.new()
	var compressed: PackedByteArray = FileAccess.get_file_as_bytes("res://tools/fel90/states.json.gz")
	var census: Variant = JSON.parse_string(compressed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	if not census is Dictionary or not records.open(input) or not records.next():
		_expect(false, "could not open the census or --input tape")
		quit(1)
		return
	var expected: Dictionary = {}
	for row: Dictionary in census["states"]:
		if row["input"] == input.get_file(): expected[row["id"]] = row
	if not await _host.mount(self, records.run):
		_expect(false, "could not mount RunScene")
		quit(1)
		return
	_host.scene._settings["reduced_motion"] = true
	while true:
		_id = records.id()
		var row: Dictionary = expected.get(_id, {})
		if not _expect(not row.is_empty() and row["room"] == records.meta["room"] and row["depth"] == records.meta["depth"], "tape state differs from census"):
			break
		expected.erase(_id)
		if not _expect(await _host.install(records.run, records.turn, records.new_fight), "could not install exact tape state"):
			break
		_check_contexts(records.turn)
		_states += 1
		if not records.next(): break
	_expect(records.error.is_empty() and expected.is_empty(), "tape error or missing census rows: " + records.error)
	await _host.clear()
	print("FEL95 CONTEXT %s input=%s states=%d enemy_foci=%d destinations=%d safe=%d hit=%d failures=%d" % [
		"PASS" if _failures == 0 else "FAIL", input.get_file(), _states, _enemy_foci, _safe + _hits, _safe, _hits, _failures])
	quit(int(_failures != 0))

func _check_contexts(state: Dictionary) -> void:
	var scene: Node = _host.scene
	var board: Control = _host.board
	var cache: RefCounted = board._threat_connectors
	_aim(INVALID_TILE)
	_alpha([], "rest")
	for enemy: Dictionary in state["enemies"]:
		if int(enemy.get("hp", 0)) <= 0 or not scene._combat_engine.is_enemy_visible_to_player(state, enemy): continue
		var key: String = scene._enemy_key(enemy)
		_aim(enemy["pos"])
		_alpha([key], "focus " + key)
		_enemy_foci += 1
	var hero: Vector2i = state["player"]["pos"]
	_aim(hero)
	_alpha(Isolation.marked_keys(scene, state, hero, {}, board.presentation), "hero hover")
	scene._set_show_all_enemy_intents(true)
	_alpha(cache.parts_by_key.keys(), "all intents with hover")
	scene._set_show_all_enemy_intents(false)
	_aim(INVALID_TILE)
	var targets: Array[Vector2i] = scene._combat_engine.player_movement_targets(state)
	if targets.is_empty(): return
	scene._begin_player_movement_selection()
	_expect(scene._player_movement_target_tiles == targets, "movement entry differs from engine targets")
	for tile: Vector2i in targets:
		_aim(tile)
		var keys: Array = Capture.live_keys(board, tile, state)
		_alpha(keys, "move " + str(tile))
		if keys.is_empty(): _safe += 1
		else: _hits += 1
	scene._cancel_player_movement_selection()
	_alpha([], "cancel movement")

func _aim(tile: Vector2i) -> void:
	var scene: Node = _host.scene
	scene._on_board_tile_hovered(tile)
	scene._refresh_stage_view()

func _alpha(expected: Array, context: String) -> void:
	var cache: RefCounted = _host.board._threat_connectors
	_check_connector_kinds(cache, context)
	for key: String in cache.parts_by_key:
		var alpha: float = Style.FOCUSED_ALPHA if expected.has(key) else Style.ISOLATED_OUT_ALPHA
		_expect(cache._isolation.get(key) == alpha and cache._paint_alpha.get(key) == alpha,
			"%s %s wanted %s, got %s (hover=%s focus=%s)" % [context, key, alpha, cache._paint_alpha.get(key),
				_host.scene._hovered_board_tile, _host.board.presentation.get("threat_connector_focus")])

func _check_connector_kinds(cache: RefCounted, context: String) -> void:
	for parts: Array in cache.parts_by_key.values():
		_expect(parts.all(func(part: Dictionary) -> bool: return part["kind"] in Style.CONNECTOR_KINDS),
			context + " retained a floor connector")

func _expect(condition: bool, message: String) -> bool:
	if not condition:
		_failures += 1
		if _failures <= 25: push_error("FEL95 %s %s" % [_id, message])
	return condition
