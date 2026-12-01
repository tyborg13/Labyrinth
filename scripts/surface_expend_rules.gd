extends RefCounted

## Shared source identity, independent of GameData to avoid its rules preload cycle.
const KEYWORD: String = "surface_consume"
const CARD_TAG: String = "_card_surface_consume"
# These effects spend ground. Movement of ground and destruction by Burst have
# separate source identities, even when the triggering card can Expend.
const EXPEND_RELIC_EFFECTS: Array[String] = [
	"melee_consume_elemental_damage", "conductive_fire", "rubble_redirect",
	"rubble_attack_origin", "collision_break_surfaces",
]

static func is_trap_source(source: Dictionary) -> bool:
	return str(source.get("source_kind", "")) == "trap" or str(source.get("causal_source_kind", "")) == "trap"

static func definition_uses_expend(definition: Dictionary) -> bool:
	for value: Variant in definition.get("actions", []):
		if value is Dictionary and _action_uses_expend(value): return true
	return false

static func _action_uses_expend(action: Dictionary) -> bool:
	# Destruction by Burst and movement or conversion of ground have their
	# own source semantics. These fields describe ground spent by the card.
	var type: String = str(action.get("type", ""))
	if type == "consume_surface" and not str(action.get("surface", "")).is_empty(): return true
	if not str(action.get("clear_surface", "")).is_empty(): return true
	if type == "force_area" and not str(action.get("consume_center", "")).is_empty(): return true
	var consume: Variant = action.get("consume")
	return consume is Dictionary and not str(consume.get("surface", "")).is_empty()

static func card_source(source: Dictionary, definition: Dictionary, action: Dictionary) -> Dictionary:
	var result: Dictionary = source.duplicate(true)
	var tagged: bool
	if action.has(CARD_TAG):
		tagged = bool(action[CARD_TAG])
	elif definition.is_empty():
		tagged = _action_uses_expend(action)
	else:
		tagged = definition_uses_expend(definition)
	if tagged: result[KEYWORD] = true
	return result

static func relic_source(source: Dictionary, effect: Dictionary) -> Dictionary:
	var result: Dictionary = source.duplicate(true)
	# Preserve the triggering card/source fields; identify the actual remover
	# additively, and override its tag even when the triggering card uses Expend.
	result["removal_relic_id"] = str(effect.get("relic_id", ""))
	result[KEYWORD] = str(effect.get("type", "")) in EXPEND_RELIC_EFFECTS
	return result
