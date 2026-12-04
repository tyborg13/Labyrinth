extends RefCounted
## Inspect the live board after the same input paths used in combat.

const Reveal = preload("res://scripts/board_occlusion_reveal.gd")
const EXIT_CASE := "s16-f10-t03"
const OCCLUSION_CASES := {"s08-f08-t02": "enemy_2", "s05-f09-t03": "enemy_1"}
const PILLAR_OVER_HERO_CASE := "s08-f08-t02"

static func check_case(host: RefCounted, id: String, hero: Vector2i, expected: Array) -> String:
	if id == EXIT_CASE: return await _check_exits(host, hero, expected)
	if OCCLUSION_CASES.has(id): return await _check_reveal(host, id, hero, expected)
	return ""

static func _check_exits(host: RefCounted, hero: Vector2i, expected: Array) -> String:
	var board: Control = host.board
	var scene: Node = host.scene
	var hero_point: Vector2 = board.get_global_transform_with_canvas() * board.world_position_for_tile(hero)
	var hud: Control = scene.get("_section_map_hud_button")
	for destination: String in ["hud", "window"]:
		await host.move_pointer(hero_point)
		if _isolated(board) != expected: return "exit proof could not isolate the hero attackers"
		print("FEL91 EXIT %s before=%s" % [destination, JSON.stringify(_isolated(board))])
		if destination == "hud":
			await host.move_pointer(hud.get_global_rect().get_center())
		else:
			scene.notification(Node.NOTIFICATION_WM_MOUSE_EXIT)
			await host._settle_frames()
		if not _isolated(board).is_empty() or board.get("_hover_tile").x >= 0 or scene.get("_hovered_board_tile").x >= 0:
			return "%s exit retained board hover or isolation: %s" % [destination, _isolated(board)]
		print("FEL91 EXIT %s after=%s" % [destination, JSON.stringify(_isolated(board))])
	await host.move_pointer(hero_point)
	if _isolated(board) != expected: return "the pointer could not isolate again on return"
	print("FEL91 EXIT return=%s" % JSON.stringify(_isolated(board)))
	return ""

static func _check_reveal(host: RefCounted, id: String, hero: Vector2i, expected: Array) -> String:
	var board: Control = host.board
	var reveal: Node = board.get("_occlusion_reveal")
	var enemy: String = OCCLUSION_CASES[id]
	var enemy_target: String = Reveal.target_id("unit", enemy, Vector2i.ZERO)
	var hero_occluders: Dictionary = reveal.occluders_for(hero)
	if not hero_occluders.has(enemy_target): return "%s lacks the expected hero occluder %s" % [id, enemy]
	if _on(reveal, enemy_target) or not is_equal_approx(reveal.unit_alpha(enemy), 1.0):
		return "%s let the named attacker fade on initial hero hover" % id
	var empty: Vector2i = _empty_tile_under(board, reveal, enemy_target)
	if empty.x < 0: return "%s has no empty tile under %s" % [id, enemy]
	await host.hover_tile(empty)
	if not _on(reveal, enemy_target): return "%s empty tile did not fade %s" % [id, enemy]
	await host.hover_tile(hero)
	if reveal.focus_tile != hero or _isolated(board) != expected: return "%s did not isolate on hero focus" % id
	var attacker_targets: Dictionary
	for key: String in expected:
		var target: String = Reveal.target_id("unit", key, Vector2i.ZERO)
		if _on(reveal, target): return "%s hero hover faded %s" % [id, target]
		attacker_targets[key] = false
	var pillars: Array[String]
	for target: String in hero_occluders:
		if hero_occluders[target]["category"] == "pillar":
			if not _on(reveal, target): return "%s hero hover exempted %s" % [id, target]
			pillars.append(target)
	if id == PILLAR_OVER_HERO_CASE and pillars.is_empty(): return "%s lacks a pillar covering the hero tile" % id
	await host.hover_tile(empty)
	if reveal.focus_tile != empty or not _on(reveal, enemy_target): return "%s moving back to empty floor did not fade %s" % [id, enemy]
	print("FEL91 REVEAL %s hero=%s attackers_on=%s pillars_on=%s empty=%s %s_on=true" % [
		id, hero, JSON.stringify(attacker_targets), JSON.stringify(pillars), empty, enemy])
	if pillars.is_empty(): return await _check_pillar_on_floor(host, reveal, id)
	return ""

static func _check_pillar_on_floor(host: RefCounted, reveal: Node, id: String) -> String:
	for tile: Vector2i in host.board.controller_navigable_tiles():
		for target: String in reveal.occluders_for(tile):
			if not target.begins_with("pillar:"): continue
			await host.hover_tile(tile)
			if not _on(reveal, target): return "%s floor hover did not fade %s" % [id, target]
			print("FEL91 REVEAL %s pillar_control_tile=%s %s_on=true" % [id, tile, target])
			return ""
	return "%s lacks a pillar covering any navigable floor tile" % id

static func _empty_tile_under(board: Control, reveal: Node, target: String) -> Vector2i:
	var occupied: Dictionary
	for unit: Dictionary in board._visible_units():
		for tile: Vector2i in board._unit_footprint_tiles(unit): occupied[tile] = true
	for terrain: Dictionary in board.combat_state.get("terrain", []): occupied[terrain["pos"]] = true
	for tile: Vector2i in board.controller_navigable_tiles():
		if not occupied.has(tile) and reveal.occluders_for(tile).has(target): return tile
	return Vector2i(-1, -1)

static func _on(reveal: Node, target: String) -> bool:
	return bool(reveal.targets.get(target, {}).get("on", false))

static func _isolated(board: Control) -> Array:
	return board.presentation.get("isolated_enemy_actor_keys", [])
