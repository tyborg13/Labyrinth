extends RefCounted

const Palette = preload("res://scripts/ui_palette.gd")
const Contours = preload("res://scripts/board_threat_contours.gd")
const TravelKinds = preload("res://scripts/threat_intent_kinds.gd")
const ConnectorStyle = preload("res://scripts/threat_connector_style.gd")
const Bramble = preload("res://scripts/enemy_mechanics/bramble.gd")
const GameData = preload("res://scripts/game_data.gd")
const Sight = preload("res://scripts/board_surface_visibility.gd")
const RULE_KEY: String = "battlefield_rule"
const OUTLINE_WIDTH: float = 3.0
const LEGACY_OUTLINE_WIDTH: float = 2.0
const OUTLINE_ALPHA: float = 1.0
# pol-54: the outline uses the lighter danger red so protan and deutan eyes still
# see it on mid-tone earth floors, where DANGER turned the floor's olive-brown
# (pol-53 audit). The fill stays DANGER.
const OUTLINE_COLOR: Color = Palette.DANGER_BRIGHT
const OUTLINE_BAND_WIDTH: float = 5.0
const OUTLINE_BAND_ALPHA: float = 0.8
const OUTLINE_BAND_COLOR: Color = Palette.PREVIEW_INK
const FILL_ALPHA: float = 0.12
const HERO_FILL_ALPHA: float = 0.24
const PULSE_MIN: float = 0.18
const PULSE_MAX: float = 0.30
const PULSE_SECONDS: float = 1.1
const REST_KEY: String = "threats_at_rest"
const MARKER_KEY: String = "marker_threats"
const FLOOR_HERO_KEY: String = "floor_threat_hero_tile"
const LOB_AIM_KEY: String = "floor_lob_aim"

# Keep the previous paint payload independent of mutable direct submissions.
# The decorated outer dictionary already belongs to the board.
static func own_paint_inputs(shown: Dictionary, previous: Dictionary, previous_owned: bool, floor_key: String) -> void:
	for key: String in [REST_KEY, floor_key, MARKER_KEY, LOB_AIM_KEY]:
		if not shown.has(key): continue
		var value: Variant = shown[key]
		shown[key] = previous[key] if previous_owned and previous.get(key) == value else value.duplicate(true)

static func marker_rows(shown: Dictionary) -> Array:
	return shown.get(MARKER_KEY, shown.get(REST_KEY, {}).get("threats", []))

static func include_decorations(shown: Dictionary, floor_key: String, decoration_keys: Array) -> void:
	for key: String in [floor_key, MARKER_KEY]:
		if not shown.has(key): continue
		var rows: Array = shown[key]
		for decoration: Dictionary in shown.get(REST_KEY, {}).get("threats", []):
			if not decoration_keys.has(decoration["key"]) or rows.has(decoration): continue
			if is_same(rows, shown[key]): rows = rows.duplicate()
			rows.append(decoration)
		shown[key] = rows

# Announced areas are public warnings. Moving sight or hover must not hide a
# held mark; this paints only the existing danger diamond, never unseen units.
static func announced_at(presentation: Dictionary, tile: Vector2i) -> bool:
	for threat: Dictionary in presentation.get("threats_at_rest", {}).get("threats", []):
		if bool(threat.get("area_announced", threat.get("area_fixed", false))) and (threat.get("tiles", []) as Array).has(tile): return true
	return false

static func visible_at(board: Control, tile: Vector2i) -> bool:
	return bool(board.call("_board_tile_is_visible_to_player", tile)) or announced_at(board.get("presentation"), tile)

# area-01 feedback 2: kept as a compatibility boundary for retained layers.
# Order belongs to health-frame discs and the rail, never the red floor.
static func zone_tags(_threats: Array) -> Array[Dictionary]:
	var none: Array[Dictionary]
	return none

static func published_at(state: Dictionary, shown: Dictionary, tile: Vector2i, public: bool) -> bool:
	return public or Sight.tile_is_drawn(state, tile, shown.get("umbra_visible_tiles"))

static func row_tiles(row: Dictionary, targeting: bool) -> Array:
	var tiles: Array = row.get("tiles", [])
	return row.get("marker_tiles", tiles) if targeting else tiles

static func tile_alphas(threats: Array) -> Dictionary:
	var result: Dictionary = {}
	for threat: Dictionary in threats:
		for tile: Vector2i in threat.get("tiles", []):
			result[tile] = maxf(float(result.get(tile, 0.0)), float(threat.get("alpha", 1.0)))
	return result

static func rule_tiles(threats: Array) -> Dictionary:
	var result: Dictionary = {}
	for threat: Dictionary in threats:
		if not bool(threat.get("rule_outline", false)): continue
		for tile: Vector2i in threat["tiles"]: result[tile] = true
	return result

# Pass contacts keep their fills during aim. The marker supplies every
# contour, including the parts that stay in the surface-depth pass.
static func aimed_rows(floor: Array, marker: Array) -> Array:
	var rows: Array = marker.duplicate()
	for row: Dictionary in floor:
		if row.get("hero_hit", false): rows.append(row.merged({"fill_only": true}, true))
	return rows

static func floor_coverage_rows(shown: Dictionary, floor_key: String, marker: Array) -> Array:
	var aiming: bool = bool(shown.get("board_targeting", false))
	if not aiming and not shown.has(floor_key) and not shown.has(MARKER_KEY): return marker
	var floor: Array = shown.get(floor_key, shown.get(REST_KEY, {}).get("threats", []))
	return aimed_rows(floor, marker) if aiming else floor

static func lob_owners(mark: Dictionary) -> Array:
	if mark.is_empty(): return []
	return mark.get("owners", [int(mark["enemy"]["id"])])

static func coverage_inputs(rows: Array, targeting: bool, shown: Dictionary, lob: Dictionary, snare_sight: Dictionary) -> Array:
	var lob_tiles: Dictionary = {}
	for tile: Vector2i in lob:
		lob_tiles[tile] = [lob_owners(lob[tile]), bool(lob[tile]["center"]), lob[tile].get("intent_ids", {})]
	var public_rows: Array
	for threat: Dictionary in shown.get(REST_KEY, {}).get("threats", []):
		if bool(threat.get("area_announced", threat.get("area_fixed", false))): public_rows.append(threat.get("tiles", []))
	return [rows, targeting, shown.get("umbra_visible_tiles"), snare_sight, lob_tiles, public_rows, shown.get("visible_enemy_ids")]

static func snare_sight(state: Dictionary) -> Dictionary:
	var visible: Dictionary = {}
	if state.get("objective", {}).get("special_type") != "umbral_snare": return visible
	for exit: Dictionary in state["objective"]["exits"]:
		visible[exit["target_tile"]] = true
		visible[exit["door_tile"]] = true
	for enemy: Dictionary in state.get("enemies", []):
		if bool(enemy.get("snare_sealbinder", false)) and int(enemy.get("hp", 0)) > 0: visible[enemy["pos"]] = true
	return visible

# Floor and marker each keep their own visible membership and contour masks.
static func coverage(threats: Array, targeting: bool = false, state: Dictionary = {}, shown: Dictionary = {}, lob: Dictionary = {}) -> Dictionary:
	var alphas: Dictionary = {}
	var rules: Dictionary = {}
	var announced: Dictionary = {}
	var key_alphas: Dictionary = {}
	var outline_keys: Dictionary = {}
	var connector_members: Dictionary = {}
	var rule_contacts: Dictionary = {}
	var layered_keys: Dictionary = {}
	var rule_icon: String = ""
	var key_order: Dictionary
	for threat: Dictionary in threats:
		var key: String = str(threat.get("key", ""))
		key_order[key] = true
		var alpha: float = float(threat.get("alpha", 1.0))
		var rule: bool = key == RULE_KEY or bool(threat.get("rule_outline", false))
		var public: bool = bool(threat.get("area_announced", threat.get("area_fixed", false)))
		var tiles: Array = row_tiles(threat, targeting)
		var outlined: bool = not threat.get("fill_only", false)
		var contact: bool = threat.get("hero_hit", false)
		var enemy_connector: bool = outlined and not contact and key.begins_with("enemy_")
		var omit_floor: bool = uses_only_connector(threat, tiles, state, shown)
		if rule: layered_keys[key] = true
		if key == RULE_KEY and threat.has("rule_icon"): rule_icon = threat["rule_icon"]
		for tile: Vector2i in tiles:
			# Connector membership also includes live attacks whose floor is blank.
			# Pass contacts can own floor contours after aim without owning a link.
			if enemy_connector:
				_add_connector_member(connector_members, tile, key, alpha, threat.get("connector_kind"))
			if omit_floor: continue
			alphas[tile] = maxf(float(alphas.get(tile, 0.0)), alpha)
			if public: announced[tile] = true
			_add_alpha(key_alphas, tile, key, alpha)
			if outlined:
				(outline_keys.get_or_add(tile, {}) as Dictionary)[key] = true
			if key == RULE_KEY and contact: rule_contacts[tile] = true
	var lob_centers: Dictionary = {}
	for tile: Vector2i in lob:
		for id: int in lob_owners(lob[tile]):
			var key: String = "enemy_%d" % id
			key_order[key] = true
			_add_alpha(key_alphas, tile, key, 1.0)
			_add_connector_member(connector_members, tile, key, 1.0, TravelKinds.KINDS.get(lob[tile].get("intent_ids", {}).get(id, "lob_slag"), ""))
			(outline_keys.get_or_add(tile, {}) as Dictionary)[key] = true
		lob_centers[tile] = bool(lob[tile]["center"])
	# Announcements are shared public sight, even when the marker and floor
	# rows differ. Ordinary hidden tiles have no membership in any contour.
	var public_tiles: Dictionary = announced.duplicate()
	for threat: Dictionary in shown.get(REST_KEY, {}).get("threats", []):
		if not bool(threat.get("area_announced", threat.get("area_fixed", false))): continue
		for tile: Vector2i in threat.get("tiles", []): public_tiles[tile] = true
	for tile: Vector2i in connector_members.keys():
		if not published_at(state, shown, tile, public_tiles.has(tile)): connector_members.erase(tile)
	var owners: Dictionary = {}
	var rule_tiles_visible: Dictionary = {}
	var contour_owners: Dictionary = {}
	for tile: Vector2i in key_alphas:
		var keys: Array
		var outlined: Array
		if published_at(state, shown, tile, public_tiles.has(tile)):
			keys = key_alphas[tile].keys()
			outlined = outline_keys.get(tile, {}).keys()
		else:
			# Pass can disclose a rule contact on a hidden tile. That
			# disclosure does not extend to creature warning geometry.
			if not rule_contacts.has(tile): continue
			keys = [RULE_KEY]
			if outline_keys.get(tile, {}).has(RULE_KEY): outlined = [RULE_KEY]
		owners[tile] = keys
		contour_owners[tile] = outlined
		for key: String in keys:
			if layered_keys.has(key): rules[tile] = true
			if key == RULE_KEY: rule_tiles_visible[tile] = true
	var contours: Dictionary = {}
	for tile: Vector2i in owners:
		var groups: Dictionary = {}
		for key: String in contour_owners[tile]:
			groups[key] = Contours.masks(contour_owners, tile, key)
		contours[tile] = groups
	return {"alphas": alphas, "rules": rules, "announced": announced, "owners": owners, "key_alphas": key_alphas,
		"contours": contours, "connector_members": connector_members, "layered_keys": layered_keys, "rule_region": rule_tiles_visible, "rule_icon": rule_icon, "key_order": key_order.keys(), "lob_centers": lob_centers, "geometry": {}}

static func uses_only_connector(row: Dictionary, tiles: Array, state: Dictionary, shown: Dictionary) -> bool:
	if tiles.size() != 1 or row.get("area") != false: return false
	var key: String = str(row.get("key", ""))
	if not key.begins_with("enemy_"): return false
	if row.get("area_announced", false) or row.get("area_fixed", false) or row.get("rule_outline", false): return false
	if row.get("fill_only", false) or row.get("hero_hit", false): return false
	# Keep visible single-target warnings off the floor even when they have no arc.
	var id: int = int(key.trim_prefix("enemy_"))
	for enemy: Dictionary in state.get("enemies", []):
		if int(enemy.get("id", -1)) != id or int(enemy.get("hp", 0)) <= 0: continue
		if not shown.has("visible_enemy_ids") or (shown["visible_enemy_ids"] as Array).has(id): return true
		return _hidden_single_has_arc(enemy, tiles[0], row, state)
	return false

static func _hidden_single_has_arc(enemy: Dictionary, tile: Vector2i, row: Dictionary, state: Dictionary) -> bool:
	if float(row.get("alpha", 1.0)) <= 0.0: return false
	var intent: Dictionary = Bramble.presentation_intent(state, enemy, enemy.get("intent", {}))
	var travel: Variant = row.get("connector_kind")
	var kind: String = TravelKinds.KINDS.get(intent.get("id", ""), "") if travel == null else travel
	if not ConnectorStyle.CONNECTOR_KINDS.has(kind): return false
	var footprint: Vector2i = enemy.get("footprint", Vector2i.ONE)
	var definition: Dictionary = GameData.enemies().get(enemy.get("type", ""), {})
	var authored: Array = definition.get("footprint", [])
	if authored.size() >= 2: footprint = footprint.max(Vector2i(int(authored[0]), int(authored[1])))
	var bounds := Rect2(Vector2(enemy["pos"]), Vector2(footprint.max(Vector2i.ONE)))
	return not ConnectorStyle.inside_large_footprint(bounds, Vector2(tile) + Vector2.ONE * 0.5)

static func _add_connector_member(members: Dictionary, tile: Vector2i, key: String, alpha: float, travel_kind: Variant) -> void:
	var tile_members: Dictionary = members.get_or_add(tile, {})
	var prior: Array = tile_members.get(key, [0.0, null])
	# Null means a live row uses the source's current intent. An explicit
	# empty kind belongs to an unresolved held stamp and must never use it.
	tile_members[key] = [maxf(alpha, float(prior[0])), prior[1] if travel_kind == null else travel_kind]

static func _add_alpha(key_alphas: Dictionary, tile: Vector2i, key: String, alpha: float) -> void:
	var groups: Dictionary = key_alphas.get_or_add(tile, {})
	groups[key] = maxf(float(groups.get(key, 0.0)), alpha)

static func hero_fill_alpha(seconds: float, reduced_motion: bool) -> float:
	if reduced_motion: return HERO_FILL_ALPHA
	return HERO_FILL_ALPHA + (PULSE_MAX - PULSE_MIN) * 0.5 * sin(TAU * seconds / PULSE_SECONDS)

static func needs_pulse(presentation: Dictionary, threats: Dictionary) -> bool:
	return not bool(presentation.get("reduced_motion", false)) and threats.has(hero_tile(presentation))

static func hero_tile(presentation: Dictionary, targeting: bool = false) -> Vector2i:
	var release: Vector2i = presentation.get(REST_KEY, {}).get("hero_tile", Vector2i(-1, -1))
	return release if targeting else presentation.get(FLOOR_HERO_KEY, release)

static func tile_geometry(board: Control, tile: Vector2i, polygon: PackedVector2Array) -> Dictionary:
	var center: Vector2 = board.call("_tile_center", tile)
	return geometry(center, polygon)

static func geometry(center: Vector2, polygon: PackedVector2Array) -> Dictionary:
	var edge: Vector2 = polygon[1] - polygon[0]
	var edge_distance: float = absf(edge.cross(center - polygon[0])) / edge.length()
	return {
		"center": center,
		"inner": _inset_diamond(polygon, center, edge_distance, LEGACY_OUTLINE_WIDTH),
		"polygon": polygon,
	}

static func _inset_diamond(polygon: PackedVector2Array, center: Vector2, edge_distance: float, stroke_width: float) -> PackedVector2Array:
	# Offset each edge by half the stroke so the paint stays inside the tile.
	var scale: float = maxf(0.0, 1.0 - stroke_width * 0.5 / edge_distance)
	var inset := PackedVector2Array()
	for point: Vector2 in polygon:
		inset.append(center + (point - center) * scale)
	return inset

static func outline_operations(paint: Dictionary, key: String) -> Array[Array]:
	var alpha: float = paint["key_alphas"][key]
	var mask: Vector2i = paint["contours"][key]
	var operations: Array[Array]
	var total_depth: float = OUTLINE_WIDTH + OUTLINE_BAND_WIDTH
	for strip: PackedVector2Array in Contours.strips(paint["polygon"], mask, OUTLINE_WIDTH, OUTLINE_BAND_WIDTH, total_depth):
		operations.append([strip, Color(OUTLINE_BAND_COLOR, OUTLINE_BAND_ALPHA * alpha)])
	for strip: PackedVector2Array in Contours.strips(paint["polygon"], mask, 0.0, OUTLINE_WIDTH, total_depth):
		operations.append([strip, Color(OUTLINE_COLOR, OUTLINE_ALPHA * alpha)])
	return operations

# The coverage object is owned by the board and shared with its retained
# layers. A new polygon replaces this tile's cache on layout or camera change.
static func cached_geometry(board: Control, coverage: Dictionary, tile: Vector2i, polygon: PackedVector2Array) -> Dictionary:
	var cache: Dictionary = coverage["geometry"]
	var paint: Dictionary = cache.get(tile, {})
	if paint.get("polygon") == polygon: return paint
	paint = tile_geometry(board, tile, polygon)
	paint["contours"] = coverage["contours"][tile]
	paint["key_alphas"] = coverage["key_alphas"][tile]
	paint["layered_keys"] = coverage["layered_keys"]
	paint["outline_ops"] = _bake_outlines(paint)
	cache[tile] = paint
	return paint

static func reproject_paint(board: Control, tile: Vector2i, polygon: PackedVector2Array, paint: Dictionary) -> Dictionary:
	if paint["polygon"] == polygon: return paint
	var next: Dictionary = paint.merged(tile_geometry(board, tile, polygon), true)
	next["outline_ops"] = _bake_outlines(next)
	return next

static func _bake_outlines(paint: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key: String in paint["contours"]:
		if not paint.get("layered_keys", {}).has(key): result[key] = outline_operations(paint, key)
	return result

static func draw_tile_outline(canvas: CanvasItem, paint: Dictionary, selected: Array = [], dim_alpha: float = 1.0) -> void:
	for key: String in paint.get("contours", {}):
		var modulation: float = dim_alpha if not selected.is_empty() and not selected.has(key) else 1.0
		for arguments: Array in paint["outline_ops"][key]:
			var color: Color = arguments[1]
			canvas.draw_colored_polygon(arguments[0], Color(color, color.a * modulation))

# Historical per-tile paint for the hover benchmark's frozen baseline.
static func draw_tile(board: Control, tile: Vector2i, polygon: PackedVector2Array, threats: Dictionary, hero_tile: Vector2i, reduced_motion: bool, draw_tags: Variant = null) -> void:
	if not threats.has(tile) or not visible_at(board, tile): return
	var alpha: float = float(threats[tile])
	var paint: Dictionary = tile_geometry(board, tile, polygon)
	var fill: float = hero_fill_alpha(float(preload("res://scripts/presentation_clock.gd").ticks_msec()) / 1000.0, reduced_motion) if tile == hero_tile else FILL_ALPHA
	board.draw_colored_polygon(paint["inner"], Color(Palette.DANGER, fill * alpha))
	var center: Vector2 = paint["center"]
	var edge: Vector2 = polygon[1] - polygon[0]
	var distance: float = absf(edge.cross(center - polygon[0])) / edge.length()
	board.draw_polyline(_inset_diamond(polygon, center, distance, OUTLINE_BAND_WIDTH), Color(OUTLINE_BAND_COLOR, OUTLINE_BAND_ALPHA * alpha), OUTLINE_BAND_WIDTH)
	board.draw_polyline(paint["inner"], Color(OUTLINE_COLOR, OUTLINE_ALPHA * alpha), LEGACY_OUTLINE_WIDTH, true)

static func draw_zone_tag(_board: Control, _tag: Dictionary, _center: Vector2) -> void:
	pass
