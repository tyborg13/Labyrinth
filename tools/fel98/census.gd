extends "res://tools/fel95/context_check.gd"
## Record one matched fingerprint per input context. The base and result run
## this same probe against the same native Variant turns.

const Travel = preload("res://scripts/threat_intent_kinds.gd")
const FLOOR_FIELDS := ["alphas", "owners", "key_alphas", "contours", "rules", "announced", "rule_region", "lob_centers"]
const AIR_KINDS := ["shot", "leap"]

var _output: FileAccess
var _base: bool
var _sampling: bool
var _one_step: Array
var _clip_candidates: Dictionary

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_base = args.has("--base")
	_output = FileAccess.open(Sweep.option(args, "--output", ""), FileAccess.WRITE)
	if _output == null:
		_expect(false, "could not open --output")
		quit(1)
		return
	await super._run()
	_output.close()

func _check_contexts(state: Dictionary) -> void:
	var scene: Node = _host.scene
	var board: Control = _host.board
	var cache: RefCounted = board._threat_connectors
	_one_step = []
	_clip_candidates = {}
	_sampling = true
	for reduced: bool in [true, false]:
		scene._settings["reduced_motion"] = reduced
		super._check_contexts(state)
		_aim(INVALID_TILE)
		scene._set_show_all_enemy_intents(true)
		_alpha(cache.parts_by_key.keys(), "Details without hover")
		scene._set_show_all_enemy_intents(false)
		var enemy_turn: Dictionary = state.duplicate(false)
		enemy_turn["current_actor"] = {"kind": "enemy", "id": 1}
		scene._combat_state = enemy_turn
		scene._animation_lock = true
		scene._render_board_state(enemy_turn, {})
		_alpha([], "locked enemy turn")
		scene._animation_lock = false
		scene._refresh_stage_view()
		_alpha([], "enemy turn")
		scene._set_show_all_enemy_intents(true)
		_alpha(cache.parts_by_key.keys(), "enemy turn with Details")
		scene._set_show_all_enemy_intents(false)
		scene._combat_state = state.duplicate(true)
		scene._mark_combat_preview_state_changed()
	_sampling = false
	_aim(INVALID_TILE)
	_output.store_line(JSON.stringify({"id": _id, "candidates": _clip_candidates}))

func _alpha(expected: Array, context: String) -> void:
	var board: Control = _host.board
	var cache: RefCounted = board._threat_connectors
	var reduced: bool = _host.scene._settings["reduced_motion"]
	# Sample the alpha at the midpoint and endpoint of the production fade.
	if not reduced:
		_step_fades(cache)
		_record(context + " mid-fade", reduced)
		_step_fades(cache)
	super._alpha(expected, context)
	_record(context, reduced)
	if reduced and _sampling: _rank_context(board, context)

func _check_connector_kinds(_cache: RefCounted, _context: String) -> void:
	# The per-context witness below counts floor parts independently on both revisions.
	pass

func _step_fades(cache: RefCounted) -> void:
	for tween: Tween in cache._tweens.values():
		if tween.is_running(): tween.custom_step(Style.ISOLATION_SECONDS / 2.0)

func _record(context: String, reduced: bool) -> void:
	var board: Control = _host.board
	var cache: RefCounted = board._threat_connectors
	var floor_parts: int = 0
	var own_footprint: Array
	for key: String in cache.parts_by_key:
		for part: Dictionary in cache.parts_by_key[key]:
			if part["kind"] in AIR_KINDS: continue
			floor_parts += 1
			var group: Dictionary = cache._groups[key]
			if part["kind"] == "self" and group["tiles_by_kind"].keys().any(func(kind: String) -> bool: return kind in AIR_KINDS):
				own_footprint.append(key)
	var floor_slots: Array[Node] = board.find_children("ThreatConnectorFloor", "", true, false)
	if not _base:
		_expect(floor_parts == 0 and floor_slots.is_empty(), "floor connector in " + context)
	var commands: Array
	var submitted: int = 0
	var has_arcs: bool = false
	for pass_root: Node2D in cache.air._passes:
		var batches: Array
		for batch: Node2D in pass_root.get_children():
			has_arcs = true
			batches.append([batch.polygons, batch.points, batch.colors, batch.triangles, batch.modulate.a])
			if batch.modulate.a > 0.0 and not batch.triangles.is_empty(): submitted += 1
		commands.append(batches)
	for slot: Node2D in floor_slots:
		for counts: Vector3i in slot.submitted_geometry(): submitted += counts.x
	var paint: Dictionary
	for field: String in FLOOR_FIELDS:
		paint[field] = board._floor_threat_coverage.get(field, {})
	var shown: Dictionary = board.presentation
	var paths: Array = shown.get("enemy_threat_previews", []).map(func(row: Dictionary) -> Array:
		return [row.get("enemy_key"), row.get("projected_path", [])])
	if context == "Details without hover" and reduced and not own_footprint.is_empty():
		_clip_candidates["own_footprint"] = own_footprint
	_output.store_line(JSON.stringify({"id": _id, "context": context, "reduced": reduced,
		"arc": _digest([cache.air.position if has_arcs else Vector2.ZERO, commands]), "floor": _digest(paint),
		"other": _digest([paths, board._rest_threat_tile_alphas, shown.get("isolated_enemy_actor_keys", [])]),
		"floor_parts": floor_parts, "visible_commands": submitted}))

func _rank_context(board: Control, context: String) -> void:
	var scene: Node = _host.scene
	var state: Dictionary = scene._combat_state
	if context == "rest":
		_one_step = scene._combat_engine.player_movement_targets(state).filter(func(tile: Vector2i) -> bool:
			var hero: Vector2i = state["player"]["pos"]
			return absi(tile.x - hero.x) + absi(tile.y - hero.y) == 1)
		for row: Dictionary in preload("res://scripts/threat_tiles.gd").floor_coverage_rows(board.presentation,
				preload("res://scripts/pass_forecast_red_tiles.gd").FLOOR_KEY,
				preload("res://scripts/threat_tiles.gd").marker_rows(board.presentation)):
			var key: String = row.get("key", "")
			for enemy: Dictionary in state["enemies"]:
				if scene._enemy_key(enemy) != key or not scene._combat_engine.is_enemy_visible_to_player(state, enemy): continue
				var kind: String = Travel.KINDS.get(enemy.get("intent", {}).get("id", ""), "")
				if kind == "self" and row.get("area", false) and not row.get("tiles", []).is_empty():
					_clip_candidates.get_or_add("self", []).append(key)
				if kind in AIR_KINDS and row.get("area") == false and row.get("tiles", []).size() == 1 						and board._threat_connectors.parts_by_key.has(key):
					_clip_candidates.get_or_add("air_single", []).append(key)
	elif context.begins_with("focus "):
		for row: Dictionary in board.presentation.get("enemy_threat_previews", []):
			var key: String = row.get("enemy_key", "")
			var path: Array = row.get("projected_path", [])
			if path.size() < 2 or "focus " + key != context: continue
			for enemy: Dictionary in state["enemies"]:
				if scene._enemy_key(enemy) == key and Travel.KINDS.get(enemy.get("intent", {}).get("id", ""), "") in ["charge", "melee"]:
					_clip_candidates.get_or_add("walk", {})[key] = path.size()
	elif context.begins_with("move "):
		var tile: Vector2i = scene._hovered_board_tile
		if _one_step.has(tile):
			var kind: String = "safe" if Capture.live_keys(board, tile, state).is_empty() else "hit"
			_clip_candidates.get_or_add(kind, []).append([tile.x, tile.y])

static func _digest(value: Variant) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(var_to_bytes(value))
	return hashing.finish().hex_encode()
