extends RefCounted
class_name EnemyIntentCompass

const Icefall = preload("res://scripts/enemy_mechanics/icefall_view.gd")
const WarbandRules = preload("res://scripts/warband_combat_rules.gd")
const ShockRules = preload("res://scripts/shock_rules.gd")
const MarkedStrike = preload("res://scripts/enemy_mechanics/marked_strike.gd")

const FAMILY_ATTACK := "attack"
const FAMILY_DEFENSE := "defense"
const FAMILY_SUPPORT := "support"

const TEXTURE_PATHS := {
	"base": "res://assets/art/ui/enemy_intent_compass/base.png",
	FAMILY_ATTACK: "res://assets/art/ui/enemy_intent_compass/melee.png",
	FAMILY_DEFENSE: "res://assets/art/ui/enemy_intent_compass/defense.png",
	FAMILY_SUPPORT: "res://assets/art/ui/enemy_intent_compass/support.png",
}

const MELEE_TYPES := ["melee", "pull"]
const RANGED_TYPES := ["ranged"]
const AREA_TYPES := [
	"chain_discharge", "icefall_mark", "icefall_land", "call_wind", "lob_mark", "lob_land",
	"burrow", "erupt", "aoe", "detonate", "cinder_marks", "detonate_cinders", "gale_force",
	"lightning_strikes", "terrain_burst", "umbra_eclipse",
]
const DEFENSE_TYPES := ["block", "frost_armor", "guard_ally", "stoneskin", "retaliate"]
const SUPPORT_TYPES := ["upheaval_mark", "gain_charge", "reset_charge", "veil_blink", "kindle", "heal_ally", "heal_self", "raise_terrain", "summon_minions", "surface", "consume_surface", "surface_relocate"]
const MOVEMENT_TYPES := ["move_away", "move_toward"]

static func descriptors_for_state(state: Dictionary, visible_enemy_ids: Array = []) -> Dictionary:
	var result: Dictionary = {}
	var command_engine: RefCounted
	if WarbandRules.active(state): command_engine = preload("res://scripts/combat_engine.gd").new()
	var filter_visibility: bool = not visible_enemy_ids.is_empty() or state.has("umbra")
	for enemy_var: Variant in state.get("enemies", []):
		if typeof(enemy_var) != TYPE_DICTIONARY:
			continue
		var enemy: Dictionary = enemy_var as Dictionary
		var enemy_id: int = int(enemy.get("id", -1))
		if enemy_id < 0 or int(enemy.get("hp", 0)) <= 0:
			continue
		if filter_visibility and not visible_enemy_ids.has(enemy_id):
			continue
		var intent: Dictionary = enemy.get("intent", {})
		if intent.is_empty():
			continue
		var descriptor: Dictionary
		if ShockRules.has_activation_status(enemy):
			var due: Array = ShockRules.warning_actions(enemy, intent, state)
			descriptor = _landing_descriptor(due)
			if descriptor.is_empty() and due.is_empty():
				var clear: Dictionary = unrestricted_unit(enemy)
				var clear_state: Dictionary = state_without_status(state, enemy) if command_engine != null or MarkedStrike.is_lob(_primary_action(intent)) else state
				descriptor = _full_descriptor(clear_state, clear, intent, command_engine)
				if not descriptor.is_empty(): descriptor["cancelled"] = true
		else:
			descriptor = _full_descriptor(state, enemy, intent, command_engine)
		if not descriptor.is_empty():
			result["enemy_%d" % enemy_id] = descriptor
	return result

static func _landing_descriptor(due: Array) -> Dictionary:
	var actions: Array = due.filter(
		func(action: Dictionary) -> bool:
			var type: String = str(action.get("type", ""))
			# Fade is movement, though its unrestricted compass is support.
			return type not in MOVEMENT_TYPES and type != "veil_blink")
	var landing: Dictionary = descriptor_for_enemy({"actions": actions})
	# Status-only payloads can share an action type with a damaging move.
	if landing.get("family") == FAMILY_ATTACK: landing["family"] = FAMILY_SUPPORT
	return landing

static func _full_descriptor(state: Dictionary, enemy: Dictionary, intent: Dictionary, command_engine: RefCounted) -> Dictionary:
	intent = preload("res://scripts/enemy_mechanics/bramble.gd").presentation_intent(state, enemy, intent)
	var primary: Dictionary = Icefall.presentation_action(state, enemy, _primary_action(intent))
	if MarkedStrike.is_lob(primary):
		var lob_engine: RefCounted = command_engine if command_engine != null else preload("res://scripts/combat_engine.gd").new()
		primary = MarkedStrike.presentation_action(lob_engine, state, enemy, primary)
	var descriptor: Dictionary = descriptor_for_enemy({"actions": [primary]})
	if command_engine != null and descriptor.get("family") == FAMILY_ATTACK:
		var threat: Dictionary = command_engine.enemy_threat_tiles(state, command_engine._enemy_index_for_id(state, int(enemy["id"])))
		var projected: Dictionary = threat.get("projected_attack_action", {})
		if not projected.is_empty():
			projected = MarkedStrike.presentation_action(command_engine, state, enemy, projected)
			descriptor = descriptor_for_enemy({"actions": [Icefall.presentation_action(state, enemy, projected)]})
	return descriptor

static func unrestricted_unit(unit: Dictionary) -> Dictionary:
	var result: Dictionary = unit.duplicate(false)
	for status: String in ["shock", "freeze", "petrify"]: result.erase(status)
	return result

static func state_without_status(state: Dictionary, unit: Dictionary) -> Dictionary:
	var enemies: Array = state.get("enemies", [])
	for index: int in range(enemies.size()):
		if enemies[index].get("id") != unit.get("id"): continue
		var view: Dictionary = state.duplicate(false)
		view["enemies"] = enemies.duplicate(false)
		# Keep the live record's full fields when the caller supplies a HUD view.
		view["enemies"][index] = unrestricted_unit(enemies[index])
		return view
	return state

static func descriptor_for_enemy(intent: Dictionary) -> Dictionary:
	var primary_action: Dictionary = _primary_action(intent)
	if primary_action.is_empty():
		return {}
	var family: String = family_for_action(primary_action)
	var action_type: String = str(primary_action.get("type", ""))
	return {
		"icon": "",
		"family": family,
		"action_type": action_type,
		"value": value_for_action(primary_action),
	}

static func family_for_action(action: Dictionary) -> String:
	var action_type: String = str(action.get("type", ""))
	if action_type in MELEE_TYPES or action_type in RANGED_TYPES or action_type in AREA_TYPES:
		return FAMILY_ATTACK
	if action_type in DEFENSE_TYPES:
		return FAMILY_DEFENSE
	if action_type in SUPPORT_TYPES:
		return FAMILY_SUPPORT
	return FAMILY_ATTACK

static func is_supported_action_type(action_type: String) -> bool:
	return action_type in MELEE_TYPES \
		or action_type in RANGED_TYPES \
		or action_type in AREA_TYPES \
		or action_type in DEFENSE_TYPES \
		or action_type in SUPPORT_TYPES \
		or action_type in MOVEMENT_TYPES

static func value_for_action(action: Dictionary) -> int:
	if str(action.get("type", "")) in ["lob_mark", "lob_land"]: return int(action["center_damage"])
	if str(action.get("type", "")) == "upheaval_mark": return int(action["health"])
	if str(action.get("type", "")) == "icefall_mark": return int(action.get("impact_damage", 5))
	if str(action.get("type", "")) == "call_wind": return int(action.get("push", 1))
	for key: String in ["damage", "amount", "count"]:
		if action.has(key):
			return maxi(0, int(action.get(key, 0)))
	return 0

static func texture_path(family: String) -> String:
	return str(TEXTURE_PATHS.get(family, TEXTURE_PATHS[FAMILY_ATTACK]))

static func _primary_action(intent: Dictionary) -> Dictionary:
	var actions: Array = intent.get("actions", []) as Array
	for families: Array in [AREA_TYPES, RANGED_TYPES, MELEE_TYPES, DEFENSE_TYPES, SUPPORT_TYPES, MOVEMENT_TYPES]:
		for action_var: Variant in actions:
			if typeof(action_var) != TYPE_DICTIONARY:
				continue
			var action: Dictionary = action_var as Dictionary
			if str(action.get("type", "")) in families:
				return action
	for action_var: Variant in actions:
		if typeof(action_var) == TYPE_DICTIONARY:
			return action_var as Dictionary
	return {}
