extends RefCounted

const Chips = preload("res://scripts/intent_chip_placement.gd")
const Wind = preload("res://scripts/enemy_mechanics/wind_view.gd")
const DISC_SAMPLES: int = 128
const MAX_HERO_COVER: float = 0.10
const RELEASE_HERO_COVER: float = 0.25
const REST_COST_FRAMES: int = 3
const NON_NEIGHBOUR_DELTA := Vector2i.ONE
const EDGE_ERROR_PX: float = 0.01

var content: Dictionary = {}
var fallbacks: Dictionary = {"invalid_tile": 0, "non_neighbour": 0}
var release_hero_pair_seen: bool = false
var marker_count: int = 0
var failures: Array[String]
var release: bool = OS.get_environment("FEL58_MODE") == "release"

func sample(board: Control, label: String, round_number: int) -> void:
	var markers: Array[Dictionary]
	for marker: Dictionary in board.presentation.get("collision_markers", []):
		if board._board_tile_is_visible_to_player(marker["tile"]): markers.append(marker)
	for marker: Dictionary in Wind.collision_markers(board):
		if board._board_tile_is_visible_to_player(marker["tile"]): markers.append(marker)
	var regions: Array[Dictionary] = collision_tooltips(board)
	var entries: Array[Array]
	var index: int = 0
	var hero_was_target: bool = false
	var hero_was_blocker: bool = false
	var hero: Dictionary = {}
	for unit: Dictionary in board._visible_units():
		if unit["key"] == "player":
			hero = Chips.unit_rest_silhouette(board, unit)
			break
	if not markers.is_empty() and hero.is_empty(): failures.append(label + " has no hero silhouette")
	for marker: Dictionary in markers:
		var tile: Vector2i = marker["tile"]
		var blocked: Vector2i = marker["blocked_tile"]
		var damage: int = int(marker["damage"])
		var region_count: int = 2 if damage > 0 else 1
		if index + region_count > regions.size():
			failures.append("%s missing painted collision tooltip for %s, regions=%s" % [label, marker, regions])
			break
		var icon: Dictionary = regions[index]
		var rect: Rect2 = icon["rect"]
		var radius: float = rect.size.x * 0.62
		var center: Vector2 = rect.get_center()
		var area: float = _disc_overlap(center, radius, hero)
		var fraction: float = area / (PI * radius * radius)
		var target: String = _actor_key(board, marker, tile)
		var blocker: String = _actor_key(board, {}, blocked) if str(marker.get("blocker_kind", "")) != "wall" else "wall"
		print("FEL58 MARKER round=%d target=%s blocker=%s diameter=%.2f hero_cover=%.2f hero_cover_frac=%.4f" % [round_number, target, blocker, radius * 2.0, area, fraction])
		entries.append([_tile_json(tile), _tile_json(blocked), damage, icon["tooltip"]])
		if damage > 0:
			var number: Dictionary = regions[index + 1]
			var number_rect: Rect2 = number["rect"]
			var font_size: float = roundf(clampf(rect.size.x * 0.42, 15.0, 24.0))
			var baseline: Vector2 = center + Vector2(radius * 0.52, radius * 0.98)
			if icon["tooltip"] != number["tooltip"] or not number_rect.position.is_equal_approx(baseline - Vector2(0.0, font_size)) or not is_equal_approx(number_rect.size.y, font_size + 4.0):
				failures.append(label + " number tooltip does not follow the marker")
		index += region_count
		marker_count += 1
		if fraction > RELEASE_HERO_COVER:
			hero_was_target = hero_was_target or target == "player"
			hero_was_blocker = hero_was_blocker or blocker == "player"
		if not release:
			_check_placement(board, label, tile, blocked, rect, hero, fraction)
	if index != regions.size(): failures.append("%s painted %d collision regions, expected %d" % [label, regions.size(), index])
	content[label] = entries
	release_hero_pair_seen = release_hero_pair_seen or (hero_was_target and hero_was_blocker)

func _check_placement(board: Control, label: String, tile: Vector2i, blocked: Vector2i, rect: Rect2, hero: Dictionary, fraction: float) -> void:
	if not board.has_meta(&"collision_marker_placement"):
		failures.append(label + " did not use the placement cache")
		return
	var placement: Object = board.get_meta(&"collision_marker_placement")
	var result: Dictionary = placement.get_cached(tile, blocked)
	if result.is_empty() or not rect.is_equal_approx(result["rect"]):
		failures.append(label + " painted geometry differs from the cached placement")
		return
	var icon_size: float = clampf(board._tile_width() * 0.22, 24.0, 40.0)
	if not rect.size.is_equal_approx(Vector2.ONE * icon_size):
		failures.append(label + " did not use floor-badge size")
	var reason: String = result["fallback"]
	if not reason.is_empty(): fallbacks[reason] += 1
	if not _on_contact_edge(board, tile, blocked, rect.get_center(), not reason.is_empty()):
		failures.append(label + " marker center misses the middle half of the floor contact edge")
	if fraction <= MAX_HERO_COVER: return
	var best_fraction: float = INF
	for center: Vector2 in placement.candidate_centers(board, tile, blocked):
		best_fraction = minf(best_fraction, _disc_overlap(center, icon_size * 0.62, hero) / (PI * pow(icon_size * 0.62, 2.0)))
	print("FEL58 COVER case=%s tile=%s blocked=%s best_score=%.2f worst_score=%.2f best_hero_cover_frac=%.4f" % [label, tile, blocked, result["min_score"], result["max_score"], best_fraction])
	if best_fraction <= MAX_HERO_COVER:
		failures.append(label + " preferred marker exceeds the hero cap with a clear candidate available")

func check_fallbacks(board: Control, tile: Vector2i) -> void:
	if release or not board.has_meta(&"collision_marker_placement"): return
	var placement: Object = board.get_meta(&"collision_marker_placement")
	var icon_size: float = clampf(board._tile_width() * 0.22, 24.0, 40.0)
	var cases: Dictionary = {"invalid_tile": preload("res://scripts/combat_engine.gd").INVALID_TILE, "non_neighbour": tile + NON_NEIGHBOUR_DELTA}
	for reason: String in cases:
		var blocked: Vector2i = cases[reason]
		var result: Dictionary = placement.placement(board, tile, blocked, icon_size)
		var centers: PackedVector2Array = placement.candidate_centers(board, tile, blocked)
		var valid: bool = result["fallback"] == reason and centers.size() == 18
		for center: Vector2 in centers:
			valid = valid and _on_contact_edge(board, tile, blocked, center, true)
		if not valid: failures.append("Synthetic fallback failed: " + reason)
		print("FEL58 FALLBACK CHECK kind=%s candidates=%d result=%s" % [reason, centers.size(), "PASS" if valid else "FAIL"])

func check_cost(tree: SceneTree, board: Control, label: String) -> void:
	var first: int = solve_count(board)
	for rest_frame: int in range(1, REST_COST_FRAMES + 1):
		var effects: Control = board.get("_effects_render_layer")
		effects.queue_redraw()
		for canvas: Control in effects._layer_slices.canvases: canvas.queue_redraw()
		await tree.process_frame
		var next: int = solve_count(board)
		print("FEL58 COST case=%s rest_frame=%d solves=%d" % [label, rest_frame, next - first])
		if next != first: failures.append(label + " reran marker placement at rest")

static func _on_contact_edge(board: Control, tile: Vector2i, blocked: Vector2i, center: Vector2, fallback: bool) -> bool:
	var polygon: PackedVector2Array = board._tile_polygon(tile)
	var midpoint: Vector2 = (board._tile_center(tile) + board._tile_center(blocked)) * 0.5 if not fallback else Vector2.ZERO
	for edge: int in range(4):
		var start: Vector2 = polygon[edge]
		var end: Vector2 = polygon[edge + 1]
		var edge_midpoint: Vector2 = start.lerp(end, 0.5)
		if fallback:
			if edge_midpoint.y <= board._tile_center(tile).y: continue
		elif edge_midpoint.distance_to(midpoint) > EDGE_ERROR_PX:
			continue
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(center, start.lerp(end, 0.25), start.lerp(end, 0.75))
		if nearest.distance_to(center) < EDGE_ERROR_PX: return true
	return false

static func collision_tooltips(board: Control) -> Array[Dictionary]:
	var regions: Array[Dictionary]
	for painter: Control in board._retained_render_layers():
		for region: Dictionary in painter.get("_tooltip_regions"):
			if region.get("loop_term") == "collision": regions.append(region)
	for region: Dictionary in board.get("_tooltip_regions"):
		if region.get("loop_term") == "collision": regions.append(region)
	return regions

func finish(label: String) -> void:
	print("FEL58 FALLBACK fixture=%s invalid_tile=%d non_neighbour=%d" % [label, fallbacks["invalid_tile"], fallbacks["non_neighbour"]])
	var path: String = OS.get_environment("FEL58_CONTENT_PATH")
	if path.is_empty(): return
	if release:
		var output := FileAccess.open(path, FileAccess.WRITE)
		if output == null:
			failures.append("Cannot write release content to " + path)
			return
		output.store_string(JSON.stringify(content, "\t", true))
		return
	var expected: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not expected is Dictionary:
		failures.append("Cannot read release content from " + path)
		return
	var same: int = 0
	var changed: int = 0
	# JSON numbers deserialize as floats. Normalize the live tuples the same way.
	var current: Dictionary = JSON.parse_string(JSON.stringify(content))
	var labels: Dictionary = expected.duplicate()
	labels.merge(current)
	for case_name: String in labels:
		var before: Array = expected.get(case_name, []).duplicate(true)
		var after: Array = current.get(case_name, [])
		for entry: Array in after:
			var match_at: int = before.find(entry)
			if match_at < 0: changed += 1
			else:
				same += 1
				before.remove_at(match_at)
		changed += before.size()
	print("FEL58 CONTENT same=%d changed=%d fixture=%s" % [same, changed, label])
	if changed > 0: failures.append(label + " marker content changed")

static func solve_count(board: Control) -> int:
	if not board.has_meta(&"collision_marker_placement"): return 0
	return int(board.get_meta(&"collision_marker_placement").solve_count)

static func _actor_key(board: Control, marker: Dictionary, tile: Vector2i) -> String:
	if marker.has("actor_key"): return str(marker["actor_key"])
	for unit: Dictionary in board._visible_units():
		if not board._unit_is_preview_echo(unit) and unit["pos"] == tile: return str(unit["key"])
	return "wall" if marker.is_empty() else "unknown"

static func _tile_json(tile: Vector2i) -> Array:
	return [tile.x, tile.y]

static func _disc_overlap(center: Vector2, radius: float, silhouette: Dictionary) -> float:
	if silhouette.is_empty(): return 0.0
	var disc := PackedVector2Array()
	for index: int in range(DISC_SAMPLES):
		disc.append(center + Vector2.from_angle(TAU * float(index) / DISC_SAMPLES) * radius)
	var overlap: float = 0.0
	for polygon: PackedVector2Array in silhouette["polygons"]:
		for fragment: PackedVector2Array in Geometry2D.intersect_polygons(disc, polygon):
			overlap += Chips._polygon_area(fragment)
	for hole: PackedVector2Array in silhouette["holes"]:
		for fragment: PackedVector2Array in Geometry2D.intersect_polygons(disc, hole):
			overlap -= Chips._polygon_area(fragment)
	return maxf(0.0, overlap)
