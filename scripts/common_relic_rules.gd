extends RefCounted

## Automatic common-relic rules. Forecasts execute these same hooks on a copy.
## Limits live in the ordinary saved payment/turn state, never on this helper.
const Data = preload("res://scripts/game_data.gd")
const Surface = preload("res://scripts/board_surface_rules.gd")
const Paths = preload("res://scripts/path_utils.gd")
const Tempo = preload("res://scripts/tempo_rules.gd")
const Retaliate = preload("res://scripts/retaliate_rules.gd")

static func start_combat(engine: RefCounted, state: Dictionary) -> Dictionary:
	# Light comes first: the illusion chooses among enemies visible at creation.
	for effect: Dictionary in engine._relic_effects(state):
		if str(effect.get("type", "")) == "start_combat_light":
			state = engine._create_umbra_light_source(state, state["player"]["pos"], effect)
	for effect: Dictionary in engine._relic_effects(state):
		if str(effect.get("type", "")) != "start_combat_adjacent_illusion":
			continue
		var occupied: Dictionary = engine._occupied_actor_tiles(state)
		var candidates: Dictionary = {}
		for direction: Vector2i in Paths.DIRS_4:
			var tile: Vector2i = state["player"]["pos"] + direction
			if Surface.can_place(state, tile) and not occupied.has(tile):
				candidates[tile] = true
		var visible: Array[Dictionary]
		for enemy: Dictionary in engine._live_enemies(state):
			if engine.is_enemy_visible_to_player(state, enemy): visible.append(enemy)
		var chosen: Vector2i = engine.INVALID_TILE
		var best: int = 2147483647
		var grid: Array = state["grid"]
		var centre := Vector2i((grid[0] as Array).size() / 2, grid.size() / 2)
		var ordered: Array[Vector2i]
		if visible.is_empty():
			for direction: Vector2i in Paths.DIRS_4:
				var tile: Vector2i = state["player"]["pos"] + direction
				if candidates.has(tile): ordered.append(tile)
		else:
			ordered.assign(engine._sorted_tiles_from_lookup(candidates))
		for tile: Vector2i in ordered:
			var distance: int = Paths.manhattan(tile, centre) if visible.is_empty() else 2147483647
			for enemy: Dictionary in visible:
				distance = mini(distance, engine._enemy_distance_to_tile(enemy, tile))
			if distance < best:
				chosen = tile
				best = distance
		if chosen != engine.INVALID_TILE:
			state = engine._create_illusion(state, chosen, Data.fixed_point_amount(int(effect.get("health", 2))))
	return turn_start(engine, state)

static func retained_block(effects: Array, previous: int) -> int:
	var cap: int = 0
	for effect: Dictionary in effects:
		if str(effect.get("type", "")) == "retain_turn_block":
			cap += Data.fixed_point_amount(int(effect.get("amount", 0)))
	return mini(previous, cap)

static func turn_start(engine: RefCounted, state: Dictionary) -> Dictionary:
	for effect: Dictionary in engine._relic_effects(state):
		if str(effect.get("type", "")) == "turn_start_surface_stoneskin" and Surface.unit_on(state, state["player"], str(effect.get("surface", ""))):
			var amount: int = engine.player_stoneskin_gain(state, Data.fixed_point_amount(int(effect.get("amount", 0))))
			state["player"]["stoneskin"] = int(state["player"].get("stoneskin", 0)) + amount
			state = engine._trigger_stoneskin_relics(state, amount)
	return state

static func card_block_effects(engine: RefCounted, state: Dictionary, action: Dictionary, amount: int) -> Array[Dictionary]:
	var active: Array[Dictionary]
	if amount <= 0 or (not action.has("_card_action_types") and str(action.get("_card_id", "")).is_empty()):
		return active
	var payment: Dictionary = state.get("pending_card_payment", {}) as Dictionary
	for effect: Dictionary in engine._relic_effects(state):
		var id: String = str(effect.get("relic_id", ""))
		if payment.get(id, false) or (id == "briar_vambrace" and payment.get("block_retaliate_used", false)):
			continue
		if str(effect.get("type", "")) == "card_block_retaliate" or (id == "reinforced_shield" and engine._relic_player_state_condition_met(state, effect)):
			active.append(effect)
	return active

static func give_player_block(engine: RefCounted, state: Dictionary, action: Dictionary, amount: int) -> int:
	var card_block: bool = action.has("_card_action_types") or not str(action.get("_card_id", "")).is_empty()
	if amount <= 0 or (card_block and preload("res://scripts/defense_relic_rules.gd").has_effect(engine._relic_effects(state), "prevent_card_block")):
		return 0
	var payment: Dictionary = state.get("pending_card_payment", {}) as Dictionary
	for effect: Dictionary in card_block_effects(engine, state, action, amount):
		var value: int = Data.fixed_point_amount(int(effect.get("amount", 0)))
		var id: String = str(effect.get("relic_id", ""))
		if id == "reinforced_shield":
			amount += value
		else:
			Retaliate.gain(state, {"amount": value}, Data._relic_effect_source_name(effect))
		payment[id] = true
	if not payment.is_empty():
		state["pending_card_payment"] = payment
	var player: Dictionary = engine._normalized_player(state.get("player", {}))
	player["block"] = int(player.get("block", 0)) + amount
	state["player"] = player
	return amount

static func moved_damage(state: Dictionary, action: Dictionary, effect: Dictionary) -> int:
	var types: Array = action.get("_card_action_types", []) as Array
	var matches: bool = false
	for type: String in effect.get("requires_any_action_types", []):
		matches = matches or types.has(type)
	return Data.fixed_point_amount(mini(Tempo.tiles_moved(state) * int(effect.get("amount", 0)), int(effect.get("max", 0)))) if matches else 0

## Pay before conduction plans are built: a tile spent by Flint cannot also
## bridge a Lightning network. Target-dependent Chain was read at attack start.
static func consume_melee_target(engine: RefCounted, state: Dictionary, action: Dictionary, tile: Vector2i, player_attack: bool) -> Dictionary:
	if not player_attack or str(action.get("type", "")) != "melee":
		return {}
	var index: int = engine._enemy_index_at_tile(state, tile)
	if index < 0 or not engine.is_enemy_visible_to_player(state, state["enemies"][index]):
		return {}
	var enemy: Dictionary = engine._normalized_enemy(state["enemies"][index])
	var surface: String = Surface.element_at(state, tile)
	if surface.is_empty():
		for occupied: Vector2i in Surface.footprint_tiles(enemy):
			surface = Surface.element_at(state, occupied)
			if not surface.is_empty():
				tile = occupied
				break
	if surface.is_empty():
		return {}
	for effect: Dictionary in engine._relic_effects(state):
		if str(effect.get("type", "")) != "melee_consume_elemental_damage":
			continue
		var amount: int = Data.fixed_point_amount(int(effect.get("amount", 0)))
		var source: Dictionary = preload("res://scripts/surface_expend_rules.gd").relic_source(state.get("damage_context", {}), effect)
		Surface.remove(state, tile, "elemental", "consume", source)
		var tiles: Array[Vector2i]
		tiles.append(tile)
		Surface.record_event(state, {"kind": "attack_consumed_surface", "surface": surface, "tiles": tiles, "bonus_damage": amount, "source": engine._surface_source(state, action)})
		return {"enemy_id": enemy["id"], "amount": amount}
	return {}

static func before_melee_hit(_state: Dictionary, action: Dictionary, hit: Dictionary, fuel: Dictionary) -> Dictionary:
	if fuel.is_empty() or str(hit.get("kind_trace", "")) != "actor" or hit.get("id") != fuel["enemy_id"]:
		return action
	var result: Dictionary = action.duplicate(true)
	result["damage"] = int(result.get("damage", 0)) + int(fuel["amount"])
	return result

static func blocked_attack(engine: RefCounted, state: Dictionary, attacker_id: int, health_loss: int, block_loss: int) -> Dictionary:
	if health_loss > 0 or block_loss < 1:
		return state
	var index: int = engine._enemy_index_for_id(state, attacker_id)
	if index < 0:
		return state
	for effect: Dictionary in engine._relic_effects(state):
		if str(effect.get("type", "")) == "fully_blocked_attack_status":
			var rider: Dictionary = {"type": "relic"}
			rider[str(effect.get("status", ""))] = Data.fixed_point_amount(int(effect.get("amount", 0)))
			state = engine._apply_action_keywords_to_enemy(state, index, rider, state["player"]["pos"])
	return state
