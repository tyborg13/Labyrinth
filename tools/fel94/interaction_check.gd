extends SceneTree
## Verify retained paint and connector membership under real input transitions,
## plus hidden-source fallback and Pass contacts on an explicit board submission.
const Host = preload("res://tools/fel90/scene.gd")
const Threats = preload("res://scripts/threat_tiles.gd")
const Red = preload("res://scripts/pass_forecast_red_tiles.gd")
const Drag = preload("res://scripts/card_drag_play_rules.gd")
const Isolation = preload("res://scripts/board_threat_isolation.gd")
const CASE_INDEX := 2
const AIM_CASE_INDEX := 1
const HERO_ATTACKERS := ["enemy_1", "enemy_2", "enemy_3"]
const RANGED_SOURCE := "enemy_1"
const GROUND_SOURCE := "enemy_2"
const INVALID_TILE := Vector2i(-1, -1)
const PROJECTED_RING_WIDTH := 3.6
const OTHER_TARGET := Vector2i(4, 3)

var _failures: int

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var file := FileAccess.open_compressed("res://tools/fel90/cases.bin", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		push_error("FEL94 could not open the ranked cases")
		quit(1)
		return
	var bundle: Array = file.get_var()
	file.close()
	var host := Host.new()
	if not await host.mount(self, bundle[CASE_INDEX]["run"], true) or not await _install(host, bundle[CASE_INDEX]):
		push_error("FEL94 could not install interaction case")
		quit(1)
		return
	await _hover_cases(host)
	await _hidden_cases(host)
	await _other_target_cases(host)
	await _overlay_cases(host)
	if _expect(await _install(host, bundle[AIM_CASE_INDEX]), "could not install aim case"):
		await _aim_case(host)
	await host.clear()
	print("FEL94 INTERACTION %s failures=%d" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(int(_failures != 0))

static func _install(host: RefCounted, entry: Dictionary) -> bool:
	return await host.install(entry["run"], entry["run"]["combat_state"], true) and await host.install(entry["run"], entry["turn"], false)

func _hover_cases(host: RefCounted) -> void:
	var board: Control = host.board
	var hero: Vector2i = Threats.hero_tile(board.presentation)
	_expect(_floor_clear(board, hero), "single-target floor or pulse present at rest")
	var badges: Array = board.presentation[Threats.REST_KEY]["badges"].duplicate(true)
	var parts: Dictionary = board._threat_connectors.parts_by_key.duplicate(true)
	_expect(parts.keys() == [RANGED_SOURCE] and board.find_children("ThreatConnectorFloor", "", true, false).is_empty(),
		"case 03 retains Manacle Pin's arc only")
	await host.hover_tile(hero)
	var isolated: Array = board.presentation["isolated_enemy_actor_keys"]
	_expect(isolated == HERO_ATTACKERS, "hero hover isolated %s, expected %s" % [isolated, HERO_ATTACKERS])
	_expect(_floor_clear(board, hero), "hero hover restored the single-target floor or pulse")
	var source: Vector2i = board.combat_state["enemies"][0]["pos"]
	await host.hover_tile(source)
	_expect(board.presentation["isolated_enemy_actor_keys"] == [RANGED_SOURCE], "enemy hover lost isolation")
	_expect(_floor_clear(board, hero), "enemy hover restored retained single-target floor or pulse")
	var ground: Dictionary = board.combat_state["enemies"][1]
	await host.hover_tile(ground["pos"])
	_expect(_floor_clear(board, hero) and not _red_overlay_at(board, hero),
		"walking single-target hover keeps the floor clear without a connector")
	_expect(not board.presentation.get("path_tiles", []).is_empty(), "walking enemy hover retains the purple path")
	await host.hover_tile(source)
	var targets: Array = board.presentation.get("projected_attack_tiles", [])
	_expect(targets.has(hero), "enemy hover lost its projected attack data")
	_expect(not _red_overlay_at(board, hero), "enemy hover still submits a separate red projected-attack overlay")
	_expect(board.presentation[Threats.REST_KEY]["badges"] == badges, "hover changed threat badge payloads")
	_expect(board._threat_connectors.parts_by_key == parts, "hover changed connector geometry")
	await host.hover_tile(INVALID_TILE)

func _hidden_cases(host: RefCounted) -> void:
	var board: Control = host.board
	var state: Dictionary = board.combat_state
	var original: Dictionary = board.presentation.duplicate(true)
	var shown: Dictionary = original.duplicate(false)
	var hero: Vector2i = Threats.hero_tile(shown)
	var rows: Array = shown[Threats.REST_KEY]["threats"]
	_expect(rows.size() == HERO_ATTACKERS.size(), "expected three live rows in fallback fixture")
	shown["visible_enemy_ids"] = []
	board.set_combat_state(state, [], [], INVALID_TILE, "", "", {}, {}, shown)
	await host._settle_frames()
	var coverage: Dictionary = board._floor_threat_coverage
	_expect(not coverage["owners"].get(hero, []).has(RANGED_SOURCE), "hidden airborne attack restored its square")
	_expect(coverage["contours"].get(hero, {}).has(GROUND_SOURCE), "hidden ground attack lost its fallback contour")
	_expect(not board._threat_connectors.parts_by_key.has(GROUND_SOURCE), "hidden ground attack drew a connector")
	_expect(board._threat_connectors.parts_by_key.has(RANGED_SOURCE), "hidden airborne attack lost its connector")
	_expect(Threats.needs_pulse(shown, coverage["alphas"]), "hidden ground fallback lost its hero pulse")
	var contact := {"key": RANGED_SOURCE, "tiles": [hero], "hero_hit": true}
	var contact_rows: Array = rows.duplicate()
	contact_rows.append(contact)
	var restored: Dictionary = Threats.coverage(contact_rows, false, state, shown)
	_expect(restored["contours"].get(hero, {}).has(RANGED_SOURCE), "Pass supplement lost its shape")
	board.set_combat_state(state, [], [], INVALID_TILE, "", "", {}, {}, original)
	await host._settle_frames()
	_expect(_floor_clear(board, hero), "revealing the ground attacker did not clear its fallback")
	print("FEL94 FALLBACK hidden_ground=%s hidden_airborne=%s Pass_hero_hit=kept" % [GROUND_SOURCE, RANGED_SOURCE])

func _other_target_cases(host: RefCounted) -> void:
	var board: Control = host.board
	var scene: Node = host.scene
	var original_state: Dictionary = board.combat_state
	var original: Dictionary = board.presentation
	var row: Dictionary = _fixture_row(original, RANGED_SOURCE)
	row["tiles"] = [OTHER_TARGET]
	row.erase("marker_tiles")
	row["plan"]["projected_attack"] = [OTHER_TARGET]
	var shown: Dictionary = _fixture_presentation(original, [row])
	for role: String in ["illusion", "npc"]:
		var state: Dictionary = original_state.duplicate(false)
		if role == "illusion":
			state["illusions"] = [{"id": 1, "pos": OTHER_TARGET, "hp": 1, "max_hp": 1}]
		else:
			state["npcs"] = [{"id": "scavenger", "pos": OTHER_TARGET}]
		board.set_combat_state(state, [], [], INVALID_TILE, "", "", {}, {}, shown)
		await host._settle_frames()
		var units: Array[Dictionary] = board._visible_units()
		_expect(units.any(func(unit: Dictionary) -> bool: return unit.get("role") == role and unit.get("pos") == OTHER_TARGET),
			"expected %s at the non-hero target" % role)
		_expect(not board._floor_threat_coverage["owners"].has(OTHER_TARGET), "%s target retains a floor square" % role)
		scene._board_hover_stage_refresh_needed(INVALID_TILE)
		var refresh: bool = scene._board_hover_stage_refresh_needed(OTHER_TARGET)
		var keys: Array[String] = Isolation.resolve(scene, state, OTHER_TARGET, shown[Threats.REST_KEY], true, board.presentation)
		_expect(refresh and keys == [RANGED_SOURCE], "%s target hit lookup refresh=%s keys=%s" % [role, refresh, keys])
		print("FEL94 TARGET role=%s refresh=%s isolated=%s" % [role, refresh, keys])
	board.set_combat_state(original_state, [], [], INVALID_TILE, "", "", {}, {}, original)
	await host._settle_frames()

func _overlay_cases(host: RefCounted) -> void:
	var board: Control = host.board
	var state: Dictionary = board.combat_state
	var original: Dictionary = board.presentation
	var hero: Vector2i = Threats.hero_tile(original)
	var ranged: Dictionary = _fixture_row(original, RANGED_SOURCE)
	var ground: Dictionary = _fixture_row(original, GROUND_SOURCE)
	var ranged_preview := {"enemy_key": RANGED_SOURCE, "projected_attack": [hero]}
	var ground_preview := {"enemy_key": GROUND_SOURCE, "projected_attack": [hero]}
	var shown: Dictionary = _fixture_presentation(original, [ranged])
	shown["projected_attack_tiles"] = [hero]
	shown["enemy_threat_previews"] = [ranged_preview]
	board.set_combat_state(state, [], [], INVALID_TILE, "", "", {}, {}, shown)
	await host._settle_frames()
	_expect(not _red_overlay_at(board, hero), "connector-only fixture drew red")
	for field: String in ["area", "area_announced", "area_fixed"]:
		var variant: Dictionary = _fixture_presentation(shown, [ranged.merged({field: true}, true)])
		board.set_combat_state(state, [], [], INVALID_TILE, "", "", {}, {}, variant)
		await host._settle_frames()
		_expect(_red_overlay_at(board, hero), "%s row lost its projected overlay" % field)
	var held: Dictionary = ranged.merged({"area": true, "area_announced": true}, true)
	var shared: Dictionary = _fixture_presentation(shown, [ranged, held])
	board.set_combat_state(state, [], [], INVALID_TILE, "", "", {}, {}, shared)
	await host._settle_frames()
	_expect(_red_overlay_at(board, hero), "held row sharing a live source lost its projected overlay")
	shared = _fixture_presentation(shown, [ranged, ground.merged({"area": true}, true)])
	shared["enemy_threat_previews"] = [ranged_preview, ground_preview]
	board.set_combat_state(state, [], [], INVALID_TILE, "", "", {}, {}, shared)
	await host._settle_frames()
	_expect(_red_overlay_at(board, hero), "area preview sharing a tile lost its projected overlay")
	var fallback: Dictionary = _fixture_presentation(shown, [ground])
	fallback["enemy_threat_previews"] = [ground_preview]
	fallback["visible_enemy_ids"] = []
	board.set_combat_state(state, [], [], INVALID_TILE, "", "", {}, {}, fallback)
	await host._settle_frames()
	_expect(_red_overlay_at(board, hero), "hidden ground fallback lost its projected overlay")
	print("FEL94 OVERLAY controls=area,announced,fixed,held,shared,fallback")

static func _fixture_row(shown: Dictionary, key: String) -> Dictionary:
	for row: Dictionary in Threats.marker_rows(shown):
		if row.get("key") == key: return row.duplicate(true)
	return {}

static func _fixture_presentation(shown: Dictionary, rows: Array) -> Dictionary:
	var fixture: Dictionary = shown.duplicate(false)
	fixture.erase(Red.FLOOR_KEY)
	fixture.erase(Threats.MARKER_KEY)
	fixture[Threats.REST_KEY] = shown[Threats.REST_KEY].merged({"threats": rows}, true)
	return fixture

func _aim_case(host: RefCounted) -> void:
	var scene: Node = host.scene
	var board: Control = host.board
	var hand: Array = scene.get("_combat_state")["deck"]["hand"]
	for index: int in hand.size():
		var options: Dictionary = scene.call("_card_play_options_for_index", index)
		if not Drag.preview_requires_target(options.get("play", {})): continue
		await host.settle()
		await scene.call("_on_card_pressed", index)
		if not scene.call("_targeted_card_aiming_active"):
			await scene.call("_on_cancel_requested")
			continue
		var hero: Vector2i = Threats.hero_tile(board.presentation, true)
		await host.hover_tile(hero)
		var shown: Dictionary = board.presentation
		_expect(shown.get("board_targeting", false) and shown["isolated_enemy_actor_keys"].is_empty(), "hero hover blocked card aim")
		var coverage: Dictionary = board._floor_threat_coverage
		_expect(coverage["connector_members"].has(hero), "aim lost connector membership at the hero")
		var allowed: Dictionary
		for row: Dictionary in shown.get(Red.FLOOR_KEY, []):
			if row.get("hero_hit", false) and Threats.row_tiles(row, false).has(hero): allowed[row["key"]] = true
		for key: String in coverage["owners"].get(hero, []):
			_expect(allowed.has(key), "aim restored a square other than the existing Pass supplement")
		print("FEL94 AIM card=%s isolated=%s owners=%s" % [hand[index], shown["isolated_enemy_actor_keys"], coverage["owners"].get(hero, [])])
		await scene.call("_on_cancel_requested")
		return
	_expect(false, "could not start a targeted card in the aim fixture")

static func _floor_clear(board: Control, hero: Vector2i) -> bool:
	var coverage: Dictionary = board._floor_threat_coverage
	return not coverage["owners"].has(hero) and not coverage["contours"].has(hero) \
		and not Threats.needs_pulse(board.presentation, board._rest_threat_tile_alphas)

static func _red_overlay_at(board: Control, tile: Vector2i) -> bool:
	var overlay: Control = board._overlay_render_layer
	var painters: Array[Control]
	painters.append(overlay)
	painters.append_array(overlay._layer_slices.canvases)
	var diamond: PackedVector2Array = board._tile_polygon(tile)
	for painter: Control in painters:
		for op: Array in painter._render_slice_ops:
			if op[0] == "_draw_tile_ring" and op[1][0] == tile and op[1][2] == PROJECTED_RING_WIDTH: return true
			if op[0] == "draw_colored_polygon" and op[1][0] == diamond and op[1][1] == board.ATTACK_HIGHLIGHT: return true
	return false

func _expect(condition: bool, message: String) -> bool:
	if not condition:
		print("FEL94 INTERACTION: " + message)
		_failures += 1
	return condition
