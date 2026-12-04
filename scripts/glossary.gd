extends RefCounted

## Canonical copy only. Icon rendering stays in ActionIconLibrary, avoiding a
## preload cycle and preserving contextual token explanations and card layout.
const DATA_PATH: String = "res://data/glossary.json"
const MAX_RELIC_PANELS: int = 6
const TokenSyntax = preload("res://scripts/inline_token_syntax.gd")
const DemoBuild = preload("res://scripts/demo_build.gd")
const DemoRules = preload("res://scripts/demo_rules.gd")
# Director 2026-12-04: the demo plays Section I only (dmo-04).
const RUN_DEFINITION_ONE_SECTION: String = "One journey through one section, ending in a dragon."
const RUN_DEFINITION_MULTI_SECTION: String = "One journey through %d sections, each ending in a dragon."

static var _entries: Dictionary = {}
static var _aliases: Dictionary = {}
static var _legacy_ids: Dictionary = {}
static var _terms: Array[Dictionary]
static var _loaded: bool = false
static var _missing_definitions: Dictionary = {}
static var _amount_placeholder := RegEx.create_from_string("\\bX\\b")
static var _amount_article := RegEx.create_from_string("\\b([Aa])n? X\\b")
static var _following_amount := RegEx.create_from_string("^\\s+[+]?(\\d+)(?![\\w%]|\\.\\d)")
static var _preceding_amount := RegEx.create_from_string("(?<![\\w.-])[+]?(\\d+)\\s+$")
static var _contextual_amounts: Dictionary = {
	"vision": RegEx.create_from_string("^\\s+for\\s+(\\d+)\\s+turns?\\b"),
	"illusion": RegEx.create_from_string("^\\s+with\\s+(?:@term\\(health\\)|Health)\\s+(\\d+)\\b"),
	"stagger": RegEx.create_from_string("^\\s+each enemy you pass through by\\s+(\\d+)\\b"),
}

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if typeof(parsed) != TYPE_ARRAY:
		push_error("Glossary must contain an array of entries")
		return
	var skills: GDScript = preload("res://scripts/skill_tree_library.gd")
	var candidates: Dictionary = {}
	for value: Variant in parsed:
		var entry: Dictionary = value as Dictionary
		var id: String = str(entry.get("id", ""))
		if id.begins_with("skill_"):
			var skill_icon: String = skills.icon_key(id.trim_prefix("skill_"))
			if not skill_icon.is_empty(): entry["icon"] = skill_icon
		_entries[id] = entry
		for legacy_id: String in entry.get("legacy_ids", []):
			_legacy_ids[legacy_id] = id
		var terms: Array = [str(entry.get("name", ""))]
		terms.append_array(entry.get("aliases", []) as Array)
		for term_var: Variant in terms:
			var term: String = str(term_var)
			# Ambiguous names (Fire/Ice element versus ground) require an icon
			# token. Never silently assign one concept's definition to another.
			candidates[term] = id if not candidates.has(term) or candidates[term] == id else ""
		for alias: String in entry.get("aliases", []):
			_aliases[alias.to_lower()] = id
	for term: String in candidates:
		if term.is_empty() or str(candidates[term]).is_empty():
			continue
		_aliases[term.to_lower()] = candidates[term]
		var pattern := RegEx.new()
		# Match authored keyword spelling. Ordinary "time", "swap", "consume"
		# and "next attack" prose must not acquire unrelated mechanic panels.
		pattern.compile("(?<![\\w])" + _escape_regex(term) + "(?![\\w])")
		_terms.append({"id": candidates[term], "pattern": pattern})

static func _escape_regex(text: String) -> String:
	var escaped: String = ""
	for character: String in text:
		if character in "\\.^$|?*+()[]{}":
			escaped += "\\"
		escaped += character
	return escaped

# Internal read-only view: hot label/definition reads must not deep-copy entries.
static func _entry(id_or_alias: String) -> Dictionary:
	_ensure_loaded()
	var key: String = id_or_alias.to_lower()
	key = str(_legacy_ids.get(key, key))
	return _entries.get(key if _entries.has(key) else str(_aliases.get(key, key)), {}) as Dictionary

static func canonical_id(id_or_alias: String) -> String:
	return str(_entry(id_or_alias).get("id", id_or_alias))

static func lookup(id_or_alias: String) -> Dictionary:
	var entry: Dictionary = _entry(id_or_alias).duplicate(true)
	if entry.get("id") == "run" and DemoBuild.is_demo():
		entry["definition"] = _demo_run_definition()
	return entry

static func all_entries() -> Array:
	_ensure_loaded()
	var entries: Array = _entries.values().duplicate(true)
	if DemoBuild.is_demo():
		for entry: Dictionary in entries:
			if entry.get("id") == "run":
				entry["definition"] = _demo_run_definition()
				break
	return entries

static func definition(id: String, fallback_label: String = "", amount: Variant = null) -> String:
	var entry: Dictionary = _entry(id)
	if entry.get("id") == "run" and DemoBuild.is_demo():
		return _demo_run_definition()
	var text: String = str(entry.get("definition", "")).strip_edges()
	if not text.is_empty():
		return fill_amount(text, amount)
	var key: String = str(entry.get("id", id)).to_lower()
	if not _missing_definitions.has(key):
		_missing_definitions[key] = true
		push_warning("Missing glossary definition: " + key)
	return name_for(id, fallback_label)

static func _demo_run_definition() -> String:
	var count: int = DemoRules.last_section_index() + 1
	return RUN_DEFINITION_ONE_SECTION if count == 1 else RUN_DEFINITION_MULTI_SECTION % count

## Use the same definitions in the board popup and card keyword column.
static func combat_definition(id: String, state: Dictionary, fire_source: Dictionary = {}, fireproof: bool = false) -> String:
	var text: String = definition(id)
	var skills: GDScript = preload("res://scripts/skill_tree_library.gd")
	var ranks: Dictionary = state.get("skill_ranks", {})
	match id:
		"surface_fire":
			var data: GDScript = preload("res://scripts/game_data.gd")
			var rites: GDScript = preload("res://scripts/rite_rules.gd")
			var effects: Array[Dictionary] = data.relic_effects_for_state(state)
			var scale: int = data.FIXED_POINT_SCALE
			var hero := Vector2i(rites.fire_contact_damage(state, effects, "player", false, fire_source, scale, fireproof), rites.fire_contact_damage(state, effects, "player", true, fire_source, scale, fireproof))
			var enemy := Vector2i(rites.fire_contact_damage(state, effects, "enemy", false, fire_source, scale), rites.fire_contact_damage(state, effects, "enemy", true, fire_source, scale))
			var hero_text: String = _fire_amounts(text, hero)
			if hero == enemy: return hero_text
			var hero_line: String = "You take %d damage entering Fire, and %d starting on Fire." % [hero.x, hero.y]
			return hero_line + "\n" + _fire_amounts(text, enemy).replace("A unit", "An enemy").replace("a unit", "an enemy")
		"surface_ice":
			var bonus: int = skills.effect_value(ranks, "ground_expose_bonus")
			if bonus > 0:
				return text.replace("A unit", "Your units").replace("gains", "gain") + "\n" + text.replace("A unit", "An enemy").replace("Expose 2", "Expose %d" % (2 + bonus))
		"collision":
			var bonus: int = skills.effect_value(ranks, "collision_damage_per_tile_bonus")
			if bonus > 0:
				return text + "\nYour Collisions deal %d damage to enemies per unmoved tile." % (2 + bonus)
	return text

static func _fire_amounts(text: String, amounts: Vector2i) -> String:
	return text.replace("takes 2 damage", "takes %d damage" % amounts.x).replace("takes 3.", "takes %d." % amounts.y)

## Replace the standalone rules placeholder without changing names or markup.
static func fill_amount(text: String, amount: Variant) -> String:
	if not text.contains("X"):
		return text
	var number: String = ""
	match typeof(amount):
		TYPE_INT, TYPE_FLOAT:
			number = str(int(amount)) if float(amount) == floorf(float(amount)) else str(amount)
		TYPE_STRING:
			var numeric: String = str(amount).replace("−", "-")
			if numeric.is_valid_int(): number = str(int(numeric))
	if number.is_empty():
		return text
	if number == "1":
		text = text.replace("your next X turns", "your next turn")
		for unit: String in ["tile", "card", "turn"]:
			text = text.replace("X %ss" % unit, "X %s" % unit)
	var articles: Array[RegExMatch] = _amount_article.search_all(text)
	for index: int in range(articles.size() - 1, -1, -1):
		var found: RegExMatch = articles[index]
		text = text.substr(0, found.get_start()) + with_article(number, found.get_string(1) == "A") + text.substr(found.get_end())
	return _amount_placeholder.sub(text, number, true)

## Dynamic rules terms are English names or displayed numbers.
static func with_article(phrase: String, capitalized: bool = false) -> String:
	var first: String = phrase.to_lower().get_slice(" ", 0)
	var spoken: String = first.trim_prefix("+").trim_prefix("-").trim_prefix("−")
	var vowel: bool = not spoken.is_empty() and spoken[0] in "aeiou"
	if spoken.get_slice(".", 0).is_valid_int():
		vowel = spoken.begins_with("8") or spoken.get_slice(".", 0) in ["11", "18"]
	elif spoken == "x" or spoken.begins_with("hour") or spoken.begins_with("honest"):
		vowel = true
	elif spoken.begins_with("one") or spoken.begins_with("unit") or spoken.begins_with("uniq") or spoken.begins_with("use"):
		vowel = false
	var article: String = "an" if vowel else "a"
	return (article.capitalize() if capitalized else article) + " " + phrase

static func enemy_name_in_prose(enemy_type: String, enemy_name: String, use_short_name: bool = false) -> String:
	if preload("res://scripts/dragon_boss_library.gd").is_dragon_boss_id(enemy_type):
		return enemy_name.get_slice(", the ", 0) if use_short_name else enemy_name
	return with_article(enemy_name)

## Read a term's printed amount in authored relic copy. Competing amounts
## leave the shared definition generic.
static func amount_in_text(id: String, text: String) -> Variant:
	if not str(_entry(id).get("definition", "")).contains("X"):
		return null
	var amounts: Dictionary = {}
	var plain: String = text
	for token: RegExMatch in TokenSyntax.tokens(text):
		if str(_entry(token.get_string(2)).get("id", "")) == id:
			_collect_text_amount(id, text, token, amounts)
		plain = plain.substr(0, token.get_start()) + " ".repeat(token.get_end() - token.get_start()) + plain.substr(token.get_end())
	for term: Dictionary in _terms:
		if term["id"] != id: continue
		for token: RegExMatch in (term["pattern"] as RegEx).search_all(plain):
			_collect_text_amount(id, text, token, amounts)
	return amounts.keys()[0] if amounts.size() == 1 else null

static func _collect_text_amount(id: String, text: String, token: RegExMatch, amounts: Dictionary) -> void:
	var suffix: String = text.substr(token.get_end())
	var contextual: RegEx = _contextual_amounts.get(id)
	var after: RegExMatch = contextual.search(suffix) if contextual != null else null
	if after == null: after = _following_amount.search(suffix)
	var before: RegExMatch = _preceding_amount.search(text.substr(0, token.get_start()))
	var found: RegExMatch = after if after != null else before
	if found != null:
		amounts[int(found.get_string(1))] = true

static func name_for(id: String, fallback_label: String = "") -> String:
	var label: String = str(_entry(id).get("name", "")).strip_edges()
	return label if not label.is_empty() else (fallback_label if not fallback_label.is_empty() else id.capitalize())

## Merge explicit icon tokens and written keywords in first appearance order.
## Longer phrases win at the same position (Health Cost before Health).
static func ids_in_text(text: String, limit: int = 0) -> Array[String]:
	_ensure_loaded()
	var matches: Array[Dictionary]
	var plain: String = text
	for found: RegExMatch in TokenSyntax.tokens(text):
		var entry: Dictionary = _entry(found.get_string(2))
		matches.append({"id": entry.get("id", found.get_string(2)), "start": found.get_start(), "end": found.get_end()})
		plain = plain.substr(0, found.get_start()) + " ".repeat(found.get_end() - found.get_start()) + plain.substr(found.get_end())
	# BBCode metadata is not player-visible prose.
	var tags := RegEx.new()
	tags.compile("\\[[^\\]]*\\]")
	for found: RegExMatch in tags.search_all(plain):
		plain = plain.substr(0, found.get_start()) + " ".repeat(found.get_end() - found.get_start()) + plain.substr(found.get_end())
	for term: Dictionary in _terms:
		for found: RegExMatch in (term["pattern"] as RegEx).search_all(plain):
			matches.append({"id": term["id"], "start": found.get_start(), "end": found.get_end()})
	matches.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["start"]) < int(b["start"]) if a["start"] != b["start"] else int(a["end"]) > int(b["end"]))
	var result: Array[String]
	var consumed_end: int = -1
	for found: Dictionary in matches:
		if int(found["start"]) < consumed_end:
			continue
		consumed_end = int(found["end"])
		var id: String = str(found["id"])
		if not result.has(id):
			result.append(id)
		if limit > 0 and result.size() >= limit:
			break
	return result
