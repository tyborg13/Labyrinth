extends RefCounted
## Shock classifies an action's own payload. Contact reactions, surfaces that
## trigger later by themselves, and buffs to a future attack keep their rules.

const Fuel = preload("res://scripts/battlefield_rules/fuel.gd")
const Data = preload("res://scripts/game_data.gd")
const THORNWALL_RISE: Dictionary = {"type": "upheaval_mark"}
const METEORFALL: Dictionary = {"type": "meteor_marks"}

const ATTACK_TYPES: Array = [
	"push", "pull", "force_area",
	"detonate", "burst_terrain", "discharge", "terrain_burst", "detonate_cinders",
	"gale_force", "lightning_strikes", "chain_discharge", "icefall_land", "erupt", "lob_land",
	"meteor_marks", "cinder_marks", "icefall_mark", "burrow", "lob_mark", "upheaval_mark", "call_wind",
	"lightning_storm", "shadowstep",
]

static func is_attack(action: Dictionary, _state: Dictionary) -> bool:
	var kind: String = str(action.get("type", ""))
	if kind in ATTACK_TYPES: return true
	match kind:
		"melee", "ranged", "aoe":
			return not bool(action.get("status_only", false))
		"swap":
			var allowed: Array = action.get("targets", ["enemy", "illusion"])
			if not allowed.has("enemy"): return false
			return bool(action.get("_shock_target_is_enemy", not allowed.has("illusion")))
		"all_enemies", "convert_surface":
			var bonus: Dictionary = action.get("surface_bonus", {})
			return int(action.get("damage", 0)) > 0 or (str(bonus.get("subject", "")) == "target" and int(bonus.get("damage", 0)) > 0)
		"destroy_illusion", "umbra_eclipse", "frostbite":
			return int(action.get("damage", 0)) > 0
		"consume_surface":
			for reward: Dictionary in action.get("rewards", []):
				if str(reward.get("type", "")) in ["surface_pulse", "cross_damage"]: return true
	return false

static func is_shocked(owner: Dictionary) -> bool:
	# Projections can read a saved actor before the resolver normalizes it.
	return int(owner.get("shock", 0)) > 0 and not Data.enemy_status_immunities(str(owner.get("type", ""))).has("shock")

static func has_activation_status(owner: Dictionary) -> bool:
	return is_shocked(owner) or int(owner.get("freeze", 0)) > 0 or int(owner.get("petrify", 0)) > 0

## Shared by activation and the board's next-activation warnings.
static func landing_allowed(owner: Dictionary, action: Dictionary, state: Dictionary) -> bool:
	if int(owner.get("freeze", 0)) > 0 or int(owner.get("petrify", 0)) > 0: return false
	return not is_shocked(owner) or not is_attack(action, state)

static func hero_landing_allowed(state: Dictionary) -> bool:
	var hero: Dictionary = state.get("player", {})
	return not has_activation_status(hero) or landing_allowed(hero, METEORFALL, state)

static func pending_wall_fuel_ready(state: Dictionary, owner: Dictionary) -> bool:
	var pending: Dictionary = owner.get("upheaval_pending", {})
	return not pending.is_empty() and Fuel.eligible(state, pending.get("marks_source", {}))

static func pending_wall_due(state: Dictionary, owner: Dictionary) -> bool:
	return pending_wall_fuel_ready(state, owner) and (not has_activation_status(owner) or landing_allowed(owner, THORNWALL_RISE, state))

static func warning_actions(owner: Dictionary, intent: Dictionary, state: Dictionary) -> Array:
	var actions: Array = intent.get("actions", [])
	if actions.is_empty() or not has_activation_status(owner): return actions
	return actions.filter(func(action: Dictionary) -> bool: return landing_allowed(owner, action, state))

static func beat_action(instance: Dictionary) -> Dictionary:
	return {"type": instance.get("rule", ""), "damage": instance.get("dials", {}).get("damage", 0)}

static func support_intent(intent: Dictionary, state: Dictionary) -> Dictionary:
	var filtered: Dictionary = intent.duplicate()
	var actions: Array
	for action: Dictionary in intent.get("actions", []):
		if not is_attack(action, state): actions.append(action)
	filtered["actions"] = actions
	return filtered

## On-intent rule beats are part of that intent. Room beats and independent
## cadence beats keep running after a Shocked activation.
static func intent_beat_is_attack(state: Dictionary, enemy_id: int, intent_id: String) -> bool:
	var instance: Dictionary = state.get("battlefield_rule", {})
	var cadence: Dictionary = instance.get("cadence", {})
	if str(cadence.get("anchor", "")) != "on_intent" or str(cadence.get("intent", "")) != intent_id: return false
	var source: Dictionary = instance.get("source", {})
	if str(source.get("kind", "")) != "enemy" or int(source.get("id", -1)) != enemy_id: return false
	return is_attack(beat_action(instance), state)
