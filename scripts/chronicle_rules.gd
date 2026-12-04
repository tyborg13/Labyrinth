extends RefCounted
class_name ChronicleRules

const Daily = preload("res://scripts/daily_descent.gd")
const StarterDecks = preload("res://scripts/starter_deck_rules.gd")
const Score = preload("res://scripts/run_score_rules.gd")
const DemoRules = preload("res://scripts/demo_rules.gd")
const Length = preload("res://scripts/descent_length_rules.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Elements = preload("res://scripts/element_data.gd")
const GameData = preload("res://scripts/game_data.gd")
const SeedCode = preload("res://scripts/seed_code.gd")
const Vocabulary = preload("res://scripts/renamed_content_vocabulary.gd")
const Dragons = preload("res://scripts/dragon_boss_library.gd")
const Guardians = preload("res://scripts/guardian_library.gd")
const DRAGON_HISTORY_KEY: String = "chronicle_dragons_ever"
const Glossary = preload("res://scripts/glossary.gd")
const RECORD_LIMIT: int = 50
const RESULT_IDENTITY_KEY: String = "result_identity"
const PATH_KEY: String = "chronicle_path"
const UNKNOWN_KILLER_TEXT: String = "The Umbra took your last breath"
const UNKNOWN_SECTION_NAME: String = "The Labyrinth"
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

static var _terminal_snapshots: Dictionary = {}
static var _printed_name_repairs: Dictionary = {}
static var _printed_name_pattern: RegEx
static var _legacy_neutralizer: RegEx = Vocabulary.neutralizer()
static var _neutralized_id_token: RegEx = RegEx.create_from_string("(?<![[:alnum:]])%s(?![[:alnum:]_-])" % Vocabulary.NEUTRAL_WORD)

# The existing terminal adapters request their result ID immediately before
# passing score-only metrics to the store. Carry the complete terminal snapshot
# across that synchronous boundary without changing the legacy metrics contract.
static func record_id(state: Dictionary) -> String:
	# Results keep the released run:N:seed:S identity, so a run saved by one
	# build and finished by the other records one result. A clone that shares
	# its counter and seed with another run's result stamps its own random ID
	# at settlement (ProgressionStore.stamp_result_identity).
	var stamped: Variant = state.get(RESULT_IDENTITY_KEY)
	if stamped is String and not stamped.is_empty(): return stamped
	return "run:%d:seed:%d" % [int(state.get("run_index", 0)), int(state.get("seed", 0))]

static func stage_terminal_snapshot(state: Dictionary) -> void:
	_terminal_snapshots.erase(record_id(state))
	var outcome: String = str(state.get("mode", ""))
	var record: Dictionary = build_record(state, outcome, Score.score(state, outcome)) if outcome in ["defeat", "victory", "embrace"] else {}
	if record.is_empty() and outcome in ["defeat", "victory", "embrace"] and not bool(state.get("debug_boss_run", false)):
		# Old active checkpoints have no Chronicle path, but their terminal
		# adapter can still settle achievement evidence without inventing a row.
		record["_achievement_facts"] = {"dragons": Score.string_ids(state.get("run_stats", {}).get("dragons_slain", []))}
	# Transient terminal metadata also supports the score-only production adapter.
	# The store consumes this in the result transaction; it never reaches disk.
	if DemoRules.end_panel_kind(state, outcome, {}) == "links":
		if record.is_empty(): record = {"run_id": record_id(state)}
		record["_demo_links_eligible"] = true
	if record.is_empty():
		return
	_terminal_snapshots[record_id(state)] = record
	while _terminal_snapshots.size() > RECORD_LIMIT:
		_terminal_snapshots.erase(_terminal_snapshots.keys()[0])

static func terminal_snapshot(run_id: String) -> Dictionary:
	return (_terminal_snapshots.get(run_id, {}) as Dictionary).duplicate(true)

# Only new runs have this marker. Resumed pre-Chronicle runs never manufacture
# an incomplete history from unordered room dictionaries.
static func begin_path(state: Dictionary) -> void:
	state[PATH_KEY] = []
	state["chronicle_dragon_ids"] = []
	state["chronicle_section_names"] = []
	enter_room(state, Graph.room(state, state.get("current_room", Vector2i.ZERO)))

static func enter_room(state: Dictionary, room: Dictionary) -> void:
	if not state.has(PATH_KEY) or room.is_empty():
		return
	var section_index: int = maxi(0, int(room.get("section_index", 0)))
	var path: Array = state[PATH_KEY]
	var dragons: Array = state["chronicle_dragon_ids"]
	var names: Array = state["chronicle_section_names"]
	while path.size() <= section_index:
		var section: Dictionary = Graph.section(state, path.size())
		path.append([])
		dragons.append(str(section.get("boss_id", "")))
		var location_state: Dictionary = state.duplicate(false)
		location_state["current_room"] = section.get("entry", state.get("current_room", Vector2i.ZERO))
		var section_name: String = str(Score.location(location_state).get("biome_name", ""))
		names.append(_section_name_or_fallback(section_name))
	var kind: String = str(room.get("type", ""))
	if kind in ["start", "threshold", ""]:
		return
	if kind == "mystery":
		kind = str(room.get("mystery_type", "event"))
	(path[section_index] as Array).append(kind)

static func build_record(state: Dictionary, outcome: String, scored: Dictionary, date: Dictionary = {}) -> Dictionary:
	if not state.has(PATH_KEY) or outcome not in ["defeat", "victory", "embrace"] or bool(state.get("debug_boss_run", false)):
		return {}
	var location: Dictionary = Score.location(state)
	var section_index: int = maxi(0, int(location["section"]) - 1)
	var path: Array = (state.get(PATH_KEY, []) as Array).duplicate(true)
	var stats: Dictionary = Score.normalized_stats(state.get("run_stats", {}))
	var feats: Array = []
	for feat: Dictionary in scored.get("feats", []):
		feats.append({"title": str(feat.get("label", "")), "detail": str(feat.get("detail", ""))})
	var gear: Array = []
	for item: Variant in (state.get("equipped_equipment", {}) as Dictionary).values():
		if not str(item).is_empty():
			gear.append(str(item))
	var killer: Dictionary = stats["killer"] if outcome == "defeat" else {}
	var record: Dictionary = {
		"run_id": record_id(state), "outcome": outcome,
		"end_title": str(Score.seeded_text(Score.identity(state), outcome)["title"]),
		"ended_at": local_date(date), "run_seconds": float(stats["run_seconds"]),
		"sections_total": Length.sections_total(state),
		"section_index": section_index, "section_name": _section_name_or_fallback(str(location["biome_name"])),
		"room_index": (path[section_index] as Array).size() if section_index < path.size() else 0,
		"room_total": int(location["room_count"]), "score_total": int(scored.get("total", 0)),
		"feats": feats, "killer_text": killer_text(stats["killer"], outcome), "path": path,
		StarterDecks.STATE_KEY: StarterDecks.run_deck(state),
		"dragon_kill_ids": stats["dragons_slain"].duplicate(),
		"dragon_ids": state.get("chronicle_dragon_ids", []).duplicate(),
		"section_names": state.get("chronicle_section_names", []).duplicate(),
		"gear": gear, "deck": deck_counts(state.get("deck_cards", [])),
		"deck_card_definitions": deck_card_definitions(state),
		"relics": state.get("relics", []).duplicate(),
		"dragons_slain": (stats["dragons_slain"] as Array).size(),
		"slain_dragon_ids": Score.string_ids(stats["dragons_slain"]),
		"killer_id": str(killer.get("enemy_type", "")), "killer_kind": _killer_kind(killer),
		"seeded": bool(state.get("seeded", false))
	}
	if state.has("seed"): record["seed"] = state["seed"]
	if bool(state.get("seeded", false)): record["seeded"] = true
	if Daily.active(state):
		record[Daily.DATE_KEY] = str(state[Daily.DATE_KEY])
		record[Daily.PRACTICE_KEY] = bool(state.get(Daily.PRACTICE_KEY, false))
	if state.has("umbra_depth"):
		record["umbra_depth"] = maxi(0, int(state["umbra_depth"]))
	if DemoRules.is_demo_clear(state, outcome):
		record["demo_clear"] = true
		record["killer_text"] = where_text(record)
	return record

static func _killer_kind(killer: Dictionary) -> String:
	var id: String = str(killer.get("enemy_type", ""))
	if id.is_empty(): return str(killer.get("cause", ""))
	if Dragons.is_dragon_boss_id(id): return "dragon"
	if not Guardians.for_guardian(id).is_empty(): return "guardian"
	return "normal"

static func slain_dragon_ids(record: Dictionary) -> Array[String]:
	if record.has("slain_dragon_ids"): return Score.string_ids(record["slain_dragon_ids"])
	if record.has("dragon_kill_ids"): return Score.string_ids(record["dragon_kill_ids"])
	# Legacy section paths list dragons in traversal order. Entering a later
	# section requires the previous dragon, so the recorded kill count is a prefix.
	return Score.string_ids((record.get("dragon_ids", []) as Array).slice(0, int(record.get("dragons_slain", 0))))

static func dragons_ever(profile: Dictionary) -> Array[String]:
	if profile.has(DRAGON_HISTORY_KEY): return Score.string_ids(profile[DRAGON_HISTORY_KEY])
	var dragons: Array[String]
	var totals: Variant = profile.get("chronicle_totals")
	if (totals is Dictionary and int(totals.get("escapes", 0)) > 0) or int(profile.get("umbra_depth_unlocked", 0)) > 0:
		dragons.assign(Dragons.ELEMENTAL_BOSS_IDS)
		dragons.append(Dragons.SHADOW_BOSS_ID)
	for record: Dictionary in profile.get("chronicle_records", []):
		for id: String in slain_dragon_ids(record):
			if not dragons.has(id): dragons.append(id)
	return dragons

static func normalize_dialogue_history(profile: Dictionary) -> void:
	if profile.has(DRAGON_HISTORY_KEY): profile[DRAGON_HISTORY_KEY] = Score.string_ids(profile[DRAGON_HISTORY_KEY])

static func remember_dragon_kills(profile: Dictionary, ids: Array) -> void:
	if ids.is_empty(): return
	var dragons: Array[String] = dragons_ever(profile)
	for id: String in ids:
		if not dragons.has(id): dragons.append(id)
	profile[DRAGON_HISTORY_KEY] = dragons

static func merge_dialogue_history(profile: Dictionary, source: Dictionary) -> void:
	if source.has(DRAGON_HISTORY_KEY):
		remember_dragon_kills(profile, Score.string_ids(source[DRAGON_HISTORY_KEY]))

static func record_dialogue_history(profile: Dictionary, record: Dictionary, previous_depth: int) -> void:
	var dragons: Array[String] = dragons_ever(profile)
	var first: Array[String]
	var slain: Array[String] = slain_dragon_ids(record)
	for id: String in slain:
		if not dragons.has(id): first.append(id)
	remember_dragon_kills(profile, slain)
	record["first_dragon_kills"] = first
	record["new_depth"] = not bool(record.get("seeded", false)) and int(record.get("umbra_depth", 0)) > previous_depth

static func dialogue_killer_kind(record: Dictionary, profile: Dictionary) -> String:
	var stored: String = str(record.get("killer_kind", ""))
	if not stored.is_empty(): return stored
	var id: String = str(record.get("killer_id", ""))
	if not id.is_empty(): return _killer_kind({"enemy_type": id})
	for result: Dictionary in profile.get("completed_run_results", []):
		if result.get("result_id") == record.get("run_id"):
			var cause: String = str(result.get("killer", {}).get("cause", ""))
			if not cause.is_empty(): return cause
	var text: String = str(record.get("killer_text", ""))
	if text == "Worn down by fatigue": return "fatigue"
	# The old renderer uses “Slain by” only for traps and surfaces. Enemy
	# kills use “Felled by”, and the default prose identifies no cause.
	if text.begins_with("Slain by "):
		return "trap" if text.to_lower().ends_with(" trap") else "surface"
	return ""

static func local_date(date: Dictionary = {}) -> String:
	var local: Dictionary = Time.get_datetime_dict_from_system() if date.is_empty() else date
	return "%d %s" % [int(local.get("day", 1)), MONTHS[clampi(int(local.get("month", 1)) - 1, 0, 11)]]

static func killer_text(killer: Dictionary, outcome: String) -> String:
	if outcome == "victory":
		return "Noctyrax falls"
	if outcome == "embrace":
		return "Withdrew at the Ember Hearth"
	match str(killer.get("cause", "")):
		"fatigue": return "Worn down by fatigue"
		"surface":
			var surface: String = str(killer.get("surface", ""))
			return "Slain by %s" % (surface.capitalize() if not surface.is_empty() else "a hazard")
		"trap":
			var trap_name: String = str(killer.get("name", ""))
			if trap_name.is_empty() and Elements.is_elemental(str(killer.get("element", ""))):
				trap_name = "%s Trap" % Elements.name(str(killer["element"]))
			return "Slain by %s" % (trap_name if not trap_name.is_empty() else "a trap")
	var enemy_type: String = str(killer.get("enemy_type", ""))
	var enemy: Dictionary = GameData.enemy_def(enemy_type)
	if enemy.is_empty():
		return UNKNOWN_KILLER_TEXT
	var intent_name: String = ""
	for intent: Dictionary in enemy.get("intents", []):
		if str(intent.get("id", "")) == str(killer.get("intent_id", "")):
			intent_name = str(intent.get("name", intent_name))
	var enemy_text: String = "Felled by %s" % Glossary.enemy_name_in_prose(enemy_type, str(enemy["name"]), not intent_name.is_empty())
	return enemy_text if intent_name.is_empty() else "%s's %s" % [enemy_text, intent_name]

# Old Chronicle records store their printed text, not the original killer.
# Resolve fallbacks and damaged names at presentation time; never migrate or
# rewrite a saved record (including section_names in its path).
static func display_killer_text(record: Dictionary) -> String:
	var text: String = str(record.get("killer_text", ""))
	if text.is_empty():
		return killer_text({}, str(record.get("outcome", "")))
	text = text.replace("TODO_DESIGN_UNKNOWN_KILLER", UNKNOWN_KILLER_TEXT).replace("'s TODO_DESIGN_UNKNOWN_INTENT", "").replace("TODO_DESIGN_TRAP_NAME", "a trap").replace("TODO_DESIGN_SURFACE_NAME", "a hazard")
	return display_printed_text(text)

static func display_section_name(value: String) -> String:
	return display_printed_text(_section_name_or_fallback(value))

static func _section_name_or_fallback(value: String) -> String:
	return UNKNOWN_SECTION_NAME if value.is_empty() or value == "TODO_DESIGN_SECTION_NAME" else value

static func display_printed_text(value: String) -> String:
	if not value.contains(Vocabulary.NEUTRAL_WORD):
		return value
	if _printed_name_pattern == null:
		_prepare_printed_name_repairs()
	var text: String = ""
	var end: int = 0
	for hit: RegExMatch in _printed_name_pattern.search_all(value):
		text += value.substr(end, hit.get_start() - end) + str(_printed_name_repairs[hit.get_string()])
		end = hit.get_end()
	return text + value.substr(end)

static func _prepare_printed_name_repairs() -> void:
	var names: Dictionary = {}
	for catalog: Dictionary in Vocabulary.catalogs():
		for definition: Dictionary in catalog.values():
			names[str(definition.get("name", definition.get("title", "")))] = true
	for definition: Dictionary in Vocabulary.nested_definitions():
		names[str(definition.get("name", ""))] = true
	var known_spelling: Dictionary = {}
	for name: String in names:
		known_spelling[name.to_lower()] = true
	for name: String in names:
		if not name.to_lower().begins_with(Vocabulary.LEGACY_PREFIX):
			continue
		var damaged: String = _legacy_neutralizer.sub(name, Vocabulary.NEUTRAL_WORD, true)
		if not known_spelling.has(damaged.to_lower()):
			_printed_name_repairs[damaged] = "" if _printed_name_repairs.has(damaged) else name
	var alternatives: Array = _printed_name_repairs.keys()
	alternatives.sort_custom(func(left: String, right: String) -> bool: return left.length() > right.length())
	var terms := PackedStringArray()
	for damaged: String in alternatives:
		if _printed_name_repairs[damaged] != "":
			terms.append(Glossary._escape_regex(damaged))
	# The fail-only pattern also caches the result for catalogs with no matches.
	var pattern: String = "(?!)" if terms.is_empty() else "(?<![[:alnum:]_])(?:%s)(?![[:alnum:]_])" % "|".join(terms)
	_printed_name_pattern = RegEx.create_from_string(pattern)

# Build a view of the recorded IDs and card deltas. The stored ID still locates
# the historical delta even when the card itself now resolves to a live ID.
static func display_build(record: Dictionary) -> Dictionary:
	var deck: Array = []
	var card_definitions: Dictionary = {}
	var stored_definitions: Dictionary = record.get("deck_card_definitions", {})
	for pair: Array in record.get("deck", []):
		var stored_id: String = str(pair[0])
		var delta: Dictionary = stored_definitions.get(stored_id, {})
		var id: String = _display_item_id(stored_id, GameData.cards(), str(delta.get("name", "")), str(delta.get("art_path", "")), "art_path")
		if id.is_empty() and not stored_id.is_empty():
			continue
		deck.append([id, pair[1]])
		if stored_id == id or not card_definitions.has(id):
			var definition: Dictionary = card_definition(id, {id: delta})
			if not definition.is_empty():
				definition["name"] = display_printed_text(str(definition.get("name", id)))
				if id != stored_id:
					definition["id"] = id
					var live_art: String = str(GameData.cards()[id].get("art_path", ""))
					if not live_art.is_empty() and definition.get("art_path") == _legacy_neutralizer.sub(live_art, Vocabulary.NEUTRAL_WORD, true):
						definition["art_path"] = live_art
			card_definitions[id] = definition
	return {
		"deck": deck, "card_definitions": card_definitions,
		"gear": _display_item_ids(record, "gear", GameData.equipment()),
		"relics": _display_item_ids(record, "relics", GameData.relics())
	}

static func _display_item_ids(record: Dictionary, field: String, catalog: Dictionary) -> Array[String]:
	var ids: Array[String]
	var stored: Array = record.get(field, [])
	var names: Variant = record.get(field.trim_suffix("s") + "_names", [])
	var paths: Variant = record.get(field.trim_suffix("s") + "_icon_paths", [])
	for index: int in range(stored.size()):
		var saved_id: String = str(stored[index])
		var id: String = _display_item_id(saved_id, catalog, _item_evidence(names, index), _item_evidence(paths, index), "icon_path")
		if not id.is_empty() or saved_id.is_empty():
			ids.append(id)
	return ids

static func _item_evidence(values: Variant, index: int) -> String:
	return str(values[index]) if values is Array and index < values.size() else ""

static func _display_item_id(id: String, catalog: Dictionary, saved_name: String, saved_path: String, path_key: String) -> String:
	if catalog.has(id) or _neutralized_id_token.search(id) == null:
		return id
	var candidates: Array[String]
	var named: Array[String]
	var pictured: Array[String]
	for current_id: String in catalog:
		if _legacy_neutralizer.sub(current_id, Vocabulary.NEUTRAL_WORD, true) != id:
			continue
		candidates.append(current_id)
		var definition: Dictionary = catalog[current_id]
		if not saved_name.is_empty() and saved_name == definition.get("name", ""):
			named.append(current_id)
		if not saved_path.is_empty() and saved_path == definition.get(path_key, ""):
			pictured.append(current_id)
	if candidates.size() == 1:
		return candidates[0]
	if named.size() == 1 and (pictured.size() != 1 or named[0] == pictured[0]):
		return named[0]
	if pictured.size() == 1 and named.size() != 1:
		return pictured[0]
	return ""

static func deck_counts(value: Variant) -> Array:
	var result: Array = []
	if not value is Array:
		return result
	var indices: Dictionary = {}
	for card: Variant in value:
		var id: String = str(card)
		if indices.has(id):
			result[int(indices[id])][1] += 1
		else:
			indices[id] = result.size()
			result.append([id, 1])
	return result

# IDs/counts remain the save contract. Only run-specific printed definitions
# need a snapshot (for example relic-modified rules); legacy records without
# this additive field continue to resolve their IDs through GameData.
static func deck_card_definitions(state: Dictionary) -> Dictionary:
	var definitions: Dictionary = {}
	for pair: Array in deck_counts(state.get("deck_cards", [])):
		var id: String = str(pair[0])
		var delta: Dictionary = card_definition_delta(id, GameData.card_def_for_progression(id, state))
		if not delta.is_empty():
			definitions[id] = delta
	return definitions

# Save only changed public fields. Combat tags are transient, including tags
# nested in actions; comparing tagged progression data with raw card data made
# every unmodified card look different. Whole action arrays remain atomic so
# resolving a delta preserves the run's complete printed action sequence.
static func card_definition_delta(id: String, definition: Dictionary) -> Dictionary:
	if GameData.card_def(id).is_empty():
		return {}
	var base: Dictionary = _public_card_value(GameData.card_def_for_progression(id, {}))
	var printed: Dictionary = _public_card_value(definition)
	var delta: Dictionary = {}
	for key: String in printed:
		if not base.has(key) or printed[key] != base[key]:
			delta[key] = printed[key]
	return delta

static func card_definition(id: String, definitions: Dictionary) -> Dictionary:
	var card: Dictionary = GameData.card_def(id)
	if not card.is_empty():
		card["id"] = id
		card.merge(definitions.get(id, {}), true)
	return card

static func _public_card_value(value: Variant) -> Variant:
	if value is Dictionary:
		var result: Dictionary = {}
		for key: Variant in value:
			if not str(key).begins_with("_"):
				result[key] = _public_card_value(value[key])
		return result
	if value is Array:
		var result: Array = []
		for entry: Variant in value:
			result.append(_public_card_value(entry))
		return result
	# JSON round-trips numbers as floats. Canonicalize only scalar numbers,
	# avoiding an encode/decode of every nested definition on every profile load.
	return float(value) if value is int else value

static func normalized_records(value: Variant) -> Array[Dictionary]:
	var records: Array[Dictionary]
	var seen: Dictionary = {}
	# Runs commonly share identical relic deltas. Sanitize each distinct value
	# once per load/save; records still receive independent deep copies.
	var public_definitions: Dictionary = {}
	if value is Array:
		for raw: Variant in value:
			if not raw is Dictionary:
				continue
			var record: Dictionary = _normalized_record(raw, public_definitions)
			if not record.is_empty() and not seen.has(record["run_id"]):
				records.append(record)
				seen[record["run_id"]] = true
			if records.size() == RECORD_LIMIT:
				break
	return records

static func normalized_record(value: Dictionary) -> Dictionary:
	return _normalized_record(value, {})

static func _normalized_record(value: Dictionary, public_definitions: Dictionary) -> Dictionary:
	if str(value.get("run_id", "")).is_empty() or str(value.get("outcome", "")) not in ["defeat", "victory", "embrace"]:
		return {}
	# Definitions are copied by their sanitizer below, not twice per record.
	var record: Dictionary = value.duplicate()
	record.erase("deck_card_definitions")
	record = record.duplicate(true)
	for key: String in ["section_index", "room_index", "room_total", "score_total", "dragons_slain"]:
		record[key] = maxi(0, int(record.get(key, 0)))
	record["sections_total"] = int(record.get("sections_total", Length.LEGACY_SECTIONS))
	record["run_seconds"] = maxf(0, float(record.get("run_seconds", 0)))
	for key: String in ["section_name", "ended_at", "killer_text"]:
		record[key] = str(record.get(key, ""))
	if record.has(StarterDecks.STATE_KEY): record[StarterDecks.STATE_KEY] = StarterDecks.run_deck(record)
	if record.get("dragon_kill_ids") is Array: record["dragon_kill_ids"] = _string_array(record["dragon_kill_ids"])
	else: record.erase("dragon_kill_ids")
	for key: String in ["dragon_ids", "section_names", "gear", "relics"]:
		record[key] = _string_array(record.get(key, []))
	var path: Array = []
	if record.get("path") is Array:
		for row: Variant in record["path"]:
			if row is Array:
				path.append(_string_array(row))
	record["path"] = path
	var feats: Array = []
	if record.get("feats") is Array:
		for feat: Variant in record["feats"]:
			if feat is Dictionary:
				feats.append({"title": str(feat.get("title", "")), "detail": str(feat.get("detail", ""))})
	record["feats"] = feats
	var deck: Array = []
	if record.get("deck") is Array:
		for pair: Variant in record["deck"]:
			if pair is Array and pair.size() == 2:
				deck.append([str(pair[0]), maxi(1, int(pair[1]))])
	record["deck"] = deck
	if value.has("deck_card_definitions"):
		var definitions: Dictionary = {}
		if value["deck_card_definitions"] is Dictionary:
			for pair: Array in deck:
				var definition: Variant = value["deck_card_definitions"].get(pair[0])
				if definition is Dictionary and not definition.is_empty():
					var public_value: Variant = public_definitions.get(definition)
					if public_value == null:
						public_value = _public_card_value(definition)
						public_definitions[definition] = public_value
					definitions[pair[0]] = public_value
		record["deck_card_definitions"] = definitions.duplicate(true)
	if record.has("umbra_depth"):
		record["umbra_depth"] = maxi(0, int(record["umbra_depth"]))
	# JSON profile reloads use floats for numbers and untyped arrays. Keep
	# optional dialogue evidence type-stable without changing legacy rows.
	if record.has("outcome_streak"): record["outcome_streak"] = maxi(1, int(record["outcome_streak"]))
	for key: String in ["slain_dragon_ids", "first_dragon_kills"]:
		if record.has(key): record[key] = Score.string_ids(record[key])
	for key: String in ["new_depth", "seeded"]:
		if record.has(key): record[key] = bool(record[key])
	if record.get("seeded", false): record["new_depth"] = false
	for key: String in ["killer_id", "killer_kind"]:
		if record.has(key): record[key] = str(record[key])
	if record.has("end_title"):
		record["end_title"] = str(record["end_title"])
	# Profile JSON numbers parse as floats. Every player seed is exact in this range.
	var seed_value: Variant = record.get("seed")
	if seed_value is float and seed_value >= 0 and seed_value <= SeedCode.MAX_SEED and seed_value == floor(seed_value):
		record["seed"] = int(seed_value)
	return record

static func _string_array(value: Variant) -> Array:
	var result: Array = []
	if value is Array:
		for item: Variant in value:
			result.append(str(item))
	return result

static func normalized_totals(value: Variant) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var totals: Dictionary = {}
	for key: String in ["runs", "escapes", "best_score", "dragons_slain"]:
		totals[key] = maxi(0, int(source.get(key, 0)))
	if int(source.get("bests_sections_total", Length.LEGACY_SECTIONS)) == Length.FOUR_SECTIONS:
		totals["bests_sections_total"] = Length.FOUR_SECTIONS
	else:
		totals["best_score"] = 0
	if source.has("deepest_depth"):
		totals["deepest_depth"] = maxi(0, int(source["deepest_depth"]))
	if source.has("four_section_escapes"):
		totals["four_section_escapes"] = maxi(0, int(source["four_section_escapes"]))
	if source.has("demo_clears"):
		totals["demo_clears"] = maxi(0, int(source["demo_clears"]))
	return totals

static func add_to_totals(totals: Dictionary, record: Dictionary) -> Dictionary:
	var result: Dictionary = normalized_totals(totals)
	result["runs"] += 1
	var demo_clear: bool = bool(record.get("demo_clear", false))
	if record["outcome"] == "victory" and not demo_clear:
		result["escapes"] += 1
		if int(record.get("sections_total", Length.LEGACY_SECTIONS)) == Length.FOUR_SECTIONS:
			result["four_section_escapes"] = int(result.get("four_section_escapes", 0)) + 1
	if demo_clear: result["demo_clears"] = int(result.get("demo_clears", 0)) + 1
	if int(record.get("sections_total", Length.LEGACY_SECTIONS)) == Length.FOUR_SECTIONS and not bool(record.get("seeded", false)):
		result["bests_sections_total"] = Length.FOUR_SECTIONS
		result["best_score"] = maxi(int(result["best_score"]), int(record["score_total"]))
	result["dragons_slain"] += int(record.get("dragons_slain", 0))
	if record.has("umbra_depth") and not demo_clear:
		result["deepest_depth"] = maxi(int(result.get("deepest_depth", 0)), int(record["umbra_depth"]) if record["outcome"] == "victory" else 0)
	return result

static func result_word(record: Dictionary) -> String:
	if bool(record.get("demo_clear", false)):
		return str(Score.seeded_text(str(record.get("run_id", "")), "demo_clear")["title"])
	return display_printed_text(str(record.get("end_title", Score.DEFAULT_TITLES.get(record.get("outcome", ""), ""))))

static func where_text(record: Dictionary) -> String:
	if bool(record.get("demo_clear", false)):
		var dragon_ids: Array = record.get("dragon_ids", [])
		if not dragon_ids.is_empty():
			return "%s falls" % Score.dragon_name(str(dragon_ids[0]))
		return section_text(record)
	if record.get("outcome") == "victory":
		return "Noctyrax falls"
	return section_text(record)

static func section_text(record: Dictionary) -> String:
	return "Section %s · %s" % [Score.roman(int(record.get("section_index", 0)) + 1), display_section_name(str(record.get("section_name", "")))]

static func subline(record: Dictionary, include_length: bool = false) -> String:
	var minutes: String = "%d min" % floori(float(record.get("run_seconds", 0)) / 60)
	var victory: bool = record.get("outcome") == "victory"
	var text: String = "%s · %s" % [where_text(record), minutes] if victory else "%s, room %d of %d · %s" % [where_text(record), int(record.get("room_index", 0)), int(record.get("room_total", 0)), minutes]
	if int(record.get("umbra_depth", 0)) > 0:
		text += " · Umbra Depth %d" % int(record["umbra_depth"])
	if include_length and int(record.get("sections_total", Length.LEGACY_SECTIONS)) == Length.LEGACY_SECTIONS:
		text += " · Six sections"
	if not victory: text += " · " + display_killer_text(record)
	var daily_date: int = Daily.date_timestamp(str(record.get(Daily.DATE_KEY, "")))
	if daily_date >= 0:
		var label: String = "Daily practice" if bool(record.get(Daily.PRACTICE_KEY, false)) else "Daily Descent"
		text += " · %s, %s" % [label, local_date(Time.get_datetime_dict_from_unix_time(daily_date))]
	return text

# Whole spell entries wrap together. The eighth line is reserved for overflow
# only when the complete text needs more than eight lines.
static func spells_text(deck: Array, font: Font, width: float) -> String:
	var entries: Array[String]
	for pair: Array in deck:
		entries.append(str(GameData.card_def(str(pair[0])).get("name", str(pair[0]))) + (" ×%d" % int(pair[1]) if int(pair[1]) > 1 else ""))
	var lines: Array[String]
	var counts: Array[int]
	for entry: String in entries:
		if lines.is_empty() or font.get_string_size(lines.back() + " · " + entry, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > width:
			lines.append(entry)
			counts.append(1)
		else:
			lines[-1] += " · " + entry
			counts[-1] += 1
	if lines.size() > 8:
		var shown: int = 0
		for index: int in range(7):
			shown += counts[index]
		lines.resize(7)
		lines.append("+%d more" % (entries.size() - shown))
	return "\n".join(lines)
