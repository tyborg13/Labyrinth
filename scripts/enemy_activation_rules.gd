extends RefCounted
## Shared activation gates for resolution and announced on_intent projections.
const ShockRules = preload("res://scripts/shock_rules.gd")
static var _bound_beat_memo := preload("res://scripts/combat_preview_memo.gd").new()

static func action_allowed(engine: RefCounted, state: Dictionary, action: Dictionary, restrictions: Dictionary) -> bool:
	if bool(restrictions.get("skip_all", false)): return false
	if bool(restrictions.get("shocked", false)) and ShockRules.is_attack(action, state): return false
	# Snuff's move is suppressed by its own resolver; an adjacent rooted Shade still snuffs.
	return not (bool(restrictions.get("immobilized", false)) and engine._enemy_action_is_movement(action) and not engine.SnuffRules.handles(action))

static func empty_intent_allowed(engine: RefCounted, state: Dictionary, restrictions: Dictionary) -> bool:
	return action_allowed(engine, state, {}, restrictions)

static func forecast(engine: RefCounted, state: Dictionary, index: int) -> Dictionary:
	# Use the complete start-of-turn preparation on a private board, including
	# conditional Block clearing before ground contact and status consumption.
	var prepared: Dictionary = engine._resolve_enemy_start_of_turn(state.duplicate(true), index)
	var trial: Dictionary = prepared["state"]
	var enemy: Dictionary = trial["enemies"][index]
	var intent: Dictionary = engine.WarbandRules.current_intent(trial, enemy, engine._surface_pay_enemy_fuel(trial, enemy, enemy.get("intent", {})))
	var available: bool = false
	var actions: Array = intent.get("actions", [])
	if not intent.is_empty() and actions.is_empty(): available = empty_intent_allowed(engine, trial, prepared)
	for action: Dictionary in actions:
		if action_allowed(engine, trial, action, prepared) and engine.enemy_action_can_resolve(trial, action): available = true
	var intent_id: String = str(intent.get("id", ""))
	if bool(prepared.get("shocked", false)) and ShockRules.intent_beat_is_attack(trial, int(enemy["id"]), intent_id): available = false
	return {"intent": intent_id, "available": available}

static func bound_beat_available(engine: RefCounted, state: Dictionary, instance: Dictionary) -> bool:
	var source: Dictionary = instance.get("source", {})
	var cadence: Dictionary = instance.get("cadence", {})
	if source.get("kind") != "enemy" or cadence.get("anchor") != "on_intent": return false
	var index: int = engine._enemy_index_for_id(state, int(source.get("id", -1)))
	if index < 0: return false
	var trigger: String = str(cadence.get("intent", ""))
	var owner: Dictionary = state["enemies"][index]
	if trigger.is_empty() or str(owner.get("intent", {}).get("id", "")) != trigger: return false
	# Outline and HUD rows query the same activation. Sight affects the outline's
	# geometry, but not whether the source can resolve its triggering record.
	var inputs: Array = engine.BattlefieldRules.forecast_inputs(engine, state)
	inputs.append(index)
	var activation: Dictionary = _bound_beat_memo.resolve_repeated(inputs, func() -> Dictionary:
		return forecast(engine, state, index))
	return bool(activation["available"]) and activation["intent"] == trigger
