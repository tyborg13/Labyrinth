extends RefCounted

# Formats the concrete transaction, grouped by authored effect. This helper
# owns no RNG or state; EventRules supplies the same resolution as commitment.
const Data = preload("res://scripts/game_data.gd")

static func lines(effects: Array, groups: Array, plain: Array[String], available: bool) -> Array[Dictionary]:
	var result: Array[Dictionary]
	for index: int in range(effects.size()):
		var effect: Dictionary = effects[index]
		var type: String = str(effect["type"])
		var outcomes: Array = groups[index]
		var ids: Array[String]
		var names: Array[String]
		var kind: String = type if type in ["relic", "card", "card_choice", "equipment", "item", "omen", "reforge", "lose_item", "defiance"] else "transform" if type == "transform_magic" else "plain"
		var text: String = _resolved_amount(type, plain[index], outcomes[0]) if available and not outcomes.is_empty() else plain[index]
		var controller_text: String = ""
		var replacements: int = 0
		for outcome: Dictionary in outcomes:
			if outcome.has("id"): ids.append(str(outcome["id"]))
			elif outcome.has("cards"):
				for id: String in outcome["cards"]: ids.append(id)
			elif outcome.has("from"):
				if kind == "transform" and not outcome.has("to"): continue
				ids.append(str(outcome["from"]))
				if outcome.has("to"):
					ids.append(str(outcome["to"]))
					replacements += 1
		for id: String in ids: names.append(_name(type, id))
		var substitution: bool = not outcomes.is_empty() and outcomes[0].has("substitution_for")
		if substitution:
			kind = "plain"
			text = "Gain %d Embers." % int(outcomes[0]["amount"])
		elif kind in ["relic", "equipment", "card", "item"]:
			text = "Gain %s." % " and ".join(names) if not names.is_empty() else "Gain nothing."
		elif kind == "card_choice":
			text = "Choose 1: %s." % _alternatives(names) if not names.is_empty() else "Gain nothing."
		elif kind == "lose_item":
			text = "Lose %s." % names[0] if not names.is_empty() else "Lose an item."
		elif kind == "reforge":
			text = "Your %s becomes %s." % [names[0], names[1]] if names.size() == 2 else "Reforge your gear."
		elif kind == "defiance":
			ids.append("defiance")
		elif kind == "transform":
			if replacements == 1: text = "%s becomes %s." % [names[0], names[1]]
			elif replacements > 1:
				text = "%d spells change: hover to see." % replacements
				controller_text = "%d spells change: focus to see." % replacements
			else: text = "Transform a spell." if outcomes.is_empty() else "Nothing changes."
		var line: Dictionary = {"text": text, "kind": kind, "ids": ids}
		if available and kind == "plain" and not outcomes.is_empty():
			var resource: String = _plate_resource("embers" if substitution and type == "reforge" else type)
			if not resource.is_empty():
				line["resource"] = resource
				line["amount"] = outcomes[0]["amount"]
		if not controller_text.is_empty(): line["controller_text"] = controller_text
		result.append(line)
	return result

static func _plate_resource(type: String) -> String:
	if type == "embers": return "ember"
	if type in ["hp", "heal", "heal_percent", "max_hp"]: return "health"
	return ""

static func _resolved_amount(type: String, authored_text: String, outcome: Dictionary) -> String:
	var amount: int = int(outcome.get("amount", 0))
	match type:
		"hp":
			return "Lose %d @icon(health)." % -amount if authored_text.begins_with("Lose ") else "Heal %d @icon(health)." % amount
		"heal", "heal_percent":
			return "Heal %d @icon(health)." % amount
		"max_hp":
			return "%s%d max @icon(health)." % [authored_text.left(1), absi(amount)]
		"embers":
			return "Pay %d Embers." % -amount if authored_text.begins_with("Pay ") else "Gain %d Embers." % amount
	return authored_text

static func display_rows(lines: Array) -> Array[Dictionary]:
	var rows: Array[Dictionary]
	for line: Dictionary in lines:
		var kind: String = line["kind"]
		var ids: Array = line["ids"]
		if kind == "item" and ids.size() > 1:
			for id: String in ids:
				rows.append({"kind": kind, "ids": [id], "text": "Gain %s." % _name(kind, id)})
		elif kind == "transform" and ids.size() > 2 and ids.size() % 2 == 0 and line.has("controller_text"):
			for index: int in range(0, ids.size(), 2):
				var before: String = ids[index]
				var after: String = ids[index + 1]
				rows.append({"kind": kind, "ids": [before, after], "text": "%s becomes %s." % [_name(kind, before), _name(kind, after)]})
		else:
			rows.append(line)
	return rows

static func _name(type: String, id: String) -> String:
	var definition: Dictionary = Data.relic_def(id) if type == "relic" else Data.equipment_def(id) if type in ["equipment", "reforge"] else Data.omen_def(id) if type == "omen" else Data.card_def(id)
	return str(definition.get("name", id))

static func _alternatives(names: Array[String]) -> String:
	if names.size() < 2: return "" if names.is_empty() else names[0]
	return "%s or %s" % [", ".join(names.slice(0, names.size() - 1)), names.back()]
