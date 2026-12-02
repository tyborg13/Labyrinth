extends RefCounted

const Skills = preload("res://scripts/skill_tree_library.gd")
const Ground = preload("res://scripts/board_surface_rules.gd")
const Data = preload("res://scripts/game_data.gd")
const ShockRules = preload("res://scripts/shock_rules.gd")
const INVALID := Vector2i(-1, -1)
const CLOCKWISE: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const EVENT := "skill_triggered"
const ECHO_ORIGIN := "_echo_skill_origin"
const NO_ECHO := -1
const THUNDERHEAD_ATTACK := {"type": "lightning_storm"}
const STORMWALL_ATTACK := {"type": "push"}
# A Blink onto an Illusion with Glassway Compass returns that Illusion to the
# origin before Afterimage resolves. Keep the existing one-Illusion tile rule.
const TODO_DESIGN_AFTERIMAGE_OCCUPIED_ORIGIN: bool = true

static func learned(state: Dictionary, id: String) -> bool:
	return int((state.get("skill_ranks", {}) as Dictionary).get(id, 0)) > 0

# Resolver-local Illusion ID. A reaction can replace damage_context without
# changing skill ownership or the existing analytics and relic credit.
static func set_echo_origin(state: Dictionary, id: int) -> void:
	if id == NO_ECHO:
		state.erase(ECHO_ORIGIN)
	else:
		state[ECHO_ORIGIN] = id

static func has_turn_start(state: Dictionary) -> bool:
	return learned(state, "thunderhead") or learned(state, "stormwall")

static func attach_receipts(before: Dictionary, after: Dictionary, step: Dictionary) -> void:
	var revision: int = int(after.get("skill_event_revision", 0))
	if revision <= int(before.get("skill_event_revision", 0)):
		return
	step["skill_event_revision"] = revision
	step["skill_events_after"] = (after["skill_events"] as Array).duplicate()

static func trigger(state: Dictionary, id: String) -> void:
	var revision: int = int(state.get("skill_event_revision", 0)) + 1
	var event: Dictionary = {"skill_id": id, "revision": revision, "turn": int(state.get("turn", 1)), "activation": "triggered"}
	var events: Array = state.get("skill_events", [])
	events.append(event)
	state["skill_events"] = events
	state["skill_event_revision"] = revision
	if not state.has("ranked_skill_first_revision"):
		state["ranked_skill_first_revision"] = revision
	Ground.record_event(state, {"kind": EVENT, "skill_id": id, "revision": revision, "tile": state["player"]["pos"]})

static func _source(id: String) -> Dictionary:
	return {"actor_kind": "player", "actor_id": -1, "player_card": false, "source_kind": "skill", "causal_owner": "player", "skill_id": id}

static func _first_this_turn(state: Dictionary, id: String) -> bool:
	var flags: Dictionary = state.get("turn_flags", {})
	var key: String = "skill_" + id
	if bool(flags.get(key, false)):
		return false
	flags[key] = true
	state["turn_flags"] = flags
	return true

static func _spread(state: Dictionary, id: String, enemy: Dictionary) -> void:
	trigger(state, id)
	var source: Dictionary = _source(id)
	source["spread"] = true
	var ground: String = str(Skills.effect(id)["ground"])
	var footprint: Array[Vector2i] = Ground.footprint_tiles(enemy)
	var placed: Dictionary = {}
	for tile: Vector2i in footprint:
		for direction: Vector2i in CLOCKWISE:
			var adjacent: Vector2i = tile + direction
			if adjacent != state["player"]["pos"] and not footprint.has(adjacent) and not placed.has(adjacent):
				placed[adjacent] = true
				Ground.place(state, adjacent, ground, source)

# Both Collision implementations classify their original mover context here.
static func player_force(context: Dictionary) -> bool:
	return (
		str(context.get("actor_kind", "")) == "player"
		and str(context.get("source_kind", "")) not in ["trap", "surface_fire"]
		and str(context.get("causal_source_kind", "")) != "trap"
	)

static func collision_damage_bonus(engine: RefCounted, state: Dictionary, lost: int, owned: bool) -> int:
	return Data.fixed_point_amount(engine.skill_effect_value(state, "collision_damage_per_tile_bonus")) * lost if owned else 0

static func player_hit(source: Dictionary) -> bool:
	var kind: String = str(source.get("source_kind", ""))
	if kind in ["force_collision", "illusion_force_shatter"]:
		return bool(source.get("player_force", false))
	return player_force(source) and (bool(source.get("player_card", false)) or kind in ["retaliate", "skill"])

static func on_ice_hit(state: Dictionary, enemy: Dictionary, amount: int) -> bool:
	if amount <= 0 or state.has(ECHO_ORIGIN) or not learned(state, "creeping_frost"):
		return false
	return player_hit(state.get("damage_context", {})) and Ground.unit_on(state, enemy, "ice")

static func after_ice_hit(state: Dictionary, enemy: Dictionary) -> void:
	_spread(state, "creeping_frost", enemy)

static func death_in_light(engine: RefCounted, state: Dictionary, enemy: Dictionary) -> bool:
	if not learned(state, "dawn"):
		return false
	for tile: Vector2i in Ground.footprint_tiles(enemy):
		if engine._light_source_covers_tile(state, tile):
			return true
	return false

static func enemy_death(engine: RefCounted, state: Dictionary, death: Dictionary) -> Dictionary:
	var enemy: Dictionary = death["enemy"]
	if bool(death.get("on_fire", false)) and learned(state, "firestorm"):
		_spread(state, "firestorm", enemy)
	if bool(death.get("in_light", false)) and _first_this_turn(state, "dawn"):
		trigger(state, "dawn")
		state = engine._draw_cards_in_place(state, int(Skills.effect("dawn")["draw"]), true)
	return state

static func blink(engine: RefCounted, state: Dictionary, origin: Vector2i) -> Dictionary:
	if not learned(state, "afterimage") or not _first_this_turn(state, "afterimage"):
		return state
	trigger(state, "afterimage")
	if TODO_DESIGN_AFTERIMAGE_OCCUPIED_ORIGIN:
		for illusion: Dictionary in engine._live_illusions(state):
			if illusion["pos"] == origin:
				return state
	return engine._create_illusion(state, origin, Data.fixed_point_amount(int(Skills.effect("afterimage")["illusion_health"])), {}, true)

static func ice_entry(engine: RefCounted, state: Dictionary, id: int) -> Dictionary:
	if not learned(state, "deep_winter"):
		return state
	var index: int = engine._enemy_index_for_id(state, id)
	if index < 0 or int(state["enemies"][index].get("hp", 0)) <= 0 or engine._enemy_is_immune_to_status(state["enemies"][index], "immobilize"):
		return state
	trigger(state, "deep_winter")
	return engine._apply_action_keywords_to_enemy(state, index, {"immobilize": true}, INVALID, false)

static func living_rock(state: Dictionary) -> int:
	if state.has(ECHO_ORIGIN) or not learned(state, "living_rock") or int(state.get("player", {}).get("stoneskin", 0)) <= 0:
		return 0
	return int(Skills.effect("living_rock")["retaliate"])

static func add_collision_stagger(engine: RefCounted, state: Dictionary, event: Dictionary, owned: bool) -> void:
	if not owned or not learned(state, "off_balance"):
		return
	var kind: String = str(event["actor_kind"])
	var id: int = int(event["id"])
	var blockers: Array = event["blockers"]
	var targets: Dictionary = {}
	if kind == "enemy":
		targets[id] = true
	for blocker: Dictionary in blockers:
		if str(blocker["kind"]) == "enemy":
			targets[int(blocker["id"])] = true
	var delays: Dictionary = {}
	for enemy_id: int in targets:
		var actual: int = engine._apply_stagger_to_enemy(state, enemy_id, int(Skills.effect("off_balance")["stagger"]))
		if actual > 0:
			delays[engine._surface_actor_key("enemy", enemy_id)] = actual
	if not targets.is_empty():
		trigger(state, "off_balance")
	if not delays.is_empty():
		event["stagger_delays"] = delays

static func outcrop_destroyed(engine: RefCounted, state: Dictionary, terrain: Dictionary) -> Dictionary:
	if not bool(terrain.get("raised_by_player", false)) or not learned(state, "rockfall"):
		return state
	var adjacent: Array[Vector2i]
	var origin: Vector2i = terrain["pos"]
	for direction: Vector2i in CLOCKWISE:
		adjacent.append(origin + direction)
	var targets: Array[int]
	for index: int in engine._enemy_indices_in_tiles(state, adjacent):
		targets.append(int(state["enemies"][index]["id"]))
	trigger(state, "rockfall")
	return _damage(engine, state, "rockfall", targets)

static func relay_ground(state: Dictionary, tile: Vector2i, grounds: Array) -> bool:
	for ground: String in grounds:
		if Ground.has_surface(state, tile, ground):
			return true
	return false

static func _damage(engine: RefCounted, state: Dictionary, id: String, targets: Array[int]) -> Dictionary:
	var previous: Dictionary = state.get("damage_context", {})
	state["damage_context"] = _source(id)
	var damage: int = Data.fixed_point_amount(int(Skills.effect(id)["damage"]))
	for enemy_id: int in targets:
		var index: int = engine._enemy_index_for_id(state, enemy_id)
		if index >= 0 and int(state["enemies"][index].get("hp", 0)) > 0:
			state = engine._damage_enemy_hit(state, index, damage)
	state["damage_context"] = previous
	return state

static func _turn_start_attack_allowed(state: Dictionary, action: Dictionary) -> bool:
	var hero: Dictionary = state["player"]
	var restrictions: Dictionary = state.get("player_turn_restrictions", {})
	# Surface contact and status consumption precede the skill hooks. Preserve
	# the activation restrictions even when the status's last charge expired.
	if bool(restrictions.get("frozen", false)) or bool(restrictions.get("shocked", false)):
		hero = hero.duplicate(false)
		if restrictions.get("frozen", false): hero["freeze"] = 1
		if restrictions.get("shocked", false): hero["shock"] = 1
	return ShockRules.landing_allowed(hero, action, state)

static func turn_start(engine: RefCounted, state: Dictionary, steps: Variant = null) -> Dictionary:
	if learned(state, "thunderhead") and _turn_start_attack_allowed(state, THUNDERHEAD_ATTACK):
		var targets: Array[int]
		var tiles: Array[Vector2i]
		var ground: String = str(Skills.effect("thunderhead")["ground"])
		var visible: Dictionary = engine.umbra_visible_tile_lookup(state) if steps is Array else {}
		for enemy: Dictionary in state.get("enemies", []):
			if int(enemy.get("hp", 0)) <= 0 or not Ground.unit_on(state, enemy, ground):
				continue
			targets.append(int(enemy["id"]))
			if steps is Array and engine.is_enemy_visible_to_player(state, enemy, visible):
				for tile: Vector2i in Ground.footprint_tiles(enemy):
					if Ground.has_surface(state, tile, ground) and visible.has(tile) and not tiles.has(tile):
						tiles.append(tile)
		if not targets.is_empty():
			var before: Dictionary = state.duplicate(true) if steps is Array else {}
			trigger(state, "thunderhead")
			state = _damage(engine, state, "thunderhead", targets)
			if steps is Array:
				steps.append({"kind": "skill_turn_start", "skill_id": "thunderhead", "before": before, "after": state.duplicate(true), "tiles": tiles})
	if learned(state, "stormwall") and engine.combat_outcome(state).is_empty() and _turn_start_attack_allowed(state, STORMWALL_ATTACK):
		var origin: Vector2i = state["player"]["pos"]
		var moved: Dictionary = {}
		for direction: Vector2i in CLOCKWISE:
			var index: int = engine._enemy_index_at_tile(state, origin + direction)
			if index < 0:
				continue
			var id: int = int(state["enemies"][index]["id"])
			if moved.has(id) or engine._force_actor_anchored(state, "enemy", id):
				continue
			moved[id] = true
			var before: Dictionary = state.duplicate(true) if steps is Array else {}
			if moved.size() == 1:
				trigger(state, "stormwall")
			var previous: Dictionary = state.get("damage_context", {})
			var distance: int = int(Skills.effect("stormwall")["distance"])
			var target: Vector2i = origin + direction
			var action: Dictionary = {"type": "push", "amount": distance, "force_direction": direction}
			var source: Dictionary = engine._surface_source(state, action)
			source["source_kind"] = "direct_attack"
			source["skill_id"] = "stormwall"
			state["damage_context"] = source
			var relics: Array[Dictionary] = engine._relic_effects(state)
			var before_push: Dictionary = state.duplicate(true) if not relics.is_empty() else {}
			if not before_push.is_empty():
				engine.SurfaceRelicRules.configure(state)
				state = engine.SurfaceRelicRules.before_action(engine, state, action, target)
			state = engine._resolve_board_attack(state, action, target)
			if not before_push.is_empty():
				state = engine.SurfaceRelicRules.apply_events(engine, before_push, state, action, target)
				state = engine.SurfaceVarietyRules.collect_removals(state, int(before_push.get("surface_event_sequence", 0)), relics)
			state.erase("_forced_relic_knocked")
			state["damage_context"] = previous
			if steps is Array:
				var playback_action: Dictionary = action.duplicate()
				playback_action["range"] = 1 # An adjacent target is a Range 1 Push.
				playback_action["element"] = Skills.definition("stormwall")["path"]
				playback_action["_skill_id"] = "stormwall"
				steps.append({"kind": "skill_turn_start", "skill_id": "stormwall", "before": before,
					"after": state.duplicate(true), "action": playback_action, "target": target})
	return state
