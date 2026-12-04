extends SceneTree
## Matched RunScene captures. This script also runs from the fel-94 project.

const Host = preload("res://tools/fel90/scene.gd")
const Sweep = preload("res://tools/encounter_sweep.gd")
const Threats = preload("res://scripts/threat_tiles.gd")
const Style = preload("res://scripts/threat_connector_style.gd")
const Icefall = preload("res://scripts/enemy_mechanics/icefall_view.gd")
const BossAreas = preload("res://scripts/boss_area_marks.gd")
const Burrow = preload("res://scripts/enemy_mechanics/burrow_view.gd")
const Lob = preload("res://scripts/enemy_mechanics/lob_view.gd")
const RANKS := [3, 5]
const INVALID_TILE := Vector2i(-1, -1)
const FRAME_MARGIN_SECONDS := 0.05
const SAFE_WITNESS_MOVEMENT_RANGE := 8

var _host := Host.new()
var _rank: int
var _dry: bool
var _before: bool
var _hover_player: bool
var _output: String

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dry = args.has("--dry-run")
	_before = args.has("--before")
	_hover_player = args.has("--hover-player")
	_output = Sweep.option(args, "--output", "")
	if _dry != (DisplayServer.get_name() == "headless") or OS.get_environment("LABYRINTH_CEL_LOOK") != "all":
		_fail("use LABYRINTH_CEL_LOOK=all and --dry-run only in headless Godot")
		return
	if not _dry and (_output.is_empty() or DirAccess.make_dir_recursive_absolute(_output) != OK):
		_fail("provide a writable --output directory")
		return
	var file := FileAccess.open_compressed("res://tools/fel90/cases.bin", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		_fail("missing cases.bin")
		return
	var bundle: Array = file.get_var()
	file.close()
	if not await _host.mount(self, bundle[RANKS[0] - 1]["run"]):
		_fail("could not mount RunScene")
		return
	for rank: int in RANKS:
		_rank = rank
		var entry: Dictionary = bundle[rank - 1]
		if not await _host.install(entry["run"], entry["turn"], true):
			_fail("could not install " + str(entry["id"]))
			return
		if not await _case(entry["turn"]): return
	await _host.clear()
	print("FEL95 CAPTURE PASS cases=2 scenes=%d view=1920x1080 ui_scale=1.0 before=%s dry_run=%s" % [12 if _hover_player else 10, _before, _dry])
	quit()

func _case(state: Dictionary) -> bool:
	var scene: Node = _host.scene
	var board: Control = _host.board
	var parts: Dictionary = board._threat_connectors.parts_by_key
	if parts.is_empty(): return _fail("no retained connector parts")
	var attacker: String = parts.keys().front()
	if not await _record("rest", []): return false
	for enemy: Dictionary in state["enemies"]:
		if scene._enemy_key(enemy) != attacker: continue
		await _host.hover_tile(enemy["pos"])
		break
	if not await _record("attacker", [attacker]): return false
	if _hover_player:
		await _host.hover_tile(state["player"]["pos"])
		if not await _record("hover-player", board.presentation["isolated_enemy_actor_keys"]): return false
	await _host.hover_tile(INVALID_TILE)
	scene._begin_player_movement_selection()
	var hit := INVALID_TILE
	var safe := INVALID_TILE
	var targets: Array = scene._player_movement_target_tiles.duplicate()
	for tile: Vector2i in targets:
		await _host.hover_tile(tile)
		if scene._hovered_board_tile != tile: return _fail("pointer did not reach " + str(tile))
		var keys: Array = live_keys(board, tile, state)
		if hit == INVALID_TILE and keys.any(func(key: String) -> bool: return board._threat_connectors.parts_by_key.has(key)):
			hit = tile
			if not await _record("move-hit", keys, tile): return false
		elif keys.is_empty() and safe == INVALID_TILE:
			safe = tile
			if not await _record("move-safe", [], tile): return false
		if hit != INVALID_TILE and safe != INVALID_TILE: break
	if hit == INVALID_TILE: return _fail("no reachable hit tile")
	# The exact cases can have a hit on every reachable tile. Use the same
	# board with a longer proof-only aim so the safe comparison stays matched.
	if safe == INVALID_TILE:
		scene._player_movement_action["range"] = SAFE_WITNESS_MOVEMENT_RANGE
		scene._player_movement_target_tiles = scene._combat_engine.valid_targets_for_player_action(state, scene._player_movement_action)
		for tile: Vector2i in scene._player_movement_target_tiles:
			if targets.has(tile): continue
			await _host.hover_tile(tile)
			if scene._hovered_board_tile != tile: return _fail("pointer did not reach " + str(tile))
			if not live_keys(board, tile, state).is_empty(): continue
			safe = tile
			if not await _record("move-safe", [], tile): return false
			break
	if safe == INVALID_TILE: return _fail("no reachable safe tile in the extended aim fixture")
	print("FEL95 MOVE WITNESSES case=%02d hit=%s safe=%s extended_range=%s" % [_rank, hit, safe, not targets.has(safe)])
	scene._cancel_player_movement_selection()
	await _host.hover_tile(INVALID_TILE)
	scene._on_enemy_intent_toggle_toggled(true)
	if not await _record("all-intents", board._threat_connectors.parts_by_key.keys()): return false
	scene._on_enemy_intent_toggle_toggled(false)
	return true

static func live_keys(board: Control, tile: Vector2i, state: Dictionary) -> Array:
	var keys: Dictionary = {}
	var shown: Dictionary = board.presentation
	var public: bool = Threats.announced_at(shown, tile)
	for row: Dictionary in Threats.marker_rows(shown):
		if not (row.get("marker_tiles", row.get("tiles", [])) as Array).has(tile): continue
		keys[row["key"]] = true
		public = public or row.get("area_announced", row.get("area_fixed", false))
	if not Threats.published_at(state, shown, tile, public): return []
	var lob: Dictionary = Lob.floor_marks_for(board, state, shown)
	for id: int in Threats.lob_owners(lob.get(tile, {})): keys["enemy_%d" % id] = true
	for enemy: Dictionary in state["enemies"]:
		if int(enemy.get("hp", 0)) <= 0: continue
		if Icefall.held_tiles(state, enemy).has(tile) or BossAreas.tiles(state, enemy).has(tile):
			keys["enemy_%d" % int(enemy["id"])] = true
	for mark: Dictionary in Burrow.marks(state):
		if mark["tile"] == tile: keys["enemy_%d" % int(mark["enemy_id"])] = true
	return keys.keys().filter(func(key: String) -> bool: return key.begins_with("enemy_"))

func _record(label: String, expected: Array, tile: Vector2i = INVALID_TILE) -> bool:
	await create_timer(Style.ISOLATION_SECONDS + FRAME_MARGIN_SECONDS).timeout
	var board: Control = _host.board
	var cache: RefCounted = board._threat_connectors
	if _before:
		var isolated: Array = board.presentation.get("isolated_enemy_actor_keys", [])
		expected = cache.parts_by_key.keys() if isolated.is_empty() else isolated
	var visible: Array[String]
	for key: String in cache.parts_by_key:
		var target: float = Style.FOCUSED_ALPHA if expected.has(key) else Style.ISOLATED_OUT_ALPHA
		if cache._isolation.get(key, -1.0) != target or cache._paint_alpha.get(key, -1.0) != target:
			return _fail("%s %s expected %s, got %s" % [label, key, target, cache._paint_alpha.get(key)])
		if target > 0.0: visible.append(key)
	var name := "case-%02d-%s.png" % [_rank, label]
	if not _dry:
		await RenderingServer.frame_post_draw
		if _host.canvas.get_texture().get_image().save_png(_output.path_join(name)) != OK:
			return _fail("could not save " + name)
		# The visual runner discovers artifacts from bare absolute paths.
		print(_output.path_join(name))
	print("FEL95 CASE %02d %s tile=%s visible=%s" % [_rank, label, tile, JSON.stringify(visible)])
	return true

func _fail(message: String) -> bool:
	push_error("FEL95 CAPTURE case=%02d %s" % [_rank, message])
	quit(1)
	return false
