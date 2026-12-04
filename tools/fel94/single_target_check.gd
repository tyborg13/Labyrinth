extends SceneTree
## Replay the fel-90 Variant tapes and compare floor coverage with and without
## the live single-target paint rule. Preserve the original census inputs.
const Sweep = preload("res://tools/encounter_sweep.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Host = preload("res://tools/fel90/scene.gd")
const ReadBoard = preload("res://tools/fel90/read_board.gd")
const Records = preload("res://tools/fel90/records.gd")
const Threats = preload("res://scripts/threat_tiles.gd")
const Red = preload("res://scripts/pass_forecast_red_tiles.gd")
const Badges = preload("res://scripts/intent_badges.gd")
const Bramble = preload("res://scripts/enemy_mechanics/bramble.gd")
const Lob = preload("res://scripts/enemy_mechanics/lob_view.gd")
const ArcStyle = preload("res://scripts/threat_connector_style.gd")
const FLOOR_FIELDS := ["alphas", "owners", "key_alphas", "contours", "rules", "rule_region", "lob_centers"]

var _failures: int
var _id: String

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var input: String = Sweep.option(args, "--input", "")
	var records := Records.new()
	var output := FileAccess.open(Sweep.option(args, "--output", ""), FileAccess.WRITE)
	if output == null or not records.open(input) or not records.next():
		push_error("FEL94 missing input tape or output")
		quit(1)
		return
	var host := Host.new()
	if not await host.mount(self, records.run):
		push_error("FEL94 could not mount RunScene")
		quit(1)
		return
	var reader := ReadBoard.new()
	var engine := Combat.new()
	var turns: int = 0
	while true:
		_id = records.id()
		if not await host.install(records.run, records.turn, records.new_fight):
			_expect(false, "could not install recorded turn")
			break
		var board: Control = host.board
		var row: Dictionary = reader.measure(board, engine, records.turn)
		row.merge(records.meta)
		row["id"] = _id
		row["turn"] = records.turn["turn"]
		row["input"] = input.get_file()
		row["floor_check"] = _check(board, row)
		if not output.store_line(Records.as_json(row)):
			_expect(false, "could not write measurement")
			break
		turns += 1
		if not records.next(): break
	_expect(records.error.is_empty(), records.error)
	output.close()
	await host.clear()
	print("FEL94 REPLAY %s turns=%d failures=%d" % ["PASS" if _failures == 0 else "FAIL", turns, _failures])
	quit(int(_failures != 0))

func _check(board: Control, measured: Dictionary) -> Dictionary:
	var shown: Dictionary = board.presentation
	var state: Dictionary = board.combat_state
	var targeting: bool = shown.get("board_targeting", false) or not shown.has(Red.FLOOR_KEY)
	var rows: Array = Threats.floor_coverage_rows(shown, Red.FLOOR_KEY, Threats.marker_rows(shown))
	var lob: Dictionary = Lob.floor_marks_for(board, state, shown)
	var actual: Dictionary = board._floor_threat_coverage
	_expect(board.find_children("ThreatConnectorFloor", "", true, false).is_empty(), "floor connector canvas exists")
	for parts: Array in board._threat_connectors.parts_by_key.values():
		_expect(parts.all(func(part: Dictionary) -> bool: return part["kind"] in ArcStyle.CONNECTOR_KINDS),
			"retained connector part is on the floor")
	var legacy_rows: Array[Dictionary]
	var expected_rows: Array[Dictionary]
	var intents: Dictionary
	var intent_by_key: Dictionary
	var fallbacks: Array[String]
	var multi: Array[String]
	var hero_hits: Dictionary
	for enemy: Dictionary in state["enemies"]:
		if int(enemy["hp"]) <= 0: continue
		var intent: Dictionary = Bramble.presentation_intent(state, enemy, enemy.get("intent", {}))
		var id: String = intent.get("id", "")
		if id.is_empty(): continue
		intent_by_key["enemy_%d" % int(enemy["id"])] = id
		_intent(intents, id, Badges.is_area_intent(intent))
	for row: Dictionary in rows:
		# Removing the explicit classification gives the pre-fel94 paint path.
		var legacy: Dictionary = row.duplicate(false)
		legacy.erase("area")
		legacy_rows.append(legacy)
	var before: Dictionary = Threats.coverage(legacy_rows, targeting, state, shown, lob)
	for index: int in rows.size():
		var row: Dictionary = rows[index]
		var key: String = row["key"]
		var id: String = intent_by_key.get(key, "")
		var tiles: Array = Threats.row_tiles(row, targeting)
		var painted: bool = tiles.any(func(tile: Vector2i) -> bool: return before["owners"].get(tile, []).has(key))
		var held: bool = row.get("area_announced", false) or row.get("area_fixed", false)
		var live: bool = row.has("area") and not held and not row.get("hero_hit", false)
		var single: bool = live and not row["area"] and tiles.size() == 1
		var omit_floor: bool = single and (_visible_attacker(state, shown, key) or _has_arc(board, key, tiles[0]))
		if not omit_floor: expected_rows.append(legacy_rows[index])
		if row.get("hero_hit", false): continue
		if held:
			var signature: Array = row.get("area_signature", [])
			if not signature.is_empty(): id = signature[0]
			if not id.is_empty() and painted: _credit(_intent(intents, id, true), true, true)
			continue
		if id.is_empty(): continue
		if live and not row["area"] and tiles.size() > 1 and not multi.has(id): multi.append(id)
		_credit(intents[id], painted, painted and not omit_floor)
		if not single or not painted: continue
		if not omit_floor: fallbacks.append("%s %s %s" % [id, key, tiles[0]])
		if tiles[0] == Threats.hero_tile(shown, targeting): hero_hits[key] = true
	for key: String in measured["sources"]:
		var source: Dictionary = measured["sources"][key]
		for id: String in source["held_intents"]:
			var count: Dictionary = _intent(intents, id, true)
			for tile: Vector2i in source["held_intents"][id]:
				_credit(count, before["owners"].get(tile, []).has(key), actual["owners"].get(tile, []).has(key))
	var expected: Dictionary = Threats.coverage(expected_rows, targeting, state, shown, lob)
	for field: String in FLOOR_FIELDS:
		_expect(actual[field] == expected[field], "%s differs from paint allowed by attacker visibility and arcs" % field)
	_expect(actual["connector_members"] == before["connector_members"], "connector membership changed")
	var actual_zones: Dictionary = measured["coverage"]["zones"]
	for group: Dictionary in board._threat_floor.groups:
		for tile: Vector2i in group["tiles"]:
			_expect(expected["owners"].get(tile, []).has(group["key"]), "unexpected retained floor stamp")
	for tile: Vector2i in expected["owners"]:
		if not board._scene_render_layers_by_tile.has(tile): continue
		for key: String in expected["owners"][tile]:
			if key.begins_with("enemy_") and not expected["layered_keys"].has(key):
				_expect(actual_zones.get(key, []).has(tile), "missing retained floor stamp")
	_expect(board._rest_threat_tile_alphas == expected["alphas"], "hero pulse still uses removed paint")
	return {"intents": intents, "fallbacks": fallbacks, "multi": multi, "hero_hits": hero_hits.keys()}

static func _intent(intents: Dictionary, id: String, area: bool) -> Dictionary:
	return intents.get_or_add(id, {"area": area, "before": false, "after": false})

static func _credit(count: Dictionary, before: bool, after: bool) -> void:
	count["before"] = count["before"] or before
	count["after"] = count["after"] or after

static func _visible_attacker(state: Dictionary, shown: Dictionary, key: String) -> bool:
	for enemy: Dictionary in state.get("enemies", []):
		var id: int = int(enemy["id"])
		if key != "enemy_%d" % id or int(enemy["hp"]) <= 0: continue
		return not shown.has("visible_enemy_ids") or (shown["visible_enemy_ids"] as Array).has(id)
	return false

static func _has_arc(board: Control, key: String, tile: Vector2i) -> bool:
	for part: Dictionary in board._threat_connectors.parts_by_key.get(key, []):
		if part["kind"] in ArcStyle.CONNECTOR_KINDS and part["tiles"].has(tile) and not part["shapes"].is_empty(): return true
	return false

func _expect(condition: bool, failure: String) -> void:
	if condition: return
	_failures += 1
	if _failures <= 20: print("FEL94 %s: %s" % [_id, failure])
