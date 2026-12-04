extends SceneTree
## Check the submitted geometry of every airborne part on the ranked boards.

const Host = preload("res://tools/fel90/scene.gd")
const Arc = preload("res://scripts/threat_connector_arc.gd")
const Clip = preload("res://scripts/threat_connector_footprint.gd")
const Connectors = preload("res://scripts/board_threat_connectors.gd")
const Style = preload("res://scripts/threat_connector_style.gd")
const CASES := "res://tools/fel90/cases.bin"
const CASE_COUNT := 12
const PIXEL_TOLERANCE := 0.5
const ALPHA_TOLERANCE := 0.02
const HIDDEN_FIXTURE_SOURCE := Vector2i(4, 4)
const HIDDEN_FIXTURE_FOOTPRINT := Vector2i(2, 2)
const HIDDEN_FIXTURE_TARGET := Vector2i(7, 4)

var _failures: int
var _visible: int
var _hidden: int
var _head_landings: int
var _full_fade_dashes: int

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var file := FileAccess.open_compressed(CASES, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		_expect(false, "cannot open the ranked cases")
		quit(1)
		return
	var bundle: Array = file.get_var()
	file.close()
	var host := Host.new()
	if bundle.size() != CASE_COUNT or not await host.mount(self, bundle[0]["run"], true):
		_expect(false, "cannot mount the ranked cases")
		quit(1)
		return
	for i: int in bundle.size():
		var entry: Dictionary = bundle[i]
		var run: Dictionary = entry["run"]
		if not await host.install(run, run["combat_state"], true) or not await host.install(run, entry["turn"], false):
			_expect(false, "cannot install ranked case %02d" % (i + 1))
			continue
		_check_case(host.board, i + 1)
	_check_hidden_fixture(host.board)
	await host.clear()
	_expect(_visible > 0 and _head_landings > 0 and _full_fade_dashes > 0, "missing visible lift, head landing or full fade coverage")
	print("FEL93 ORIGIN %s cases=%d visible=%d hidden=%d head_landings=%d full_fade_dashes=%d failures=%d" %
		["PASS" if _failures == 0 else "FAIL", bundle.size(), _visible, _hidden, _head_landings, _full_fade_dashes, _failures])
	quit(int(_failures != 0))

func _check_case(board: Control, rank: int) -> void:
	var cache: RefCounted = board._threat_connectors
	var width: float = board._tile_width()
	var projection := Transform2D(Vector2(width * 0.5, width * 0.25), Vector2(-width * 0.5, width * 0.25), Vector2.ZERO)
	var units: Array[Dictionary] = board._visible_units()
	for key: String in cache.parts_by_key:
		var group: Dictionary = cache._groups[key]
		var bounds := Rect2(Vector2(group["position"]), Vector2(group["footprint"]))
		var hidden_core: Array[PackedVector2Array]
		for part: Dictionary in cache.parts_by_key[key]:
			if part["kind"] not in ["shot", "leap"]: continue
			var tile: Vector2i = _target_tile(part["tiles"])
			if group["hidden"]:
				_check_hidden(board, rank, key, part, bounds, projection, tile, hidden_core)
			else:
				_check_visible(board, rank, key, part, units, projection * (Vector2(tile) + Vector2.ONE * 0.5), tile)
		if group["hidden"] and not hidden_core.is_empty():
			var batch: Node2D = cache.air._sources[cache.CORE].get(key)
			var submitted: Array[PackedVector2Array]
			if is_instance_valid(batch):
				for command: Array in batch.polygons: submitted.append(command[1])
			_expect(submitted == hidden_core, "case %02d %s hidden footprint clip differs from the baseline" % [rank, key])

func _check_visible(board: Control, rank: int, key: String, part: Dictionary, units: Array[Dictionary],
		floor_end: Vector2, tile: Vector2i) -> void:
	_visible += 1
	var label: String = "case %02d %s %s" % [rank, key, part["kind"]]
	var attacker: Dictionary
	var occupant: Dictionary
	for unit: Dictionary in units:
		if unit["key"] == key and not unit.get("death_animation", false):
			attacker = unit
		if unit["key"].begins_with("enemy") or unit["role"] == "illusion_preview" or unit.get("preview", false): continue
		if unit.get("hp", 0) <= 0 or unit.get("death_animation", false): continue
		if occupant.is_empty() and Rect2i(unit["pos"], board._resolved_unit_footprint(unit)).has_point(tile): occupant = unit
	_expect(not attacker.is_empty(), label + " has no visible attacker")
	if attacker.is_empty(): return

	var zoom: float = board._navigation_zoom
	var offset: Vector2 = board._threat_connectors.air.position
	var end: Vector2 = floor_end
	if not occupant.is_empty():
		_head_landings += 1
		var feet: Vector2 = board._unit_center(occupant)
		end = Vector2(feet.x, board._unit_art_top_y(occupant, feet) - Style.ARC_LAND_HEAD_GAP_PX * zoom) - offset
	var feet: Vector2 = board._unit_center(attacker)
	var used: Rect2 = board._texture_used_draw_rect(board._unit_hud_anchor_texture(attacker), board._unit_draw_rect(attacker))
	used.position -= offset
	var head_top: float = board._unit_art_top_y(attacker, feet) - offset.y
	var lean: float = signf(end.x - (feet.x - offset.x))
	var expected_start := Vector2(feet.x - offset.x + lean * Style.ARC_ORIGIN_LEAN * used.size.x * 0.5,
		head_top - Style.ARC_ORIGIN_HEAD_GAP_PX * zoom)
	var shapes: Array = part["shapes"]
	_expect(shapes.size() > 1, label + " is missing its first dash")
	if shapes.size() <= 1: return
	var first: PackedVector2Array = shapes[0]["polygon"]
	var start: Vector2 = first[0].lerp(first[-1], 0.5)
	var tip: Vector2 = shapes[-1]["polygon"][0]
	_log_arc(rank, key, part["kind"], start, tip, head_top, int(lean), occupant.get("key", ""))
	_expect(start.distance_to(expected_start) <= PIXEL_TOLERANCE and not used.has_point(start),
		label + " starts off its head anchor or inside its painted rect")
	_expect(tip.distance_to(end) <= PIXEL_TOLERANCE, label + " misses its landing")
	_expect(absf(float(shapes[0]["alpha"]) - Style.ARC_ORIGIN_FADE_FLOOR) <= ALPHA_TOLERANCE,
		label + " does not start at the fade floor")
	for i: int in range(shapes.size() - 2):
		var dash: Dictionary = shapes[i]
		var distance: float = dash["arc_from"] / (Style.ARC_ORIGIN_FADE_PX * zoom)
		var expected: float = clampf(Style.ARC_ORIGIN_FADE_FLOOR + (1.0 - Style.ARC_ORIGIN_FADE_FLOOR) * distance, Style.ARC_ORIGIN_FADE_FLOOR, 1.0)
		_expect(absf(float(dash["alpha"]) - expected) <= ALPHA_TOLERANCE, label + " has an incorrect dash fade")
		if distance >= 1.0:
			_full_fade_dashes += 1
			_expect(is_equal_approx(dash["alpha"], 1.0), label + " keeps fading past the fade length")
	_expect(shapes[-2]["alpha"] == 1.0 and shapes[-1]["alpha"] == 1.0, label + " fades the last dash or head")

func _check_hidden(board: Control, rank: int, key: String, part: Dictionary, bounds: Rect2,
		projection: Transform2D, tile: Vector2i, hidden_core: Array[PackedVector2Array]) -> void:
	_hidden += 1
	var center: Vector2 = projection * bounds.get_center()
	var end: Vector2 = projection * (Vector2(tile) + Vector2.ONE * 0.5)
	var size: float = sqrt(bounds.get_area())
	var tile_height: float = board._tile_width() * 0.5
	var start: Vector2 = center - Vector2(0.0, tile_height * (Style.ARC_START_TILE_HEIGHT + Style.ARC_FOOTPRINT_LIFT * (size - 1.0)))
	var old: Array[Dictionary] = Arc.build(center, end, size, tile_height, board._navigation_zoom, true)
	if rank > 0:
		_log_arc(rank, key, part["kind"], start, part["shapes"][-1]["polygon"][0], NAN, 0, "")
	_expect(part["shapes"] == old, "case %02d %s differs from the hidden base arc" % [rank, key])
	for shape: Dictionary in old:
		if Geometry2D.triangulate_polygon(shape["polygon"]).is_empty(): continue
		for piece: PackedVector2Array in Clip.outside(shape["polygon"], bounds, projection, projection.affine_inverse()):
			hidden_core.append(piece)

func _check_hidden_fixture(board: Control) -> void:
	# The ranked cases currently contain no concealed airborne attackers.
	var cache := Connectors.new()
	var width: float = board._tile_width()
	var zoom: float = board._navigation_zoom
	cache._projection_inputs = Vector2(width, zoom)
	var projection := Transform2D(Vector2(width * 0.5, width * 0.25), Vector2(-width * 0.5, width * 0.25), Vector2.ZERO)
	var key: String = "enemy_hidden_fixture"
	var group: Dictionary = {"position": HIDDEN_FIXTURE_SOURCE, "footprint": HIDDEN_FIXTURE_FOOTPRINT,
		"hidden": true, "tiles_by_kind": {"shot": {HIDDEN_FIXTURE_TARGET: 1.0}}}
	var paint: Array = Connectors._passes()
	cache._build_group(board, key, group, "shot", projection, projection.affine_inverse(), zoom, paint, {})
	var expected: Array[PackedVector2Array]
	var part: Dictionary = cache.parts_by_key[key][0]
	var bounds := Rect2(Vector2(HIDDEN_FIXTURE_SOURCE), Vector2(HIDDEN_FIXTURE_FOOTPRINT))
	_check_hidden(board, 0, key, part, bounds, projection, HIDDEN_FIXTURE_TARGET, expected)
	var submitted: Array[PackedVector2Array]
	for command: Array in paint[Connectors.CORE]: submitted.append(command[1])
	_expect(not expected.is_empty() and submitted == expected, "hidden fixture footprint clip differs from the baseline")
	print("FEL93 HIDDEN FIXTURE shapes=%d clipped_core_pieces=%d" % [part["shapes"].size(), submitted.size()])

static func _target_tile(tiles: Array) -> Vector2i:
	var mean := Vector2.ZERO
	for tile: Vector2i in tiles: mean += Vector2(tile)
	mean /= tiles.size()
	var nearest: Vector2i = tiles[0]
	for tile: Vector2i in tiles:
		if mean.distance_squared_to(Vector2(tile)) < mean.distance_squared_to(Vector2(nearest)): nearest = tile
	return nearest

static func _log_arc(rank: int, key: String, kind: String, start: Vector2, end: Vector2,
		head_top: float, lean: int, occupant: String) -> void:
	print("FEL93 CASE %02d %s kind=%s start=(%.2f,%.2f) end=(%.2f,%.2f) head_top=%.2f lean=%d land=%s occupant=%s" %
		[rank, key, kind, start.x, start.y, end.x, end.y, head_top, lean, "floor" if occupant.is_empty() else "head",
		"-" if occupant.is_empty() else occupant])

func _expect(condition: bool, message: String) -> void:
	if condition: return
	_failures += 1
	push_error("FEL93 " + message)
