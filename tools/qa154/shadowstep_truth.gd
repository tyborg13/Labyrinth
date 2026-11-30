extends RefCounted
## Independent Shadowstep expectation for the AREA02 beat audit.
const Paths = preload("res://scripts/path_utils.gd")
const Burrow = preload("res://scripts/enemy_mechanics/burrow.gd")
const Blink = preload("res://scripts/enemy_mechanics/stalker.gd")

static func landings(engine: RefCounted, before: Dictionary, instance: Dictionary) -> Array[Vector2i]:
	var state: Dictionary = before.duplicate(true)
	var visible: Dictionary = engine.umbra_visible_tile_lookup(state)
	var hero: Vector2i = state["player"]["pos"]
	var dials: Dictionary = instance["dials"]
	var who: Variant = dials.get("who", "all_hidden")
	var targets: Array[Dictionary]
	for enemy: Dictionary in before["enemies"]:
		if int(enemy.get("hp", 0)) <= 0 or engine.is_enemy_visible_to_player(before, enemy, visible): continue
		if not Burrow.targetable(enemy, {"type": "blink"}) or engine._force_actor_anchored(before, "enemy", int(enemy["id"])): continue
		if who is Array and not who.has(enemy["type"]): continue
		targets.append(enemy)
	targets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var distance_a: int = Paths.manhattan(a["pos"], hero)
		var distance_b: int = Paths.manhattan(b["pos"], hero)
		return distance_a < distance_b if distance_a != distance_b else before["enemies"].find(a) < before["enemies"].find(b))
	var result: Array[Vector2i]
	for enemy: Dictionary in targets:
		var id: int = int(enemy["id"])
		var origin: Vector2i = enemy["pos"]
		var occupied: Dictionary = engine._enemy_blocking_tiles(state, id)
		var legal: Array[Vector2i]
		for tile: Vector2i in Paths.diamond_tiles(origin, int(dials["blink"]), state["grid"]):
			# bd2f2f823 requires a landing strictly closer to the hero.
			if Paths.manhattan(tile, hero) >= Paths.manhattan(origin, hero): continue
			if engine.is_tile_visible_to_player(state, tile, visible) and engine._enemy_can_occupy_anchor(state, enemy, tile, occupied):
				legal.append(tile)
		var best: Vector2i = engine.INVALID_TILE
		for tile: Vector2i in legal:
			if best == engine.INVALID_TILE or Paths.manhattan(tile, hero) < Paths.manhattan(best, hero): best = tile
		if best == engine.INVALID_TILE: continue
		state = Blink.blink(engine, state, engine._enemy_index_for_id(state, id), best)
		var final: Vector2i = engine._surface_actor(state, "enemy", id).get("pos", origin)
		if final != origin: result.append(final)
	return result
