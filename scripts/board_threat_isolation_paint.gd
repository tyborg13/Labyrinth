extends RefCounted

## Original paint order, with retained enemy ownership at command boundaries.
const Isolation = preload("res://scripts/board_threat_isolation.gd")
const Threats = preload("res://scripts/threat_tiles.gd")
const Red = preload("res://scripts/pass_forecast_red_tiles.gd")

# The projected overlay can combine previews from several enemies.
static func projected_attack_paint(board: Control) -> Dictionary:
	var shown: Dictionary = board.presentation
	var previews: Array = shown.get("enemy_threat_previews", [])
	var paint: Dictionary
	if previews.is_empty(): return paint
	var targeting: bool = shown.get("board_targeting", false) or not shown.has(Red.FLOOR_KEY)
	var rows: Array = Threats.floor_coverage_rows(shown, Red.FLOOR_KEY, Threats.marker_rows(shown))
	var members: Dictionary = board._floor_threat_coverage.get("connector_members", {})
	for preview: Dictionary in previews:
		var key: String = preview.get("enemy_key", "")
		var tiles: Array = preview.get("projected_attack", [])
		for tile: Vector2i in tiles:
			if paint.get(tile, false): continue
			paint[tile] = tiles.size() != 1 or not members.get(tile, {}).has(key) \
				or not _connector_only_at(board.combat_state, shown, rows, targeting, key, tile)
	return paint

static func _connector_only_at(state: Dictionary, shown: Dictionary, rows: Array, targeting: bool, key: String, tile: Vector2i) -> bool:
	var found: bool = false
	for row: Dictionary in rows:
		if row.get("key", "") != key or row.get("hero_hit", false): continue
		var tiles: Array = Threats.row_tiles(row, targeting)
		if not tiles.has(tile): continue
		if not Threats.uses_only_connector(row, tiles, state, shown): return false
		found = true
	return found

static func effects(board: Control) -> void:
	board._slice_op("_draw_effect_overlay", [], true)
	for marker: Dictionary in board.presentation.get("collision_markers", []):
		board._threat_slice_keys = Isolation.owner_keys(marker)
		board._slice_op("_draw_isolated_collision", [marker])
	board._threat_slice_keys.clear()
	for kind: String in ["burrow", "meteor", "icefall", "lob", "area"]:
		if kind == "meteor":
			board._slice_op("_draw_meteor_mark_badges", [false])
			continue
		for enemy: Dictionary in board.combat_state.get("enemies", []):
			if kind == "area" and preload("res://scripts/boss_area_marks.gd").tiles(board.combat_state, enemy).is_empty(): continue
			if kind == "burrow" and not bool(enemy.get("burrowed", false)): continue
			if kind == "icefall" and (enemy.get("icefall_tiles", []) as Array).is_empty(): continue
			if kind == "lob" and (enemy.get("lob_tiles", []) as Array).is_empty() and not (enemy.get("intent", {}).get("actions", []) as Array).any(func(action: Dictionary) -> bool: return str(action.get("type", "")) in ["lob_mark", "lob_land"]): continue
			board._threat_slice_keys.append("enemy_%d" % int(enemy.get("id", -1)))
			board._slice_op("_draw_isolated_mechanic_badges", [kind, enemy])
			board._threat_slice_keys.clear()
	var wind_source: int = int(board.combat_state.get("wind", {}).get("source_id", -1))
	if wind_source >= 0: board._threat_slice_keys.append("enemy_%d" % wind_source)
	board._slice_op("_draw_isolated_wind_collisions", [])
	board._threat_slice_keys.clear()
	board._slice_op("_draw_lethal_preview_icons", [board._visible_units()], true)
	board._slice_op("_draw_movement_risk_chips", [])
	board._slice_op("_draw_status_text", [])
	board._slice_op("_draw_floating_texts", [], true)

static func telegraphs(board: Control) -> void:
	for threat: Dictionary in board.presentation.get("enemy_threat_previews", []):
		if str(threat.get("projected_attack_action", {}).get("type", "")) != "chain_discharge": continue
		board._threat_slice_keys.append(str(threat.get("enemy_key", "")))
		board._slice_op("_draw_isolated_chain", [threat], true)
		board._threat_slice_keys.clear()

static func scene(board: Control) -> void:
	var tile: Vector2i = board._render_layer_tile
	if tile.x < 0: return
	if board._render_layer_scene_effect_pass != 0:
		board._slice_op("_draw_elemental_scene_depth_pass", [tile, board._render_layer_scene_effect_pass > 0], true)
		return
	board._slice_op("_draw_board_surface", [tile])
	for entry: Array in board._scene_paths_at(tile):
		board._threat_slice_keys.clear()
		for threat: Dictionary in board.presentation.get("enemy_threat_previews", []):
			if entry[0] == board._vector2i_array(threat.get("projected_path", [])) and not bool(entry[2]): board._threat_slice_keys.append(str(threat.get("enemy_key", "")))
		board._slice_op("_draw_isolated_path", [entry, tile])
	board._threat_slice_keys.clear()
	for arrow: Array in board._scene_arrows_at(tile):
		board._threat_slice_keys.assign(arrow[1])
		board._slice_op("_draw_isolated_arrow", [arrow[0]])
	board._threat_slice_keys.clear()
	board._slice_op("_draw_noctyrax_refuge_tile", [tile])
	board._slice_op("_draw_isolated_props", [tile], true)
	var owner: Control = board.get("_render_instrumentation_owner")
	if is_instance_valid(owner) and is_instance_valid(owner.get("_occlusion_silhouettes")) and bool(owner.get("_occlusion_silhouettes").get("tool_enabled")): return
	for unit: Dictionary in board._scene_isolated_units_at(tile):
		board._threat_slice_keys = Isolation.owner_keys(unit, board)
		board._slice_op("_draw_unit_body", [unit], true)
	board._threat_slice_keys.clear()

