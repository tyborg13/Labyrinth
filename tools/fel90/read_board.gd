extends RefCounted
## Read production floor/connector products and score the director's flags.

const Threats = preload("res://scripts/threat_tiles.gd")
const PassRed = preload("res://scripts/pass_forecast_red_tiles.gd")
const Badges = preload("res://scripts/intent_badges.gd")
const Kinds = preload("res://scripts/threat_intent_kinds.gd")
const Bramble = preload("res://scripts/enemy_mechanics/bramble.gd")
const Marked = preload("res://scripts/enemy_mechanics/marked_strike.gd")
const Areas = preload("res://scripts/boss_area_rules.gd")
const Geometry = preload("res://tools/fel90/geometry.gd")
const Occluders = preload("res://tools/fel90/occluders.gd")
const Connectors = preload("res://tools/fel90/connectors.gd")
const NEIGHBORS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const BURIED_AREA := 0.5
const BURIED_LENGTH := 0.4
const CROSSING_TILES := 2
const FLAGS := ["F1", "F1u", "F2", "F3", "F4", "F5", "F6", "F7"]

var _occluders := Occluders.new()

static func coverage(board: Control) -> Dictionary:
	var native: Dictionary = board._floor_threat_coverage
	var zones: Dictionary
	for group: Dictionary in board._threat_floor.groups:
		zones[group["key"]] = group["tiles"].keys()
	var owners: Dictionary
	for tile: Vector2i in native.get("owners", {}):
		owners[coord(tile)] = native["owners"][tile]
	var sockets: Dictionary
	for tile: Vector2i in board._threat_floor.sockets:
		sockets[coord(tile)] = board._threat_floor.sockets[tile]
	return {"owners": owners, "zones": zones, "sockets": sockets}

func measure(board: Control, engine: RefCounted, state: Dictionary) -> Dictionary:
	var paint: Dictionary = coverage(board)
	var zones: Dictionary = paint["zones"]
	var by_tile: Dictionary
	for key: String in zones:
		for tile: Vector2i in zones[key]:
			(by_tile.get_or_add(tile, []) as Array).append(key)
	var shared: Dictionary
	var max_owners: int = 0
	for tile: Vector2i in by_tile:
		var owners: Array = by_tile[tile]
		max_owners = maxi(max_owners, owners.size())
		if owners.size() >= 2: shared[coord(tile)] = owners
	var shown: Dictionary = board.presentation
	var rest: Dictionary = shown.get(Threats.REST_KEY, {})
	var rows: Dictionary
	for row: Dictionary in Threats.floor_coverage_rows(shown, PassRed.FLOOR_KEY, Threats.marker_rows(shown)):
		(rows.get_or_add(row.get("key", ""), []) as Array).append(row)
	var badges: Dictionary
	for badge: Dictionary in rest.get("badges", []): badges[badge["key"]] = badge
	var all_keys: Dictionary
	for enemy: Dictionary in state["enemies"]: all_keys["enemy_%d" % int(enemy["id"])] = true
	var orders: Dictionary = Badges.enemy_orders(engine, state, all_keys)
	_occluders.take(board)
	var sources: Dictionary
	for enemy: Dictionary in state["enemies"]:
		if int(enemy.get("hp", 0)) <= 0: continue
		var key: String = "enemy_%d" % int(enemy["id"])
		var tile_list: Array = zones.get(key, [])
		var badge: Dictionary = badges.get(key, {})
		var part_exists: bool = board._threat_connectors.parts_by_key.has(key)
		var held: Dictionary = _held_intents(board, state, enemy, key)
		if tile_list.is_empty() and badge.is_empty() and not part_exists and held.is_empty() and not rows.has(key): continue
		var hidden: bool = shown.has("visible_enemy_ids") and enemy["id"] not in shown["visible_enemy_ids"]
		var intent: Dictionary = Bramble.presentation_intent(state, enemy, enemy.get("intent", {}))
		var footprint := Rect2(Vector2(enemy["pos"]), Vector2(board._resolved_unit_footprint(enemy)))
		var others: Dictionary
		for tile: Vector2i in by_tile:
			var different: Array = by_tile[tile].filter(func(owner: String) -> bool: return owner != key)
			if not different.is_empty(): others[tile] = different
		var path: Dictionary = Connectors.measure(board, key, footprint, hidden, others, _occluders)
		var numbers: Dictionary = _numbers(board, key, tile_list, footprint, path, shared)
		var flags: Array[String]
		if not tile_list.is_empty() and not numbers["zone_touches_footprint"] and not path["drawn"]:
			flags.append("F1u" if hidden else "F1")
		if numbers["shared_tiles"] > 0: flags.append("F2")
		if numbers["buried_zone_fraction"] > BURIED_AREA: flags.append("F4")
		if numbers["buried_source_fraction"] > BURIED_AREA: flags.append("F5")
		if numbers["max_connector_part_buried_fraction"] > BURIED_LENGTH: flags.append("F6")
		if numbers["max_part_tiles_crossed_per_owner"] > CROSSING_TILES: flags.append("F7")
		var zones_and_links: bool = not tile_list.is_empty() or path["drawn"] or not held.is_empty()
		var announced_intents: Array = held.keys()
		if not intent.get("id", "").is_empty() and not announced_intents.has(intent["id"]) and (
				not badge.is_empty() or rows.has(key) or announced_intents.is_empty()):
			announced_intents.push_front(intent["id"])
		sources[key] = {"type": enemy["type"], "intent": intent.get("id", ""), "announced_intents": announced_intents,
			"held_intents": held, "due": badge.get("acting", orders.has(key)), "visible": not hidden,
			"has_badge": not badge.is_empty(), "badge_family": badge.get("family", ""),
			"cancelled": badge.get("cancelled", false), "has_zone_or_link": zones_and_links,
			"declared_kind": Kinds.KINDS.get(intent.get("id", ""), "none"), "flags": flags,
			"numbers": numbers, "position": enemy["pos"], "footprint": footprint.size,
			"connector_drawn": path["drawn"], "connector_parts": path["parts"], "twins": []}
	_twins(sources, zones)
	var state_flags: Array[String]
	for flag: String in FLAGS:
		for source: Dictionary in sources.values():
			if flag not in source["flags"]: continue
			state_flags.append(flag)
			break
	return {"coverage": paint, "sources": sources, "shared_tiles": shared,
		"max_owners": max_owners, "flags": state_flags, "missing_alpha_bounds": _occluders.missing_bounds.duplicate()}

static func _held_intents(board: Control, state: Dictionary, enemy: Dictionary, key: String) -> Dictionary:
	var result: Dictionary
	var id: int = enemy["id"]
	for mark: Dictionary in board.BurrowView.marks(state):
		if mark["enemy_id"] == id: _add_mark(result, mark["declaring_intent_id"], mark["tile"])
	for tile: Vector2i in board.IcefallView.held_tiles(state, enemy):
		_add_mark(result, Marked.warning_intent_id(enemy, false), tile)
	for tile: Vector2i in Areas.pending_wall_tiles(state, enemy):
		_add_mark(result, Areas.pending_wall_intent_id(enemy), tile)
	var coverage_members: Dictionary = board._floor_threat_coverage.get("connector_members", {})
	for tile: Vector2i in board._floor_threat_coverage.get("lob_centers", {}):
		if coverage_members.get(tile, {}).has(key): _add_mark(result, Marked.warning_intent_id(enemy, true), tile)
	return result

static func _add_mark(result: Dictionary, intent: String, tile: Vector2i) -> void:
	if intent.is_empty(): return
	var tiles: Array = result.get_or_add(intent, [])
	if not tiles.has(tile): tiles.append(tile)

func _numbers(board: Control, key: String, zone: Array, footprint: Rect2, path: Dictionary, shared: Dictionary) -> Dictionary:
	var full_zone: float = 0.0
	var buried_zone: float = 0.0
	var shared_count: int = 0
	var adjacent: bool = false
	var canvas: Transform2D = board.get_global_transform_with_canvas()
	for tile: Vector2i in zone:
		var tile_rect := Rect2(Vector2(tile), Vector2.ONE)
		adjacent = adjacent or footprint.intersects(tile_rect)
		for step: Vector2i in NEIGHBORS:
			adjacent = adjacent or footprint.intersects(Rect2(tile_rect.position + Vector2(step), Vector2.ONE))
		var poly: PackedVector2Array = canvas * board._tile_polygon(tile)
		full_zone += Geometry.polygon_area(poly)
		buried_zone += Geometry.covered_area(poly, _occluders.at_floor(tile))
		shared_count += int(shared.has(coord(tile)))
	var body: Rect2 = _occluders.source_rect(key)
	var buried_source: float = Geometry.covered_area(Geometry.rect_polygon(body), _occluders.props_in_front_of_source(key)) if body.has_area() else 0.0
	var max_buried: float = 0.0
	var max_crossed: int = 0
	for part: Dictionary in path["parts"]:
		max_buried = maxf(max_buried, part["buried_fraction"])
		for count: int in part["crossed_tiles_by_owner"].values(): max_crossed = maxi(max_crossed, count)
	return {"zone_tiles": zone.size(), "zone_touches_footprint": adjacent, "shared_tiles": shared_count,
		"zone_area_px2": full_zone, "buried_zone_px2": buried_zone, "buried_zone_fraction": _ratio(buried_zone, full_zone),
		"source_area_px2": body.get_area(), "buried_source_px2": buried_source, "buried_source_fraction": _ratio(buried_source, body.get_area()),
		"connector_px": path["length_px"], "buried_connector_px": path["buried_px"],
		"buried_connector_fraction": _ratio(path["buried_px"], path["length_px"]), "crossed_tiles": path["crossed_tiles"],
		"max_connector_part_buried_fraction": max_buried, "max_part_tiles_crossed_per_owner": max_crossed}

static func _ratio(numerator: float, denominator: float) -> float:
	return clampf(numerator / denominator, 0.0, 1.0) if denominator > 0.0 else 0.0

static func _twins(sources: Dictionary, zones: Dictionary) -> void:
	for key: String in zones:
		if not sources.has(key): continue
		var nearby: Dictionary
		for tile: Vector2i in zones[key]:
			nearby[tile] = true
			for step: Vector2i in NEIGHBORS: nearby[tile + step] = true
		for other: String in zones:
			if other <= key or not sources.has(other) or sources[key]["type"] != sources[other]["type"]: continue
			if not (zones[other] as Array).any(func(tile: Vector2i) -> bool: return nearby.has(tile)): continue
			for pair: Array in [[key, other], [other, key]]:
				var source: Dictionary = sources[pair[0]]
				if "F3" not in source["flags"]: source["flags"].append("F3")
				source["twins"].append(pair[1])

static func coord(tile: Vector2i) -> String:
	return "%d,%d" % [tile.x, tile.y]
