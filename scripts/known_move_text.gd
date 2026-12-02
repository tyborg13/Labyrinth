extends RefCounted

# Shared description of a Known Move. Live callers supply a resolved intent.
# The Grimoire supplies the catalog intent and its authored follow-up.
const ActionIcons = preload("res://scripts/action_icon_library.gd")
const BossAreas = preload("res://scripts/boss_area_rules.gd")
const CapacitorView = preload("res://scripts/enemy_mechanics/capacitor_view.gd")
const Data = preload("res://scripts/game_data.gd")
const Icefall = preload("res://scripts/enemy_mechanics/icefall_view.gd")
const PatternText = preload("res://scripts/pattern_text.gd")

static func base_intent(intent: Dictionary, intents: Array) -> Dictionary:
	var follow_up: String = str(intent.get("next_intent", ""))
	if follow_up.is_empty(): return intent
	var result: Dictionary = intent.duplicate(true)
	for next_intent: Dictionary in intents:
		if next_intent["id"] != follow_up: continue
		for action: Dictionary in result["actions"]:
			match str(action.get("type", "")):
				"lob_mark":
					var landing: Dictionary = next_intent["actions"][0]
					for field: String in ["center_damage", "arm_damage", "surface"]:
						action[field] = landing[field]
				"icefall_mark":
					action["impact_damage"] = next_intent["actions"][0]["damage"]
		break
	return result

static func display_icon(intent: Dictionary, own_rows: Array, known_icon: Callable = Callable()) -> String:
	if CapacitorView.Rules.handles_intent(intent) and not own_rows.is_empty():
		return str(own_rows[0][0]["icon"])
	return known_icon.call(intent) if known_icon.is_valid() else icon_key(intent, ActionIcons.action_icon_key)

static func summary(intent: Dictionary, own_rows: Array, shown_icon: String = "") -> String:
	var authored: Variant = intent.get("known_summary")
	if not own_rows.is_empty() and not (own_rows[0] as Array).is_empty():
		authored = own_rows[0][0].get("known_move_summary", authored)
	if authored is String:
		return _authored_summary(authored, own_rows)
	var actions: Array = intent.get("actions", []) as Array
	for action: Dictionary in actions:
		if str(action.get("type", "")) in ["lob_mark", "lob_land"]:
			return ActionIcons.lob_diagram_text(action)
	var parts := PackedStringArray()
	var damage_parts: Dictionary = {}
	var diagram_parts: Dictionary = {}
	for row: Array in own_rows:
		_append_summary_row(parts, row, damage_parts, diagram_parts)
	for diagram_index: int in diagram_parts:
		var damage_index: int = damage_parts.get(diagram_parts[diagram_index], -1)
		if damage_index < 0: continue
		parts[damage_index] += " " + parts[diagram_index]
		parts[diagram_index] = ""
	if not shown_icon.is_empty():
		# The catalog shows a single move icon beside its generated summary.
		# Only drop a standalone part whose own icon is already in that socket.
		var title: String = str(intent.get("name", ""))
		for row: Array in own_rows:
			for token: Dictionary in row:
				if token.get("icon") != shown_icon or not ActionIcons.move_title_replaces_token_word(title, token): continue
				var word: String = ActionIcons.token_value_text(token).strip_edges()
				if parts.has(word) and ActionIcons.plain_text_for_tokens([token], true).strip_edges() == word:
					parts.erase(word)
					return PatternText.join_summary_parts(" · ".join(parts))
	return ("Recovers." if actions.is_empty() else "Special action") if parts.is_empty() else PatternText.join_summary_parts(" · ".join(parts))

static func _authored_summary(text: String, own_rows: Array) -> String:
	for row: Array in own_rows:
		for token: Dictionary in row:
			var icon: String = str(token.get("icon", ""))
			if icon == "marked" and token.has("tooltip_amount"):
				var cap: String = ActionIcons.plain_text_for_tokens([token])
				var old_label: String = ActionIcons.label(icon)
				text = text.replace("%s %d" % [old_label, int(token["tooltip_amount"])], cap)
			elif icon == "eclipse":
				text = text.replace("Eclipse X", ActionIcons.plain_text_for_tokens([token]))
	return PatternText.join_summary_parts(text)

static func _append_summary_row(parts: PackedStringArray, row: Array, damage_parts: Dictionary, diagram_parts: Dictionary) -> void:
	var previous: Dictionary = {}
	for token: Dictionary in row:
		var action_index: int = int(token.get("known_move_action_index", -1))
		for raw: String in ActionIcons.plain_text_for_tokens([token], true).split("·", false):
			var part: String = raw.strip_edges()
			if part.is_empty(): continue
			if token.has("diagram_markup") and PatternText.strip(part).strip_edges().is_empty():
				if action_index >= 0: diagram_parts[parts.size()] = action_index
				parts.append(part)
				continue
			if previous.is_empty():
				parts.append(part)
			elif previous.get("icon") == "summon_minions" and token.get("kind") == "text":
				parts[-1] = part if part.begins_with("Summon ") else parts[-1] + " " + part
			elif parts[-1].ends_with(":"):
				var ground: Dictionary = previous.get("surface_condition", {})
				if not ground.is_empty() and bool(ground.get("present", true)) and token.get("tone") == "condition":
					parts[-1] = "On %s: also %s" % [ActionIcons.label(previous["icon"]), part]
				else:
					parts[-1] += " " + part
			else:
				parts.append(part)
			if action_index >= 0 and token.get("field") == "damage":
				damage_parts[action_index] = parts.size() - 1
			previous = token
		var detail: String = str(token.get("known_move_detail", "")).strip_edges()
		if not detail.is_empty():
			parts.append(detail)

static func rows(intent: Dictionary, source: Dictionary, state: Dictionary = {}, use_base_values: bool = false) -> Array:
	var enemy_type: String = str(source.get("type", source.get("id", "")))
	var copy: Dictionary = _intent_copy(enemy_type, str(intent.get("id", "")), source)
	intent = _presentation_intent(enemy_type, intent, copy)
	var result: Array = CapacitorView.rows(intent)
	if result.is_empty():
		var actions: Array = (intent.get("actions", []) as Array).map(func(action: Variant) -> Variant:
			return Icefall.presentation_action(state, source, action) if action is Dictionary and not use_base_values else action)
		result = ActionIcons.rows_for_actions(actions, actions.map(func(_action: Variant) -> Dictionary: return {"actor_kind": "enemy"}), {}, true)
	if copy.has("known_summary") and not result.is_empty() and not (result[0] as Array).is_empty():
		# The summary and token rows describe the same move, including live numbers.
		result[0][0]["known_move_summary"] = copy["known_summary"]
	return result

static func presentation_intent(enemy_type: String, intent: Dictionary) -> Dictionary:
	return _presentation_intent(enemy_type, intent, _intent_copy(enemy_type, str(intent.get("id", ""))))

static func has_rule_help(source: Dictionary, intent: Dictionary) -> bool:
	var enemy_type: String = str(source.get("type", source.get("id", "")))
	return not str(_intent_copy(enemy_type, str(intent.get("id", "")), source).get("rule_help", "")).is_empty()

static func _intent_copy(enemy_type: String, intent_id: String, source: Dictionary = {}) -> Dictionary:
	# Catalog callers can also supply the definition directly. For live units,
	# look up the current catalog by type before looking at their saved intent.
	var enemy: Dictionary = Data.enemies().get(enemy_type, source)
	var copy: Dictionary = enemy.get("intent_presentation", {}).get(intent_id, {})
	if copy.has("known_summary"):
		return copy
	for current: Dictionary in enemy.get("intents", []):
		if current.get("id") == intent_id and current.has("known_summary"):
			return {"known_summary": current["known_summary"], "rule_help": copy.get("rule_help", "")}
	return copy

static func _presentation_intent(enemy_type: String, intent: Dictionary, copy: Dictionary) -> Dictionary:
	intent = BossAreas.presentation_intent(enemy_type, intent)
	var help: String = str(copy.get("rule_help", ""))
	if help.is_empty(): return intent
	var result: Dictionary = intent.duplicate(true)
	for action: Dictionary in result.get("actions", []):
		if action.get("committed_shape", action.get("guardian_shape", "")) == "ring":
			action["rule_help"] = help
			break
	return result

static func icon_key(intent: Dictionary, action_icon: Callable) -> String:
	if (intent.get("actions", []) as Array).is_empty(): return "time"
	var best_key: String = "melee"
	var best_priority: int = 1000
	for action_var: Variant in intent.get("actions", []):
		if typeof(action_var) != TYPE_DICTIONARY:
			continue
		var action: Dictionary = action_var as Dictionary
		var action_type: String = str(action.get("type", ""))
		var candidate: String = action_icon.call(action)
		var priority: int = 100
		match action_type:
			"melee", "aoe":
				priority = 0
			"ranged", "lightning_strikes":
				priority = 1
			"push", "pull":
				priority = 2
			"block", "guard_ally":
				priority = 3
			"stoneskin":
				priority = 3
			"heal", "heal_self", "heal_ally":
				priority = 4
			"summon_minions":
				priority = 5
			"raise_terrain", "terrain_burst":
				priority = 2
			"cinder_marks", "detonate_cinders":
				priority = 2
			"gale_force":
				priority = 1
			"frost_armor":
				priority = 2
			"umbra_eclipse":
				priority = 1
			"move", "move_toward":
				priority = 20
			"move_away":
				priority = 20
			"blink":
				priority = 20
			_:
				priority = 10
		if candidate.is_empty():
			candidate = fallback_action_icon_key(action)
		if not candidate.is_empty() and priority < best_priority:
			best_key = candidate
			best_priority = priority
	return best_key

static func fallback_action_icon_key(action: Dictionary) -> String:
	for token_var: Variant in ActionIcons.tokens_for_action(action):
		if typeof(token_var) != TYPE_DICTIONARY:
			continue
		var token: Dictionary = token_var as Dictionary
		if str(token.get("kind", "")) == "surface_condition":
			continue
		return str(token.get("icon", ""))
	return ""
