extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Slices = preload("res://scripts/board_layer_slices.gd")
const Fixtures = preload("res://tests/suites/en02_enemies_suite.gd")
const Tiles = preload("res://scripts/threat_tiles.gd")
const Contours = preload("res://scripts/board_threat_contours.gd")
const Medal = preload("res://tools/fel86/legacy_rule_medallion.gd")
const Ref = preload("res://tools/fel86/reference_boards.gd")
const Data = preload("res://scripts/game_data.gd")
const EXPECTED_ANCHORS := [Vector2i(3, 5), Vector2i(3, 5), Vector2i(2, 5), Vector2i(-1, -1), Vector2i(-1, -1), Vector2i(4, 2)]
const PIXEL_TOLERANCE := 0.03 # The provided viewport vertices are rounded to hundredths.
const TEST_TILE_WIDTH := 128.0
const CLAMP_TILE_WIDTH := 20.0
const LEGACY_RULE_INSET := 4.0
const LEGACY_RULE_OUTLINE_WIDTH := 2.0

var _checks: int
var _failures: int

func _initialize() -> void:
	for index: int in Ref.FILES.size():
		_check_board(Ref.FILES[index], EXPECTED_ANCHORS[index])
	_check_seam()
	_check_zoom()
	_check_lift()
	_check_lob()
	_check_targeting_and_sight()
	_check_ties()
	print("FEL86 CONTOURS AND MEDALLIONS: %s (%d checks, %d failures)" % ["PASS" if _failures == 0 else "FAIL", _checks, _failures])
	quit(int(_failures != 0))

func _check_board(file: String, expected_anchor: Vector2i) -> void:
	var board: Dictionary = Ref.read(file)
	var rows: Array = Ref.rows(board)
	var coverage: Dictionary = Tiles.coverage(rows)
	var occupied: Dictionary = {Ref.tile(board["player"]): true}
	for unit: Dictionary in board["units"]:
		var extent: Array = Data.enemy_def(unit["type"]).get("footprint", [1, 1])
		var origin: Vector2i = Ref.tile(unit["pos"])
		for x: int in int(extent[0]):
			for y: int in int(extent[1]): occupied[origin + Vector2i(x, y)] = true
	var anchor: Vector2i = Medal.anchor(coverage["rule_region"], occupied)
	_expect(anchor == expected_anchor and not occupied.has(anchor), file + " matches the expected free tile in the largest region")
	var totals := Vector2i.ZERO
	for tile: Vector2i in coverage["contours"]:
		var polygon := PackedVector2Array()
		for point: Array in board["polys"]["%d,%d" % [tile.x, tile.y]]:
			polygon.append(Vector2(float(point[0]), float(point[1])))
		var center: Vector2 = (polygon[0] + polygon[2]) * 0.5
		var paint: Dictionary = Tiles.geometry(center, polygon)
		paint["contours"] = coverage["contours"][tile]
		paint["key_alphas"] = coverage["key_alphas"][tile]
		for key: String in paint["contours"]:
			var mask: Vector2i = paint["contours"][key]
			var strokes: int = 0
			for edge: int in 4:
				var neighbor: Vector2i = tile + Contours.NEIGHBORS[edge]
				var previous: int = (edge + 3) % 4
				var corner_neighbor: Vector2i = tile + Contours.NEIGHBORS[previous]
				var diagonal: Vector2i = neighbor + Contours.NEIGHBORS[previous]
				var boundary: bool = not _has(rows, neighbor, key)
				var concave: bool = not boundary and _has(rows, corner_neighbor, key) and not _has(rows, diagonal, key)
				_expect(bool(mask.x & (1 << edge)) == boundary, "%s %s %s boundary %d" % [file, tile, key, edge])
				_expect(bool(mask.y & (1 << edge)) == concave, "%s %s %s inner corner %d" % [file, tile, key, edge])
				totals += Vector2i(int(boundary), int(concave))
				strokes += int(boundary) + 2 * int(concave)
			var operations: Array[Array] = _legacy_rule_operations(polygon, mask) if key == Tiles.RULE_KEY else Tiles.outline_operations(paint, key)
			_expect(operations.size() == 2 * strokes, "%s %s %s emits each boundary arm once per stroke" % [file, tile, key])
			for args: Array in operations:
				_expect(not Geometry2D.triangulate_polygon(args[0]).is_empty(), "Every nonempty strip triangulates")
				for point: Vector2 in args[0]:
					_expect(_within_tile(point, polygon), "%s %s %s retains point %s in its slice" % [file, tile, key, point])
	print("FEL86 BOARD %s: %d edges, %d inner corners, medallion %s" % [file, totals.x, totals.y, anchor])

# Keep the original seam/containment assertions for the archived rule paint.
func _legacy_rule_operations(polygon: PackedVector2Array, mask: Vector2i) -> Array[Array]:
	var operations: Array[Array]
	var depth: float = LEGACY_RULE_INSET + LEGACY_RULE_OUTLINE_WIDTH + Tiles.OUTLINE_BAND_WIDTH
	for strip: PackedVector2Array in Contours.strips(polygon, mask, LEGACY_RULE_INSET + LEGACY_RULE_OUTLINE_WIDTH, Tiles.OUTLINE_BAND_WIDTH, depth):
		operations.append([strip])
	for strip: PackedVector2Array in Contours.strips(polygon, mask, LEGACY_RULE_INSET, LEGACY_RULE_OUTLINE_WIDTH, depth):
		operations.append([strip])
	return operations

func _has(rows: Array, tile: Vector2i, key: String) -> bool:
	return rows.any(func(row: Dictionary) -> bool: return row["key"] == key and row["tiles"].has(tile))

func _within_tile(point: Vector2, polygon: PackedVector2Array) -> bool:
	for i: int in 4:
		var edge: Vector2 = polygon[i + 1] - polygon[i]
		if edge.cross(point - polygon[i]) / edge.length() < -PIXEL_TOLERANCE: return false
	return true

func _check_seam() -> void:
	var left: PackedVector2Array = _diamond(Vector2.ZERO)
	var right: PackedVector2Array = _diamond(Vector2(TEST_TILE_WIDTH / 2.0, TEST_TILE_WIDTH / 4.0))
	var left_mask := Vector2i(1, 0)
	var right_mask := Vector2i(1, 0)
	for width: float in [Tiles.OUTLINE_WIDTH, Tiles.OUTLINE_BAND_WIDTH]:
		for depth: float in [0.0, LEGACY_RULE_INSET]:
			var a: PackedVector2Array = Contours.strips(left, left_mask, depth, width)[0]
			var b: PackedVector2Array = Contours.strips(right, right_mask, depth, width)[0]
			_expect(a[1].is_equal_approx(b[0]) and a[2].is_equal_approx(b[3]), "Straight strips meet exactly on a tile seam")
	var creature: PackedVector2Array = Contours.strips(left, left_mask, 0.0, Tiles.OUTLINE_WIDTH)[0]
	var rule: PackedVector2Array = Contours.strips(left, left_mask, LEGACY_RULE_INSET, Tiles.OUTLINE_WIDTH)[0]
	var edge: Vector2 = left[1] - left[0]
	_expect(is_equal_approx(edge.normalized().cross(rule[0] - creature[0]), 4.0), "Battlefield line is 4 pixels inside its creature line")

func _diamond(center: Vector2, width: float = TEST_TILE_WIDTH) -> PackedVector2Array:
	var half_width: float = width * 0.5
	return PackedVector2Array([center + Vector2(0, -half_width * 0.5), center + Vector2(half_width, 0),
		center + Vector2(0, half_width * 0.5), center + Vector2(-half_width, 0), center + Vector2(0, -half_width * 0.5)])

func _check_zoom() -> void:
	for tile_width: float in [TEST_TILE_WIDTH * Board.BOARD_MIN_NAVIGATION_ZOOM, CLAMP_TILE_WIDTH]:
		var first: PackedVector2Array = _diamond(Vector2.ZERO, tile_width)
		var second: PackedVector2Array = _diamond(Vector2(tile_width * 0.5, tile_width * 0.25), tile_width)
		for rule: bool in [false, true]:
			var width: float = LEGACY_RULE_OUTLINE_WIDTH if rule else Tiles.OUTLINE_WIDTH
			var inset: float = LEGACY_RULE_INSET if rule else 0.0
			var depth: float = inset + width + Tiles.OUTLINE_BAND_WIDTH
			for band: bool in [false, true]:
				var offset: float = inset + width if band else inset
				var thickness: float = Tiles.OUTLINE_BAND_WIDTH if band else width
				var a: PackedVector2Array = Contours.strips(first, Vector2i(1, 0), offset, thickness, depth)[0]
				var b: PackedVector2Array = Contours.strips(second, Vector2i(1, 0), offset, thickness, depth)[0]
				_expect(a[1].is_equal_approx(b[0]) and a[2].is_equal_approx(b[3]), "Zoom preserves the seam for both contour strokes")
				if not band and tile_width != CLAMP_TILE_WIDTH:
					var normal: Vector2 = (first[1] - first[0]).normalized()
					_expect(is_equal_approx(normal.cross(a[2] - a[1]), width), "At minimum navigation zoom the strip retains its authored width")
				for mask: Vector2i in [Vector2i(15, 0), Vector2i(0, 1)]:
					for strip: PackedVector2Array in Contours.strips(first, mask, offset, thickness, depth):
						_expect(not Geometry2D.triangulate_polygon(strip).is_empty(), "Clamped strip triangulates")
						for point: Vector2 in strip:
							_expect(_within_tile(point, first), "Clamped strip stays inside its owning tile")

func _check_lift() -> void:
	var a := Vector2i(3, 4)
	var b := Vector2i(4, 4)
	var c := Vector2i(5, 4)
	var board: Control = Board.new()
	for floor_tiles: Array in [[a, b], [a]]:
		var shown: Dictionary = {"floor_threats": [{"key": "enemy_1", "tiles": floor_tiles}],
			"marker_threats": [{"key": "enemy_1", "tiles": [b, c]}]}
		board.presentation = shown
		board._compile_threat_coverage({}, shown)
		_expect(board._floor_threat_coverage["owners"].has(a), "At rest the floor keeps A")
		shown["board_targeting"] = true
		board._compile_threat_coverage({}, shown)
		_expect(not board._floor_threat_coverage["owners"].has(a), "Aim drops the same source's floor-only A")
		var polygon: PackedVector2Array = board._tile_polygon(b)
		var lift: Dictionary = Slices.threat_paint(board, b, {}, polygon, true)
		_expect(lift["contours"]["enemy_1"] == Vector2i(13, 0), "Lift uses B–C and omits the B–C seam")
		_expect(board._floor_threat_coverage["contours"][c]["enemy_1"] == Vector2i(7, 0), "Adjacent C uses the same membership")
		board._threat_lift_tile = b
		board._slice_building = true
		board._slice_operations = []
		Slices.threat_operations(board, b, polygon, {"marker_paint": lift})
		_expect(board._slice_operations.is_empty(), "Floor emits no second contour under the lift")
	var contact_aim: Dictionary = {"floor_threats": [{"key": "enemy_1", "tiles": [a], "hero_hit": true}],
		"marker_threats": [{"key": "enemy_1", "tiles": [b, c]}],
		"threats_at_rest": {"hero_tile": a}, "board_targeting": true}
	board.presentation = contact_aim
	board._compile_threat_coverage({}, contact_aim)
	var contact: Dictionary = Slices.threat_paint(board, a, {})
	var marker: Dictionary = Slices.threat_paint(board, b, {}, PackedVector2Array(), true)
	_expect(contact["contours"].is_empty() and contact["creature_alpha"] == 1.0 and contact["hero"],
		"Floor-only hero_hit keeps its fill and pulse without a contour")
	_expect(marker["contours"]["enemy_1"] == Vector2i(13, 0),
		"B retains the marker boundary toward floor-only contact A")
	_expect(board._floor_threat_coverage["contours"][b] == board._marker_threat_coverage["contours"][b],
		"Lift and floor B share the same marker-only mask")
	print("FEL86 AIM floor_contact_outline=%s marker_B=%s" % [not contact["contours"].is_empty(), marker["contours"]["enemy_1"]])
	board.free()

func _check_lob() -> void:
	var board: Control = Board.new()
	var engine: RefCounted = Fixtures.EngineScript.new()
	var state: Dictionary = Fixtures.fixture(engine, "slag_mortar")
	var lhs := Vector2i(4, 4)
	var rhs := Vector2i(5, 4)
	state["enemies"].append(Fixtures.enemy(2, Vector2i(2, 3), 20, "slag_mortar"))
	for index: int in 2:
		var enemy: Dictionary = state["enemies"][index]
		var center: Vector2i = lhs if index == 0 else rhs
		enemy["lob_center"] = center
		enemy["lob_tiles"] = [center, center + Vector2i.UP, center + Vector2i.DOWN, center + Vector2i.LEFT, center + Vector2i.RIGHT]
	board._compile_threat_coverage(state, {})
	for center: Vector2i in [lhs, rhs]:
		var stored: Dictionary = board._floor_threat_coverage
		_expect(stored["owners"][center] == ["enemy_1", "enemy_2"], "Shared Lob centre keeps both Mortars")
		var own: String = "enemy_1" if center == lhs else "enemy_2"
		_expect(stored["contours"][center][own].x == 0, "Each Mortar's full cross has no inner edge at its centre")
	board.free()

func _check_targeting_and_sight() -> void:
	var a := Vector2i(1, 1)
	var b := Vector2i(2, 1)
	var c := Vector2i(2, 2)
	var rows: Array = [{"key": "enemy_1", "tiles": [a, b], "marker_tiles": [a, c], "alpha": 0.3},
		{"key": "enemy_2", "tiles": [a], "alpha": 0.7}]
	var floor: Dictionary = Tiles.coverage(rows, false, {}, {"umbra_visible_tiles": [a, b]})
	var marker: Dictionary = Tiles.coverage(rows, true, {}, {"umbra_visible_tiles": [a, b, c]})
	var hidden: Dictionary = Tiles.coverage(rows, false, {}, {"umbra_visible_tiles": [a]})
	_expect(floor["contours"][a]["enemy_1"] == Vector2i(13, 0), "Floor removes same-owner seam")
	_expect(marker["contours"][a]["enemy_1"] == Vector2i(15, 0), "Marker uses its own tile membership")
	_expect(hidden["contours"][a]["enemy_1"] == Vector2i(15, 0) and not hidden["owners"].has(b), "Hidden neighbor creates an edge")
	rows[0]["area_announced"] = true
	var announced: Dictionary = Tiles.coverage(rows, false, {}, {"umbra_visible_tiles": [a]})
	_expect(announced["contours"][a]["enemy_1"] == Vector2i(13, 0), "Announced area restores visible membership")
	var paint: Dictionary = Tiles.geometry(Vector2.ZERO, _diamond(Vector2.ZERO))
	paint["contours"] = floor["contours"][a]
	paint["key_alphas"] = floor["key_alphas"][a]
	var one: Array[Array] = Tiles.outline_operations(paint, "enemy_1")
	var two: Array[Array] = Tiles.outline_operations(paint, "enemy_2")
	_expect(is_equal_approx(one[-1][1].a, 0.3) and is_equal_approx(two[-1][1].a, 0.7), "Overlapping outlines keep source-specific alpha")

func _check_ties() -> void:
	var a := Vector2i(1, 1)
	var b := Vector2i(2, 2)
	var c := Vector2i(6, 6)
	var d := Vector2i(6, 7)
	var tied: Dictionary = {d: true, c: true, b: true, a: true}
	_expect(Medal.anchor(tied, {}) == a, "Diagonal region and tile ties resolve by (x, y)")
	_expect(Medal.anchor(tied, {a: true}) == b, "An occupied tile is ineligible")
	_expect(Medal.anchor(tied, {a: true, b: true}) == Vector2i(-1, -1), "A fully occupied winning region shows no medallion")

func _expect(ok: bool, description: String) -> void:
	_checks += 1
	if ok: return
	_failures += 1
	push_error(description)
