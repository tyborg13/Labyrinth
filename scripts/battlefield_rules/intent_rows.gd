extends RefCounted
## Read live dials in combat; the pre-battle catalog has no installed instance yet.
const EnemyActivation = preload("res://scripts/enemy_activation_rules.gd")
const Rules = preload("res://scripts/battlefield_rules/dispatcher.gd")
const Icons = preload("res://scripts/action_icon_library.gd")

static var _forecast_engine: RefCounted

static func instance_for(state: Dictionary, unit: Dictionary, intent: Dictionary, catalog: bool = false, engine: RefCounted = null) -> Dictionary:
	var instance: Dictionary = Rules.active(state)
	if instance.is_empty():
		if not catalog and not state.is_empty(): return {}
		instance = Rules.instance_for(str(unit.get("type", unit.get("id", ""))))
	elif int(instance.get("source", {}).get("id", -1)) != int(unit.get("id", -2)):
		return {}
	var cadence: Dictionary = instance.get("cadence", {})
	if str(cadence.get("anchor", "")) != "on_intent" or str(cadence.get("intent", "")) != str(intent.get("id", "")): return {}
	if not catalog and not state.is_empty():
		if engine == null:
			if _forecast_engine == null: _forecast_engine = load("res://scripts/combat_engine.gd").new()
			engine = _forecast_engine
		if not EnemyActivation.bound_beat_available(engine, state, instance): return {}
	return instance

static func tokens(state: Dictionary, unit: Dictionary, intent: Dictionary, catalog: bool = false, engine: RefCounted = null) -> Array:
	var instance: Dictionary = instance_for(state, unit, intent, catalog, engine)
	if str(instance.get("rule", "")) != "lightning_storm": return []
	# The installed instance owns effective dials, including the half-health merge.
	var dials: Dictionary = instance["dials"]
	var sentence: String = str(instance["sentence"])
	var rule: Dictionary = Icons.token_for(str(instance["rule"]), null, "neutral", sentence)
	rule["tooltip_amount"] = int(dials["damage"])
	var row: Array = [rule]
	row.append(Icons.token_for("marked", int(dials["damage"]), "neutral", sentence))
	row.append(Icons.text_token("each Electrified tile"))
	return row
