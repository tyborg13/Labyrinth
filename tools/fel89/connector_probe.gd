extends "res://tools/fel86/board_probe.gd"
## Headless acceptance and the owner-run native hover captures use the same
## approved census memberships, board renderer and isolation resolver.

const Connectors = preload("res://scripts/board_threat_connectors.gd")
const ReviewCases = preload("res://tools/fel89/connector_review_cases.gd")
const FinalCases = preload("res://tools/fel89/connector_final_cases.gd")
const ConnectorArc = preload("res://scripts/threat_connector_arc.gd")
const IntentKinds = preload("res://scripts/threat_intent_kinds.gd")
const ConnectorStyle = preload("res://scripts/threat_connector_style.gd")
const Isolation = preload("res://scripts/board_threat_isolation.gd")
const CAPTURE_DIRECTORY := "user://probes/fel89"
const PROBE_ZOOM := 1.15
const PROBE_ALPHA := 0.42
const PROOF_GAP := Vector2i(-1, -1)
const EXPECTED := [
	{"enemy_2": ["shot", [3]], "enemy_3": ["shot", [3]]},
	{"enemy_2": ["shot", [3]], "enemy_3": ["shot", [3]]},
	{"enemy_2": ["shot", [3]], "enemy_3": ["shot", [3]]},
	{"enemy_1": ["leap", [3]]},
	{"enemy_1": ["shot", [1]], "enemy_3": ["shot", [2]]},
	{},
]

# The fixture goes through the same board tile hover and Isolation.resolve as
# combat. Only the rest coverage is supplied by the approved census.
class HoverFixture extends Node:
	var _combat_engine: RefCounted
	var _combat_state: Dictionary
	var _animation_lock: bool = false
	var _turn_order_hovered_enemy_key: String = ""
	var _turn_order_hover_shows_light: bool = true
	var _turn_order_hover_inputs: Dictionary = {}
	var _turn_order_hover_over_board: bool = false
	var _turn_order_hover_tile := Vector2i(-1, -1)
	var _hovered_board_tile := Vector2i(-1, -1)
	var _selected_card_index: int = -1
	var _player_movement_selected: bool = false
	var _turn_order_bar: Control
	var board_view: Control

	func _current_mouse_position() -> Vector2:
		return get_viewport().get_mouse_position()

	func _hero_rail_actor_interactive(_key: String) -> bool:
		return true

	func _refresh_rail_hover_target() -> void:
		pass

	func _targeted_card_aiming_active() -> bool:
		return false

	func _enemy_key(enemy: Dictionary) -> String:
		return _combat_engine._enemy_key(enemy)

	func _enemy_footprint_tiles(enemy: Dictionary) -> Array[Vector2i]:
		return _combat_engine._enemy_footprint_tiles(enemy)

var _hover_fixture: HoverFixture
var _hover_presentation: Dictionary
var _hover_state: Dictionary
var _reference_arcs: int
var _reference_delta: float
var _round0_arc: GDScript
var _reference_clearance: float = INF

func _run() -> void:
	Runtime.apply_from_environment()
	_headless = DisplayServer.get_name() == "headless"
	if _headless: process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	root.size = WINDOW
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	Settings.apply_settings(settings, root, false)
	root.content_scale_size = WINDOW
	root.content_scale_factor = 1.0
	_board = Board.new()
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_board)
	_engine = Combat.new()
	_hover_fixture = HoverFixture.new()
	_hover_fixture._combat_engine = _engine
	_hover_fixture.board_view = _board
	root.add_child(_hover_fixture)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "--fitted-widths" in args:
		_print_fitted_widths()
		return
	var only_case: int = args.find("--followup")
	if only_case >= 0 and only_case + 1 < args.size():
		var label: String = args[only_case + 1]
		await _followup(label, _reference_state(Ref.read(Ref.FILES[0])))
		print("FEL89 %s PROBE: %s (%d failures)" % [label, "PASS" if _failures == 0 else "FAIL", _failures])
		quit(int(_failures != 0))
		return
	if "--final-only" in args:
		await _round_three_cases(_reference_state(Ref.read(Ref.FILES[0])))
		print("FEL89 FINAL CASE PROBE: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
		quit(int(_failures != 0))
		return
	if "--review-only" in OS.get_cmdline_user_args():
		var data: Dictionary = Ref.read(Ref.FILES[0])
		var state: Dictionary = _reference_state(data)
		await _round_two_cases(state, _presentation(data, state))
		ReviewCases.dash_rhythm(self)
		await _round_three_cases(state)
		for i: int in Ref.FILES.size():
			var reference: Dictionary = Ref.read(Ref.FILES[i])
			var reference_state: Dictionary = _reference_state(reference)
			var shown: Dictionary = _presentation(reference, reference_state)
			if i == 3: shown["visible_enemy_ids"] = []
			_send(reference_state, shown)
			_check_reference(i)
		_print_reference_arcs()
		print("FEL89 REVIEW CASE PROBE: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
		quit(int(_failures != 0))
		return

	if "--references-only" not in OS.get_cmdline_user_args(): _check_intent_table()
	for i: int in Ref.FILES.size():
		var data: Dictionary = Ref.read(Ref.FILES[i])
		var state: Dictionary = _reference_state(data)
		var shown: Dictionary = _presentation(data, state)
		if i == 3: shown["visible_enemy_ids"] = []
		_send(state, shown)
		await _settle()
		_check_reference(i)
		if "--references-only" in OS.get_cmdline_user_args(): continue
		if i == 0:
			await _check_hover(state, shown)
			if _headless:
				await _check_cache(state, shown)
				await ReviewCases.slide(self, state, shown)
				await _round_two_cases(state, shown)
				await _round_three_cases(state)
		if i == 3:
			ReviewCases.hidden_footprint(self, state["enemies"][0], Ref.FILES[i])
			await _check_hidden(state, shown)
			if _headless:
				await ReviewCases.raking_flame(self, state.duplicate(true))
				await ReviewCases.pending_wall(self, state.duplicate(true))
		if i == 5: _check_connector_layers()
	_print_reference_arcs()
	if "--references-only" in OS.get_cmdline_user_args():
		print("FEL89 D2 REFERENCE PROBE: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
		quit(int(_failures != 0))
		return
	_check_part_cap()
	if _headless:
		ReviewCases.dash_rhythm(self)
	else:
		var reference: Dictionary = _reference_state(Ref.read(Ref.FILES[0]))
		FinalCases.public_overlap(self, reference.duplicate(true))
		await _settle()
		await RenderingServer.frame_post_draw
		_capture("05_umbra_overlap")
		FinalCases.burrow_arc(self, reference)
		await _settle()
		await RenderingServer.frame_post_draw
		_capture("06_burrow")
	var cutoff: Array[Dictionary] = ConnectorArc.build(Vector2.ZERO, Vector2(181.0, 100.0), 1.0, 92.0, 1.0, false)
	_check_dash_lengths(cutoff, 1.0)
	print("FEL89 DASH CAP: last_length=%.2fpx head_gap=%.2fpx" %
		[cutoff[-2]["arc_to"] - cutoff[-2]["arc_from"], cutoff[-1]["arc_from"] - cutoff[-2]["arc_to"]])
	print("FEL89 CONNECTOR PROBE: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(int(_failures != 0))

func _print_fitted_widths() -> void:
	var widths: Array[Dictionary]
	_board.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	for window: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 800)]:
		root.size = window
		root.content_scale_size = window
		_board.size = Vector2(window)
		for name: String in Ref.FILES:
			var data: Dictionary = Ref.read(name)
			var state: Dictionary = _reference_state(data)
			_send(state, _presentation(data, state))
			_board._ensure_board_layout_cache()
			var width: float = _board._tile_width_for_extents({})
			widths.append({"resolution": "%dx%d" % [window.x, window.y], "reference": name, "tile_width_px": width})
			print("FEL89 E2 BOARD FIT %dx%d %s base_tile_width=%.6fpx" % [window.x, window.y, name, width])
	var path: String = OS.get_environment("FEL89_FITTED_WIDTHS")
	if not path.is_empty() and FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(widths, "	")):
		print("FEL89 E2 FITTED WIDTHS: %d reference fits" % widths.size())
	quit(int(_failures != 0))

func _reference_state(data: Dictionary) -> Dictionary:
	var state: Dictionary = _state(data)
	# Combat creation chooses an opening intent. These fixtures depict the
	# committed intents recorded in the census, including later-turn casts.
	for enemy: Dictionary in state["enemies"]:
		for source: Dictionary in data["units"]:
			if int(enemy["id"]) != int(source["id"]): continue
			for intent: Dictionary in Data.enemy_def(source["type"])["intents"]:
				if intent["id"] == source["intent"]: enemy["intent"] = intent.duplicate(true)
	return state

func _check_intent_table() -> void:
	var ids: Dictionary = {}
	var silent: int = 0
	for definition: Dictionary in Data.enemies().values():
		for intent: Dictionary in definition["intents"]:
			ids[intent["id"]] = true
	for id: String in ids:
		var kind: String = IntentKinds.KINDS.get(id, "")
		_expect(IntentKinds.TRAVEL_KINDS.has(kind), "Intent has a travel classification: " + id)
		silent += int(kind == IntentKinds.NONE)
	_expect(ids.size() == IntentKinds.KINDS.size(), "Exactly the game data's intent IDs are registered")
	print("FEL89 INTENT TABLE: %d unique IDs, %d with attack travel, %d none" % [ids.size(), ids.size() - silent, silent])

func _check_reference(index: int) -> void:
	var actual: Dictionary = {}
	for key: String in _board._threat_connectors.parts_by_key:
		var parts: Array = _board._threat_connectors.parts_by_key[key]
		var sizes: Array[int]
		for part: Dictionary in parts:
			sizes.append(part["tiles"].size())
			_expect(not part["shapes"].is_empty(), "Reference part emits geometry for " + key)
			if part["kind"] in ["shot", "leap"]:
				var shapes: Array = part["shapes"]
				_reference_clearance = minf(_reference_clearance, FinalCases.check_arc(self, shapes, _board._navigation_zoom))
				_reference_arcs += 1
				_check_reference_dash_change(index, key, shapes)
		actual[key] = [parts[0]["kind"], sizes]
	_expect(actual == EXPECTED[index], "Reference group kinds and part sizes match: " + Ref.FILES[index])
	print("FEL89 REFERENCE %s: %s" % [Ref.FILES[index], JSON.stringify(actual)])

func _print_reference_arcs() -> void:
	print("FEL89 D2 REFERENCES: arcs=%d max_vertex_shift=%.6fpx minimum_polygon_clearance=%.6fpx baseline=%s" %
		[_reference_arcs, _reference_delta, _reference_clearance, "round0 aff7d9be3" if _round0_arc != null else "not loaded"])

func _check_reference_dash_change(index: int, key: String, shapes: Array) -> void:
	var path: String = OS.get_environment("FEL89_ROUND0_ARC")
	if path.is_empty():
		_expect("--references-only" not in OS.get_cmdline_user_args(), "Reference comparison requires the round-0 arc from Git")
		return
	if _round0_arc == null: _round0_arc = load(path)
	var group: Dictionary = _board._threat_connectors._groups[key]
	var width: float = _board._tile_width()
	var projection := Transform2D(Vector2(width * 0.5, width * 0.25), Vector2(-width * 0.5, width * 0.25), Vector2.ZERO)
	var footprint: Vector2i = group["footprint"]
	var center: Vector2 = projection * Rect2(Vector2(group["position"]), Vector2(footprint)).get_center()
	var target: Vector2 = shapes[-1]["polygon"][0]
	var old: Array[Dictionary] = _round0_arc.build(center, target, sqrt(footprint.x * footprint.y),
		width * 0.5, _board._navigation_zoom, group["hidden"])
	_expect(old.size() == shapes.size(), "Round-0 and current reference have the same glyph count")
	if old.size() != shapes.size(): return
	var delta: float = 0.0
	for i: int in shapes.size():
		var before: PackedVector2Array = old[i]["polygon"]
		var after: PackedVector2Array = shapes[i]["polygon"]
		_expect(before.size() == after.size(), "Reference polygon retains all vertices")
		if before.size() != after.size(): continue
		for j: int in before.size(): delta = maxf(delta, before[j].distance_to(after[j]))
	_reference_delta = maxf(_reference_delta, delta)
	_expect(delta <= 0.25, "The reference polygon stays within 0.25 px of round 0")
	print("FEL89 D2 REF %s %s max_vertex_shift=%.6fpx" % [Ref.FILES[index], key, delta])

func _round_three_cases(state: Dictionary) -> void:
	FinalCases.held_declarations(self, state.duplicate(true))
	FinalCases.public_lob(self, state.duplicate(true))
	FinalCases.rail_input(self, state.duplicate(true))
	for label: String in ["D3", "D4", "D5", "D6", "D7", "E2", "E3", "E4", "E7", "F1", "F2", "F3"]:
		await _followup(label, state.duplicate(true))
	FinalCases.public_overlap(self, state.duplicate(true))
	FinalCases.death_retires_stamps(self, state.duplicate(true))
	var zoom: float = _board._navigation_zoom
	FinalCases.burrow_arc(self, state.duplicate(true))
	_board._navigation_zoom = zoom

func _followup(label: String, state: Dictionary) -> void:
	match label:
		"D3": FinalCases.concealed_tooltip(self, state)
		"D4": FinalCases.rail_overflow(self, state)
		"D5": FinalCases.shock_deferral(self, state)
		"D6": FinalCases.snapshot_retirement(self, state)
		"D7": FinalCases.thornwall_identity(self, state)
		"E2": FinalCases.own_footprint_connector(self, state)
		"E3":
			FinalCases.held_enemy_popup(self, state.duplicate(true))
			FinalCases.concealed_wall_text(self, state)
		"E4": await FinalCases.rail_retirements(self, state)
		"E7": FinalCases.null_save_shapes(self)
		"F1": await FinalCases.live_rail_death(self)
		"F2":
			FinalCases.pushed_kindle_ground(self)
			FinalCases.footprint_sweep(self, state)
			FinalCases.self_ring_sweep(self)
		"F3": FinalCases.nonnumeric_health_save(self)
		_: _expect(false, "Unknown follow-up case " + label)

func _round_two_cases(state: Dictionary, shown: Dictionary) -> void:
	ReviewCases.aiming(self, state.duplicate(true))
	ReviewCases.rail_retirement(self, state.duplicate(true), shown)
	ReviewCases.held_warnings(self, state.duplicate(true))
	await ReviewCases.reduced_wind(self, state.duplicate(true))

func _check_dash_lengths(shapes: Array, zoom: float) -> void:
	if shapes.size() < 2: return
	for i: int in range(shapes.size() - 1):
		var length: float = shapes[i]["arc_to"] - shapes[i]["arc_from"]
		_expect(length > 0.0 and length <= ConnectorStyle.DASH_LENGTH_PX * zoom + 0.00001, "Dash has a positive length within the authored cap")
		if i > 0:
			var gap: float = shapes[i]["arc_from"] - shapes[i - 1]["arc_to"]
			_expect(absf(gap - ConnectorStyle.DASH_GAP_PX * zoom) <= ConnectorStyle.DASH_GAP_TOLERANCE_PX * zoom + 0.00001,
				"Adjacent dashes stay within one zoom-scaled pixel of the authored gap")
	_expect(is_equal_approx(shapes[-1]["arc_from"] - shapes[-2]["arc_to"], ConnectorStyle.DASH_HEAD_GAP_PX * zoom),
		"The final dash stops one zoom-scaled pixel before the head")

func _check_hidden(state: Dictionary, shown: Dictionary) -> void:
	var arcs: Array = _board._threat_connectors.parts_by_key["enemy_1"][0]["shapes"]
	var fades: Array[float]
	for shape: Dictionary in arcs: fades.append(shape["alpha"])
	_expect(fades.size() > 2 and fades[0] > 0.0 and fades[0] < 1.0 and fades[-1] == 1.0, "Hidden leap skips its faint origin, ramps, and keeps a full head")
	_expect(fades == _sorted_fades(fades), "Hidden dash alpha rises monotonically")
	_expect(is_zero_approx(ConnectorArc.hidden_alpha(12.0, 100.0)), "Hidden ramp starts at zero")
	_expect(is_equal_approx(ConnectorArc.hidden_alpha(32.0, 100.0), 0.5), "Hidden ramp midpoint is half alpha")
	_expect(is_equal_approx(ConnectorArc.hidden_alpha(52.0, 100.0), 1.0), "Hidden ramp ends at full alpha")
	var hidden: Dictionary = shown.duplicate(true)
	var rest: Dictionary = hidden[Threats.REST_KEY]
	rest["threats"].append({"key": "enemy_2", "tiles": [Vector2i(6, 4)], "area_announced": true})
	hidden.erase(PassRed.FLOOR_KEY)
	_send(state, hidden)
	await _settle()
	_expect(_board._floor_threat_coverage["owners"][Vector2i(6, 4)].has("enemy_2"), "Hidden ground attacker still owns visible paint")
	_expect(not _board._threat_connectors.parts_by_key.has("enemy_2"), "Hidden melee emits no connector")
	_expect(_no_floor_connectors(), "Hidden ground attacker creates no tile paint slots")
	print("FEL89 HIDDEN: leap dash/head alphas=%s, melee slots=%d" % [str(fades), _board.find_children("ThreatConnectorFloor", "", true, false).size()])

func _sorted_fades(values: Array[float]) -> Array[float]:
	var sorted: Array[float]
	sorted.assign(values)
	sorted.sort()
	return sorted

func _check_hover(state: Dictionary, shown: Dictionary) -> void:
	_hover_state = state
	_hover_state["current_actor"] = {"kind": "player"}
	_hover_fixture._combat_state = _hover_state
	_hover_presentation = shown.duplicate(true)
	_hover_presentation["reduced_motion"] = false
	_send(state, _hover_presentation)
	_board.tile_hovered.connect(_on_hover)
	var labels := ["01_all", "02_rime_spitter_upper", "03_rime_spitter_lower", "04_iskaldra"]
	var keys := ["", "enemy_2", "enemy_3", "enemy_1"]
	var positions := [Vector2i(-1, -1), state["enemies"][1]["pos"], state["enemies"][2]["pos"], state["enemies"][0]["pos"]]
	var cache: RefCounted = _board._threat_connectors
	var rebuilds: int = cache.rebuilds
	for i: int in labels.size():
		_hover(positions[i])
		await create_timer(ConnectorStyle.ISOLATION_SECONDS).timeout
		await _settle()
		_expect(_focus_matches(keys[i]), labels[i] + " shows only the expected connectors")
		if not _headless:
			await RenderingServer.frame_post_draw
			_capture(labels[i])
	_hover(PROOF_GAP)
	await create_timer(ConnectorStyle.ISOLATION_SECONDS).timeout
	await _settle()
	_expect(_focus_matches(""), "Leaving hover hides every connector")
	_hover_presentation["reduced_motion"] = true
	_hover(positions[1])
	_expect(_focus_matches("enemy_2"), "Reduced motion isolates immediately")
	_hover(PROOF_GAP)
	_expect(_focus_matches(""), "Reduced motion hides every connector immediately")
	_expect(cache.rebuilds == rebuilds, "Hover and reduced motion reuse connector geometry")
	_board.tile_hovered.disconnect(_on_hover)
	print("FEL89 ISOLATION: both Spitter arcs and no Iskaldra floor connector, all hidden at rest, reduced motion immediate, rebuilds=%d" % (cache.rebuilds - rebuilds))

func _focus_matches(key: String) -> bool:
	var selected: Array = _board.presentation["isolated_enemy_actor_keys"]
	if selected != ([] if key.is_empty() else [key]): return false
	var cache: RefCounted = _board._threat_connectors
	if cache.parts_by_key.has("enemy_1") or not _no_floor_connectors(): return false
	for source: String in ["enemy_2", "enemy_3"]:
		if float(cache._isolation.get(source, -1.0)) != float(source == key): return false
	return true

func _hover(tile: Vector2i) -> void:
	var pointer: Vector2 = _board.world_position_for_tile(tile) if tile.x >= 0 else -WINDOW
	_board._update_hover_at(pointer)

func _on_hover(tile: Vector2i) -> void:
	_hover_presentation["hover_owner_tile"] = tile
	_hover_presentation["isolated_enemy_actor_keys"] = Isolation.resolve(_hover_fixture, _hover_state, tile, _hover_presentation[Threats.REST_KEY])
	_send(_hover_state, _hover_presentation.duplicate(true))

func _check_cache(state: Dictionary, shown: Dictionary) -> void:
	await _settle()
	var cache: RefCounted = _board._threat_connectors
	var before: int = cache.rebuilds
	var drawn: int = int(cache.draw_submissions.get("air", 0))
	for i: int in 3:
		_board.queue_redraw()
		_board._queue_dynamic_redraw()
		await _settle()
	var same: int = cache.rebuilds - before
	var arc_redraws: int = int(cache.draw_submissions.get("air", 0)) - drawn
	_expect(same == 0 and arc_redraws == 0, "Three unchanged redraws skip geometry and arc submissions")
	var updated: Dictionary = shown.duplicate(true)
	var rows: Array = updated[PassRed.FLOOR_KEY]
	var spitter: Dictionary = rows.filter(func(row: Dictionary) -> bool: return row["key"] == "enemy_2")[0]
	spitter["tiles"] = [Vector2i(1, 1), Vector2i(1, 2)]
	_send(state, updated)
	var coverage: int = cache.rebuilds - before
	_expect(coverage == 1, "A coverage tile change rebuilds exactly once")
	spitter["alpha"] = PROBE_ALPHA
	_send(state, updated)
	var alpha: int = cache.rebuilds - before - coverage
	_expect(alpha == 1 and is_equal_approx(cache.parts_by_key["enemy_2"][0]["alpha"], PROBE_ALPHA), "Per-key alpha change rebuilds exactly once")
	var moved: Dictionary = state.duplicate(true)
	moved["enemies"][1]["pos"] += Vector2i.RIGHT
	_send(moved, updated)
	var position: int = cache.rebuilds - before - coverage - alpha
	_expect(position == 1, "A source tile change rebuilds exactly once")
	updated["visible_enemy_ids"] = [1, 3]
	_send(moved, updated)
	var sight: int = cache.rebuilds - before - coverage - alpha - position
	_expect(sight == 1, "A source visibility change rebuilds exactly once")
	var last: int = cache.rebuilds
	_board.set_navigation_zoom(PROBE_ZOOM)
	var zoom: int = cache.rebuilds - last
	_expect(zoom == 1, "Zoom rebuilds exactly once")
	_board.reset_navigation()
	moved["enemies"][1]["hp"] = 0
	_send(moved, updated)
	_expect(not cache.parts_by_key.has("enemy_2"), "A dead source cannot retain a connector")
	var cleared: Dictionary = {}
	_send(moved, cleared)
	_expect(cache.parts_by_key.is_empty() and _no_floor_connectors(), "Clearing threat paint clears all connector layers")
	print("FEL89 CACHE: 3 unchanged redraws=%d rebuilds/%d arc redraws, tiles=%d alpha=%d source=%d visibility=%d zoom=%d" %
		[same, arc_redraws, coverage, alpha, position, sight, zoom])

func _check_connector_layers() -> void:
	var cache: RefCounted = _board._threat_connectors
	_expect(cache.parts_by_key.is_empty(), "Charge retains no connector part")
	_expect(_no_floor_connectors(), "Charge has no connector canvas in any scene tile")
	_expect(not _board._scene_render_layers_by_tile.is_empty(), "Charge proof exercises production scene tile layers")
	print("FEL89 CONNECTOR LAYERS: charge parts=0 floor slots=0")
	var arc_index: int = cache.air.get_index()
	_expect(arc_index > _board._foreground_render_layer.get_index() and arc_index < _board._effects_render_layer.get_index(),
		"Arcs sit above the foreground and below pop-ups and the HUD")

func _no_floor_connectors() -> bool:
	return _board.find_children("ThreatConnectorFloor", "", true, false).is_empty()

func _check_part_cap() -> void:
	var members: Dictionary = {}
	for tile: Vector2i in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(4, 0), Vector2i(6, 0), Vector2i(8, 0), Vector2i(9, 0), Vector2i(1, 1)]:
		members[tile] = 1.0
	var parts: Array = Connectors.connected_parts(members)
	_expect(parts.size() == 4 and parts[0] == [Vector2i(8, 0), Vector2i(9, 0)] and parts[1] == [Vector2i(0, 0)], "Largest four 4-connected parts only")

func _send(state: Dictionary, shown: Dictionary) -> void:
	_board.set_combat_state(state, [], [], PROOF_GAP, "", "", {}, {}, shown)

func _settle() -> void:
	for frame: int in SETTLE_FRAMES: await process_frame

func _output_dir() -> String:
	var output: String = OS.get_environment("FEL89_OUTPUT")
	return CAPTURE_DIRECTORY if output.is_empty() else output
