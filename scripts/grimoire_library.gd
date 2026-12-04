extends RefCounted
class_name GrimoireLibrary

const CardFaces = preload("res://scripts/card_face_spec.gd")

const GameData = preload("res://scripts/game_data.gd")
const BoardSurfaces = preload("res://scripts/board_surface_rules.gd")
const Glossary = preload("res://scripts/glossary.gd")
const DemoBuild = preload("res://scripts/demo_build.gd")
const ActionIcons = preload("res://scripts/action_icon_library.gd")
const Omens = preload("res://scripts/omen_rules.gd")

const GRIMOIRE_PATH: String = "res://data/grimoire.json"
const UNLOCKED_KEY: String = "grimoire_unlocked"
const UNREAD_KEY: String = "grimoire_unread"
const NOTICE_KEY: String = "grimoire_notice"
const MERCHANT_STOCK_KEY: String = "merchant_stock"

const SECTION_MAGICKS: String = "magicks"
const SECTION_EQUIPMENT: String = "equipment"
const SECTION_ITEMS: String = "items"
const SECTION_CHARACTERS: String = "characters"

const ELEMENT_TITLES := {
	"fire": "Fire",
	"ice": "Ice",
	"lightning": "Lightning",
	"air": "Air",
	"earth": "Earth",
	"none": "Unaligned"
}

const EQUIPMENT_SLOT_TITLES := {
	"weapon": "Weapons",
	"offhand": "Offhands",
	"armor": "Armor",
	"boots": "Boots",
	"trinket": "Trinkets"
}

const CHARACTER_BODIES := {
	"scavenger": [
		"A wary merchant who gathers cards, gear, and single-use items from the labyrinth's forgotten corners.",
		"Scavenger rooms offer Magic, Gear, and Items together. Purchased magic goes straight into your deck. Equipment enters inventory, and items enter the pack. The Scavenger also buys unequipped wares from your pack."
	],
	"emaciated_man": [
		"NPC encountered in the starting chamber.",
		"The Emaciated Man appears before the first door selection and provides the run's opening dialogue."
	]
}

const ACTION_TYPE_ENTRY_IDS := {
	"melee": "keyword:melee",
	"ranged": "keyword:ranged",
	"move": "keyword:move",
	"move_toward": "keyword:move",
	"move_away": "keyword:move",
	"blink": "keyword:blink",
	"block": "keyword:block",
	"guard_ally": "keyword:block",
	"stoneskin": "keyword:stoneskin",
	"heal": "keyword:heal",
	"heal_self": "keyword:heal",
	"heal_ally": "keyword:heal",
	"draw": "keyword:draw",
	"card_play": "keyword:card_play",
	"illusion": "keyword:illusion",
	"illusion_swap": "combat:swap",
	"destroy_illusion": "keyword:burst",
	"illuminate": "keyword:illuminate",
	"vision": "keyword:vision",
	"push": "keyword:push",
	"pull": "keyword:pull",
	"detonate": "keyword:burst",
	"lightning_strikes": "keyword:marked",
	"summon_minions": "combat:summons",
	"outcrop": "combat:outcrops",
	"burst_terrain": "keyword:burst",
	"raise_terrain": "combat:outcrops",
	"terrain_burst": "keyword:burst",
	"cinder_marks": "keyword:marked",
	"detonate_cinders": "combat:cinder_marks",
	"gale_force": "combat:hollow_gale",
	"frost_armor": "combat:crystal_armor",
	"umbra_eclipse": "combat:boss_eclipse",
	"retaliate": "keyword:retaliate",
	# Wave-4 maneuver family (spec/card_mechanics_maneuver.md).
	"force_area": "combat:area_force",
	"swap": "combat:swap",
	"self_flag": "combat:stances",
	"convert_block_to_stoneskin": "keyword:stoneskin",
	"mantle": "combat:crystal_armor",
	"stagger": "keyword:stagger",
	# Wave-4 surface family (spec/card_mechanics_surfaces.md).
	"convert_surface": "combat:surface_techniques",
	"discharge": "keyword:burst",
	"meteor_marks": "combat:cinder_marks"
}

# Further entries an action type always teaches (beyond its surface fields).
const ACTION_TYPE_EXTRA_ENTRY_IDS := {
	"convert_surface": ["keyword:surface_electrified"],
	"discharge": ["keyword:surface_electrified"]
}

const ACTION_FIELD_ENTRY_IDS := {
	"shock": "keyword:shock",
	"immobilize": "keyword:immobilize",
	"expose": "keyword:expose",
	"expose_adjacent": "keyword:expose",
	"chain": "keyword:chain",
	"pierce": "keyword:pierce",
	"push": "keyword:push",
	"pull": "keyword:pull",
	"stagger": "keyword:stagger",
	"ice_stagger": "keyword:stagger",
	"force_mode": "combat:area_force",
	"trail_light": "keyword:illuminate",
	"destination_requires_light": "keyword:illuminate",
	"range_in_light": "keyword:illuminate",
	"illusion_at_origin": "keyword:illusion",
	"block_per_tile": "keyword:block",
	"consume": "combat:surface_techniques",
	"detonate_surface": "keyword:burst",
	"leave_surface": "keyword:burst"
}

const LINKED_ENTRY_IDS := {
	"keyword:push": ["keyword:collision"],
	"keyword:pull": ["keyword:collision"]
}

# Permanent badges are encountered with the enemy type, just like its intents.
const ENEMY_TRAIT_ENTRY_IDS := {
	"reflect_ranged": "keyword:reflect",
	"flying": "keyword:flying"
}

static var _cache: Dictionary = {}
# Catalog data is generated from immutable resource definitions. Public accessors
# still return isolated copies; hot internal derivation paths share these refs.
static var _entries_cache: Array = []
static var _entry_map_cache: Dictionary = {}
static var _entry_ids_cache: Array[String]
static var _section_map_cache: Dictionary = {}
static var _default_entry_ids_cache: Array[String]
static var _card_entry_ids_cache: Dictionary = {}
static var _equipment_entry_ids_cache: Dictionary = {}
static var _enemy_type_entry_ids_cache: Dictionary = {}

static func data() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	var file: FileAccess = FileAccess.open(GRIMOIRE_PATH, FileAccess.READ)
	if file == null:
		push_error("Unable to load grimoire data: %s" % GRIMOIRE_PATH)
		_cache = {"sections": [], "entries": []}
		return _cache
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid grimoire data: %s" % GRIMOIRE_PATH)
		_cache = {"sections": [], "entries": []}
		return _cache
	_cache = (parsed as Dictionary).duplicate(true)
	return _cache

static func sections() -> Array:
	return (data().get("sections", []) as Array).duplicate(true)

static func entries() -> Array:
	var result: Array = _entries_ref().duplicate(true)
	if DemoBuild.is_demo():
		for entry: Dictionary in result:
			if entry["id"] == "basic:run":
				_apply_demo_run_definition(entry)
				break
	return result

static func _entries_ref() -> Array:
	if not _entries_cache.is_empty():
		return _entries_cache
	# pla-02 r1: a room's own reward rule (the Umbral Snare's) shows before its
	# battle, not on the general Rewards page.
	var result: Array = (data().get("entries", []) as Array).duplicate(true)
	result.append_array(magick_entries())
	result.append_array(equipment_entries())
	result.append_array(equipment_light_vision_card_entries())
	result.append_array(item_entries())
	result.append_array(character_entries())
	result.append_array(omen_entries())
	_entries_cache = result
	return _entries_cache

# Banes and blessings sit with the keywords (director, 2026-11-10).
const OMEN_SECTION: String = "keywords"

static func omen_entries() -> Array:
	var result: Array = []
	for id: String in GameData.omens():
		var omen: Dictionary = GameData.omen_def(id)
		var description: String = str(omen["description"])
		var body: Array = [description]
		for key: String in preload("res://scripts/inline_icon_text.gd").concept_keys(description):
			body.append(ActionIcons.tooltip(key))
		body.append("Lasts %s." % Omens.combat_count_text(int(omen["fights"])))
		result.append({"id": "omen:" + id, "section": OMEN_SECTION,
			"title": omen["name"], "body": body, "default": true, "omen_id": id})
	return result

static func magick_entries() -> Array:
	var result: Array = []
	for card_id: String in GameData.cards().keys():
		var card: Dictionary = GameData.card_def(card_id)
		if card.is_empty() or not is_magick_card_id(card_id):
			continue
		result.append({
			"id": magick_entry_id(card_id),
			"section": SECTION_MAGICKS,
			"title": str(card.get("name", card_id)),
			"card_id": card_id,
			"group": _card_element_group(card),
			"group_title": _card_element_group_title(card),
			"body": _card_entry_body(card_id, card)
		})
	return result

static func equipment_entries() -> Array:
	var result: Array = []
	for equipment_id_var: Variant in GameData.equipment_ids():
		var equipment_id: String = str(equipment_id_var)
		var item: Dictionary = GameData.equipment_def(equipment_id)
		if item.is_empty() or GameData.equipment_slot(equipment_id).is_empty():
			continue
		result.append({
			"id": equipment_entry_id(equipment_id),
			"section": SECTION_EQUIPMENT,
			"title": str(item.get("name", equipment_id)),
			"equipment_id": equipment_id,
			"group": GameData.equipment_slot(equipment_id),
			"group_title": str(EQUIPMENT_SLOT_TITLES.get(GameData.equipment_slot(equipment_id), GameData.equipment_slot(equipment_id).capitalize())),
			"body": _equipment_entry_body(equipment_id, item)
		})
	return result

static func equipment_light_vision_card_entries() -> Array:
	var result: Array = []
	for card_id: String in GameData.cards().keys():
		if not _is_equipment_light_vision_card_id(card_id):
			continue
		var card: Dictionary = GameData.card_def(card_id)
		var equipment_id: String = _first_equipment_id_for_card(card_id)
		var slot: String = GameData.equipment_slot(equipment_id)
		result.append({
			"id": equipment_card_entry_id(card_id),
			"section": SECTION_EQUIPMENT,
			"title": str(card.get("name", card_id)),
			"card_id": card_id,
			"equipment_id": equipment_id,
			"group": slot,
			"group_title": str(EQUIPMENT_SLOT_TITLES.get(slot, slot.capitalize())),
			"body": _card_entry_body(card_id, card)
		})
	return result

static func item_entries() -> Array:
	var result: Array = []
	for card_id_var: Variant in GameData.item_card_ids():
		var card_id: String = str(card_id_var)
		var card: Dictionary = GameData.card_def(card_id)
		if card.is_empty():
			continue
		result.append({
			"id": item_entry_id(card_id),
			"section": SECTION_ITEMS,
			"title": str(card.get("name", card_id)),
			"card_id": card_id,
			"body": _card_entry_body(card_id, card.merged({
				"description": str(card.get("description", "")).trim_prefix("Consume. "),
			}, true))
		})
	return result

static func character_entries() -> Array:
	var result: Array = []
	for npc_id: String in GameData.npcs().keys():
		var npc: Dictionary = GameData.npc_def(npc_id)
		if npc.is_empty():
			continue
		result.append({
			"id": character_entry_id(npc_id),
			"section": SECTION_CHARACTERS,
			"title": str(npc.get("name", npc_id)),
			"npc_id": npc_id,
			"body": _character_entry_body(npc_id, npc)
		})
	return result

static func magick_entry_id(card_id: String) -> String:
	return "magick:%s" % card_id

static func item_entry_id(card_id: String) -> String:
	return "item:%s" % card_id

static func equipment_entry_id(equipment_id: String) -> String:
	return "equipment:%s" % equipment_id

static func equipment_card_entry_id(card_id: String) -> String:
	return "equipment_card:%s" % card_id

static func character_entry_id(npc_id: String) -> String:
	return "character:%s" % npc_id

static func entry_map() -> Dictionary:
	var result: Dictionary = _entry_map_ref().duplicate(true)
	if DemoBuild.is_demo() and result.has("basic:run"):
		_apply_demo_run_definition(result["basic:run"])
	return result

static func _entry_map_ref() -> Dictionary:
	if not _entry_map_cache.is_empty():
		return _entry_map_cache
	var result: Dictionary = {}
	for entry_var: Variant in _entries_ref():
		if typeof(entry_var) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_var as Dictionary
		var entry_id: String = str(entry.get("id", ""))
		if not entry_id.is_empty():
			result[entry_id] = entry
	_entry_map_cache = result
	return _entry_map_cache

static func _entry_ids_ref() -> Array[String]:
	if not _entry_ids_cache.is_empty():
		return _entry_ids_cache
	for entry_var: Variant in _entries_ref():
		if typeof(entry_var) != TYPE_DICTIONARY:
			continue
		var entry_id: String = str((entry_var as Dictionary).get("id", ""))
		if not entry_id.is_empty():
			_entry_ids_cache.append(entry_id)
	return _entry_ids_cache

static func entry_def(entry_id: String) -> Dictionary:
	# Backlinks from the vrb-02 merge resolve to the new page. The mrk-01
	# move-only ids remain save aliases without a direct page.
	var key: String = entry_id if entry_id in MARKED_MOVE_DISCOVERY_IDS else _entry_alias(entry_id)
	var result: Dictionary = (_entry_map_ref().get(key, {}) as Dictionary).duplicate(true)
	if key == "basic:run" and DemoBuild.is_demo() and not result.is_empty():
		_apply_demo_run_definition(result)
	return result

static func _apply_demo_run_definition(entry: Dictionary) -> void:
	entry["body"][0] = Glossary.definition("run")

static func section_def(section_id: String) -> Dictionary:
	if _section_map_cache.is_empty():
		for section_var: Variant in data().get("sections", []):
			if typeof(section_var) != TYPE_DICTIONARY:
				continue
			var section: Dictionary = section_var as Dictionary
			var cached_section_id: String = str(section.get("id", ""))
			if not cached_section_id.is_empty():
				_section_map_cache[cached_section_id] = section
	return (_section_map_cache.get(section_id, {}) as Dictionary).duplicate(true)

static func default_entry_ids() -> Array[String]:
	return _copy_string_array(_default_entry_ids_ref())

static func _default_entry_ids_ref() -> Array[String]:
	if not _default_entry_ids_cache.is_empty():
		return _default_entry_ids_cache
	for entry_var: Variant in _entries_ref():
		if typeof(entry_var) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_var as Dictionary
		if bool(entry.get("default", false)):
			var entry_id: String = str(entry.get("id", ""))
			if not entry_id.is_empty():
				_default_entry_ids_cache.append(entry_id)
	return _default_entry_ids_cache

static func ensure_progression_state(progression: Dictionary) -> Dictionary:
	if progression.is_empty():
		return {}
	var next_progression: Dictionary = progression.duplicate(true)
	_ensure_progression_state_in_place(next_progression)
	return next_progression

static func ensure_run_state(run_state: Dictionary) -> Dictionary:
	var next_state: Dictionary = run_state.duplicate(true)
	_ensure_run_state_in_place(next_state)
	return next_state

static func _ensure_progression_state_in_place(progression: Dictionary) -> void:
	var unlocked_wanted: Dictionary = _entry_id_set(progression.get(UNLOCKED_KEY, []))
	_add_entry_ids_to_set(unlocked_wanted, _default_entry_ids_ref())
	var unlocked: Array[String] = _ordered_entry_ids_from_set(unlocked_wanted)
	progression[UNLOCKED_KEY] = _with_unknown_profile_ids(unlocked, progression.get(UNLOCKED_KEY, []))
	var unlocked_set: Dictionary = _entry_id_set(unlocked)
	var unread_set: Dictionary = _entry_id_set(progression.get(UNREAD_KEY, []))
	var filtered_unread: Array[String]
	for entry_id: String in _entry_ids_ref():
		if unread_set.has(entry_id) and unlocked_set.has(entry_id):
			filtered_unread.append(entry_id)
	progression[UNREAD_KEY] = _with_unknown_profile_ids(filtered_unread, progression.get(UNREAD_KEY, []))

static func _ensure_run_state_in_place(next_state: Dictionary) -> void:
	var unlocked: Array[String] = normalize_entry_ids(next_state.get(UNLOCKED_KEY, []))
	var progression: Dictionary = {}
	if typeof(next_state.get("progression", {})) == TYPE_DICTIONARY:
		progression = next_state.get("progression", {}) as Dictionary
		if not progression.is_empty():
			_ensure_progression_state_in_place(progression)
			next_state["progression"] = progression
			for entry_id: String in normalize_entry_ids(progression.get(UNLOCKED_KEY, [])):
				if not unlocked.has(entry_id):
					unlocked.append(entry_id)
	var has_unlocked_key: bool = next_state.has(UNLOCKED_KEY)
	for entry_id: String in _default_entry_ids_ref():
		if not unlocked.has(entry_id):
			unlocked.append(entry_id)
	if not has_unlocked_key:
		unlocked.append_array(entry_ids_for_run_state(next_state))
	unlocked = ordered_entry_ids(unlocked)
	next_state[UNLOCKED_KEY] = unlocked
	var unread: Array[String] = normalize_entry_ids(next_state.get(UNREAD_KEY, []))
	if not progression.is_empty():
		for entry_id: String in normalize_entry_ids(progression.get(UNREAD_KEY, [])):
			if not unread.has(entry_id):
				unread.append(entry_id)
	var filtered_unread: Array[String]
	var unlocked_set: Dictionary = _entry_id_set(unlocked)
	for entry_id: String in ordered_entry_ids(unread):
		if unlocked_set.has(entry_id):
			filtered_unread.append(entry_id)
	next_state[UNREAD_KEY] = filtered_unread
	# Older saves can still carry the retired notice field.
	next_state.erase(NOTICE_KEY)

static func unlock_entries(run_state: Dictionary, candidate_ids: Array) -> Dictionary:
	var next_state: Dictionary = run_state.duplicate(true)
	_ensure_run_state_in_place(next_state)
	var unlocked: Array[String] = normalize_entry_ids(next_state.get(UNLOCKED_KEY, []))
	var unread: Array[String] = normalize_entry_ids(next_state.get(UNREAD_KEY, []))
	var unlocked_set: Dictionary = _entry_id_set(unlocked)
	var unread_set: Dictionary = _entry_id_set(unread)
	var progression: Dictionary = {}
	var progression_unlocked: Array[String]
	var progression_unread: Array[String]
	var progression_unlocked_set: Dictionary = {}
	var progression_unread_set: Dictionary = {}
	if typeof(next_state.get("progression", {})) == TYPE_DICTIONARY:
		progression = next_state.get("progression", {}) as Dictionary
		if not progression.is_empty():
			progression_unlocked = _copy_string_values(progression.get(UNLOCKED_KEY, []))
			progression_unread = _copy_string_values(progression.get(UNREAD_KEY, []))
			progression_unlocked_set = _entry_id_set(progression_unlocked)
			progression_unread_set = _entry_id_set(progression_unread)
	var added: Array[String]
	var progression_changed: bool = false
	for entry_id: String in ordered_entry_ids(candidate_ids):
		var run_already_unlocked: bool = unlocked_set.has(entry_id)
		if not run_already_unlocked:
			unlocked.append(entry_id)
			unlocked_set[entry_id] = true
			if not unread_set.has(entry_id):
				unread.append(entry_id)
				unread_set[entry_id] = true
			added.append(entry_id)
		if not progression.is_empty() and not progression_unlocked_set.has(entry_id):
			progression_unlocked.append(entry_id)
			progression_unlocked_set[entry_id] = true
			progression_changed = true
			if not run_already_unlocked and not progression_unread_set.has(entry_id):
				progression_unread.append(entry_id)
				progression_unread_set[entry_id] = true
	next_state[UNLOCKED_KEY] = ordered_entry_ids(unlocked)
	next_state[UNREAD_KEY] = ordered_entry_ids(unread)
	if not progression.is_empty():
		progression[UNLOCKED_KEY] = _with_unknown_profile_ids(ordered_entry_ids(progression_unlocked), progression_unlocked)
		progression[UNREAD_KEY] = _with_unknown_profile_ids(ordered_entry_ids(progression_unread), progression_unread)
		next_state["progression"] = progression
	return {
		"state": next_state,
		"added": added,
		"progression_changed": progression_changed
	}

static func clear_unread(run_state: Dictionary) -> Dictionary:
	var next_state: Dictionary = run_state.duplicate(true)
	_ensure_run_state_in_place(next_state)
	next_state[UNREAD_KEY] = []
	if typeof(next_state.get("progression", {})) == TYPE_DICTIONARY:
		var progression: Dictionary = next_state.get("progression", {}) as Dictionary
		if not progression.is_empty():
			progression[UNREAD_KEY] = _with_unknown_profile_ids(_empty_string_array(), progression.get(UNREAD_KEY, []))
			next_state["progression"] = progression
	return next_state

static func notice_for_added_entries(entry_ids: Array) -> String:
	var ordered: Array[String] = ordered_entry_ids(entry_ids)
	if ordered.is_empty():
		return ""
	if ordered.size() == 1:
		var entry: Dictionary = _entry_map_ref().get(ordered[0], {}) as Dictionary
		return "Added %s entry to the Grimoire." % str(entry.get("title", "new"))
	return "Added %d entries to the Grimoire." % ordered.size()

static func entries_for_section(section_id: String, unlocked_ids: Array) -> Array[Dictionary]:
	var unlocked: Array[String] = normalize_entry_ids(unlocked_ids)
	var unlocked_set: Dictionary = _entry_id_set(unlocked)
	var result: Array[Dictionary]
	for entry_var: Variant in _entries_ref():
		if typeof(entry_var) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_var as Dictionary
		var entry_id: String = str(entry.get("id", ""))
		if unlocked_set.has(entry_id) and str(entry.get("section", "")) == section_id:
			result.append(entry_def(entry_id) if entry_id == "basic:run" and DemoBuild.is_demo() else entry.duplicate(true))
	return result

static func first_unlocked_entry_id_for_section(section_id: String, unlocked_ids: Array) -> String:
	var unlocked_set: Dictionary = _entry_id_set(normalize_entry_ids(unlocked_ids))
	for entry_var: Variant in _entries_ref():
		if typeof(entry_var) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_var as Dictionary
		var entry_id: String = str(entry.get("id", ""))
		if unlocked_set.has(entry_id) and str(entry.get("section", "")) == section_id:
			return entry_id
	return ""

static func section_has_unlocked_entries(section_id: String, unlocked_ids: Array) -> bool:
	return not first_unlocked_entry_id_for_section(section_id, unlocked_ids).is_empty()

static func normalize_entry_ids(value: Variant) -> Array[String]:
	if typeof(value) != TYPE_ARRAY:
		return _empty_string_array()
	return _ordered_entry_ids_from_set(_entry_id_set(value))

static func ordered_entry_ids(value: Variant) -> Array[String]:
	var wanted: Dictionary = {}
	if typeof(value) == TYPE_ARRAY:
		for id_var: Variant in value:
			var entry_id: String = str(id_var)
			if not entry_id.is_empty():
				wanted[entry_id] = true
	elif typeof(value) == TYPE_DICTIONARY:
		for id_var: Variant in (value as Dictionary).keys():
			var entry_id: String = str(id_var)
			if not entry_id.is_empty():
				wanted[entry_id] = true
	return _ordered_entry_ids_from_set(wanted)

static func _entry_id_set(value: Variant) -> Dictionary:
	var result: Dictionary = {}
	if typeof(value) != TYPE_ARRAY:
		return result
	for id_var: Variant in value:
		var entry_id: String = _entry_alias(str(id_var))
		if not entry_id.is_empty():
			result[entry_id] = true
	return result

const MARKED_MOVE_DISCOVERY_IDS: Array = ["keyword:icefall", "keyword:lob", "keyword:burrow", "keyword:erupt"]
const RETIRED_DISCOVERY_IDS: Array = [
	"keyword:surface", "keyword:surface_relocate", "keyword:cleanse",
	"keyword:skate", "keyword:fireproof", "keyword:surface_convert",
	"keyword:all_enemies", "keyword:turns", "keyword:quicken", "keyword:next_attack",
	"keyword:surface_consume", "combat:cleanse", "combat:sweeping_strikes",
]


static func _entry_alias(entry_id: String) -> String:
	if entry_id in RETIRED_DISCOVERY_IDS: return ""
	if entry_id == "combat:lightning_strikes": return "keyword:marked"
	if not entry_id.begins_with("keyword:"): return entry_id
	var term: String = Glossary.canonical_id(entry_id.trim_prefix("keyword:"))
	if term == "outcrop": return "combat:outcrops"
	if term == "swap": return "combat:swap"
	return "keyword:" + term

# Unknown discoveries remain in the profile. The run catalog and all displayed
# counts use normalize_entry_ids, which only exposes known entries.
static func retain_unknown_profile_ids(target: Dictionary, profile: Dictionary) -> void:
	if target.is_empty() or profile.is_empty():
		return
	for key: String in [UNLOCKED_KEY, UNREAD_KEY]:
		target[key] = _with_unknown_profile_ids(normalize_entry_ids(target.get(key, [])), profile.get(key, []))

static func _with_unknown_profile_ids(known: Array[String], stored: Variant) -> Array[String]:
	if stored is Array:
		var catalog: Dictionary = _entry_map_ref()
		for value: Variant in stored:
			var id: String = str(value)
			var canonical: String = _entry_alias(id)
			if not canonical.is_empty() and not catalog.has(canonical) and not known.has(id):
				known.append(id)
	return known

static func _add_entry_ids_to_set(target: Dictionary, values: Variant) -> void:
	if typeof(values) != TYPE_ARRAY:
		return
	for id_var: Variant in values:
		var entry_id: String = str(id_var)
		if not entry_id.is_empty():
			target[entry_id] = true

static func _ordered_entry_ids_from_set(wanted: Dictionary) -> Array[String]:
	var result: Array[String]
	for entry_id: String in _entry_ids_ref():
		if wanted.has(entry_id):
			result.append(entry_id)
	return result

static func _copy_string_array(source: Array[String]) -> Array[String]:
	var result: Array[String]
	result.append_array(source)
	return result

static func _empty_string_array() -> Array[String]:
	var result: Array[String]
	return result

static func _copy_string_values(source: Variant) -> Array[String]:
	var result: Array[String]
	if typeof(source) != TYPE_ARRAY:
		return result
	for value: Variant in source:
		result.append(str(value))
	return result

static func entry_ids_for_card_ids(card_ids: Variant) -> Array[String]:
	if typeof(card_ids) != TYPE_ARRAY:
		return _empty_string_array()
	var wanted: Dictionary = {}
	_collect_entry_ids_for_card_ids(card_ids, wanted)
	return _ordered_entry_ids_from_set(wanted)

static func entry_ids_for_card_id(card_id: String) -> Array[String]:
	return _copy_string_values(_entry_ids_for_card_id_ref(card_id))

static func _entry_ids_for_card_id_ref(card_id: String, legacy_starter: bool = false) -> Array:
	var cache_key: String = "legacy:" + card_id if legacy_starter and GameData.LegacyStarterCards.DEFINITIONS.has(card_id) else card_id
	if _card_entry_ids_cache.has(cache_key):
		return _card_entry_ids_cache[cache_key]
	var card: Dictionary = GameData.card_def(card_id, legacy_starter)
	if card.is_empty():
		_card_entry_ids_cache[cache_key] = []
		return []
	var wanted: Dictionary = {}
	if GameData.card_is_item(card_id):
		wanted[item_entry_id(card_id)] = true
	elif is_magick_card_id(card_id):
		wanted[magick_entry_id(card_id)] = true
	elif _is_equipment_light_vision_card_id(card_id):
		wanted[equipment_card_entry_id(card_id)] = true
	_collect_entry_ids_for_card_def(card, wanted)
	var result: Array[String] = _ordered_entry_ids_from_set(wanted)
	_card_entry_ids_cache[cache_key] = result
	return result

static func _collect_entry_ids_for_card_ids(card_ids: Variant, wanted: Dictionary, legacy_starter: bool = false) -> void:
	if typeof(card_ids) != TYPE_ARRAY:
		return
	for card_id_var: Variant in card_ids:
		_add_entry_ids_to_set(wanted, _entry_ids_for_card_id_ref(str(card_id_var), legacy_starter))

static func entry_ids_for_equipment_ids(equipment_ids: Variant) -> Array[String]:
	if typeof(equipment_ids) != TYPE_ARRAY:
		return _empty_string_array()
	var wanted: Dictionary = {}
	_collect_entry_ids_for_equipment_ids(equipment_ids, wanted)
	return _ordered_entry_ids_from_set(wanted)

static func entry_ids_for_equipment_id(equipment_id: String) -> Array[String]:
	return _copy_string_values(_entry_ids_for_equipment_id_ref(equipment_id))

static func _entry_ids_for_equipment_id_ref(equipment_id: String, legacy_starter: bool = false) -> Array:
	var cache_key: String = "legacy:" + equipment_id if legacy_starter else equipment_id
	if _equipment_entry_ids_cache.has(cache_key):
		return _equipment_entry_ids_cache[cache_key]
	if GameData.equipment_def(equipment_id).is_empty() or GameData.equipment_slot(equipment_id).is_empty():
		_equipment_entry_ids_cache[cache_key] = []
		return []
	var wanted: Dictionary = {}
	wanted[equipment_entry_id(equipment_id)] = true
	for card_id_var: Variant in GameData.equipment_cards(equipment_id):
		for entry_id_var: Variant in _entry_ids_for_card_id_ref(str(card_id_var), legacy_starter):
			var entry_id: String = str(entry_id_var)
			if entry_id.begins_with("magick:") or entry_id.begins_with("item:"):
				continue
			wanted[entry_id] = true
	var result: Array[String] = _ordered_entry_ids_from_set(wanted)
	_equipment_entry_ids_cache[cache_key] = result
	return result

static func _collect_entry_ids_for_equipment_ids(equipment_ids: Variant, wanted: Dictionary, legacy_starter: bool = false) -> void:
	if typeof(equipment_ids) != TYPE_ARRAY:
		return
	for equipment_id_var: Variant in equipment_ids:
		_add_entry_ids_to_set(wanted, _entry_ids_for_equipment_id_ref(str(equipment_id_var), legacy_starter))

static func entry_ids_for_npc_ids(npc_ids: Variant) -> Array[String]:
	if typeof(npc_ids) != TYPE_ARRAY:
		return _empty_string_array()
	var wanted: Dictionary = {}
	for npc_id_var: Variant in npc_ids:
		var npc_id: String = str(npc_id_var)
		if GameData.npc_def(npc_id).is_empty():
			continue
		var entry_id: String = character_entry_id(npc_id)
		wanted[entry_id] = true
	return _ordered_entry_ids_from_set(wanted)

static func entry_ids_for_card_def(card: Dictionary) -> Array[String]:
	var wanted: Dictionary = {}
	_collect_entry_ids_for_card_def(card, wanted)
	return _ordered_entry_ids_from_set(wanted)

static func _collect_entry_ids_for_card_def(card: Dictionary, wanted: Dictionary) -> void:
	_collect_glossary_keyword("element_" + GameData.card_element_from_def(card), wanted)
	if bool(card.get("burn", false)):
		wanted["keyword:exhaust"] = true
	if bool(card.get("consume_on_play", false)):
		wanted["keyword:item"] = true
	if bool(card.get("flurry", false)):
		wanted["keyword:flurry"] = true
	if int(card.get("health_cost", 0)) > 0:
		wanted["keyword:health"] = true
	# Card-level keywords, plus whatever their bonus mods/appended actions use.
	for keyword_field: String in ["follow_up", "empower"]:
		var keyword_spec: Variant = card.get(keyword_field, null)
		if typeof(keyword_spec) != TYPE_DICTIONARY or (keyword_spec as Dictionary).is_empty():
			continue
		wanted["keyword:%s" % keyword_field] = true
		_collect_nested_action_entry_ids((keyword_spec as Dictionary).get("mods", []), wanted)
		_collect_entry_ids_for_actions((keyword_spec as Dictionary).get("append", []), wanted)
		var keyword_cost: Dictionary = (keyword_spec as Dictionary).get("cost", {}) as Dictionary
		if bool(keyword_cost.get("exhaust", false)):
			wanted["keyword:exhaust"] = true
		if int(keyword_cost.get("health", 0)) > 0:
			wanted["keyword:health"] = true
	if typeof(card.get("rite", null)) == TYPE_DICTIONARY and not (card["rite"] as Dictionary).is_empty():
		wanted["keyword:rite"] = true
		_collect_rite_entry_ids((card["rite"] as Dictionary).get("effects", []), wanted)
	_collect_entry_ids_for_actions(card.get("actions", []), wanted)

# A Rite's lasting effects teach the rules they lean on (spec/card_keywords_wave3.md).
static func _collect_rite_entry_ids(effects: Variant, wanted: Dictionary) -> void:
	if typeof(effects) != TYPE_ARRAY:
		return
	for effect_var: Variant in effects:
		if typeof(effect_var) != TYPE_DICTIONARY:
			continue
		var effect: Dictionary = effect_var
		match str(effect.get("type", "")):
			"thorns":
				wanted["keyword:retaliate"] = true
			"status_applied_reward":
				var status_entry: String = str(ACTION_FIELD_ENTRY_IDS.get(str(effect.get("status", "")), ""))
				if not status_entry.is_empty():
					wanted[status_entry] = true
			"independent_movement_bonus":
				wanted["keyword:move"] = true
			"forced_movement_bonus":
				for entry_id: String in ["keyword:push", "keyword:pull", "keyword:collision"]:
					wanted[entry_id] = true
			"player_light_aura":
				wanted["keyword:illuminate"] = true
			"target_state_action_mod":
				if bool((effect.get("conditions", {}) as Dictionary).get("target_in_light", false)):
					wanted["keyword:illuminate"] = true
		_collect_surface_entry_ids(str(effect.get("surface", "")), wanted)
		_collect_entry_ids_for_actions(effect.get("rewards", []), wanted)
		_collect_nested_action_entry_ids(effect, wanted)

static func entry_ids_for_enemy_types(enemy_types: Variant) -> Array[String]:
	if typeof(enemy_types) != TYPE_ARRAY:
		return _empty_string_array()
	var wanted: Dictionary = {}
	for enemy_type_var: Variant in enemy_types:
		_add_entry_ids_to_set(wanted, _entry_ids_for_enemy_type_ref(str(enemy_type_var)))
	return _ordered_entry_ids_from_set(wanted)

static func _entry_ids_for_enemy_type_ref(enemy_type: String) -> Array:
	if _enemy_type_entry_ids_cache.has(enemy_type):
		return _enemy_type_entry_ids_cache.get(enemy_type, []) as Array
	var wanted: Dictionary = {}
	wanted["enemy:%s" % enemy_type] = true
	var areas = preload("res://scripts/boss_area_rules.gd")
	for move: String in areas.MOVES.get(enemy_type, []):
		if not (areas.RELATIVE.get(enemy_type, []) as Array).has(move): wanted["keyword:marked"] = true
	_collect_entry_ids_for_enemy_def(GameData.enemy_def(enemy_type), wanted)
	var result: Array[String] = _ordered_entry_ids_from_set(wanted)
	_enemy_type_entry_ids_cache[enemy_type] = result
	return result

static func entry_ids_for_enemy_def(enemy: Dictionary) -> Array[String]:
	var wanted: Dictionary = {}
	_collect_entry_ids_for_enemy_def(enemy, wanted)
	return _ordered_entry_ids_from_set(wanted)

static func _collect_entry_ids_for_enemy_def(enemy: Dictionary, wanted: Dictionary) -> void:
	if str(enemy.get("battlefield_instance", "")) == "tharokh":
		wanted["combat:worldspines"] = true
	for field: String in ENEMY_TRAIT_ENTRY_IDS:
		if bool(enemy.get(field, false)):
			wanted[ENEMY_TRAIT_ENTRY_IDS[field]] = true
	for intent_var: Variant in enemy.get("intents", []):
		if typeof(intent_var) != TYPE_DICTIONARY:
			continue
		var intent: Dictionary = intent_var as Dictionary
		_collect_entry_ids_for_actions(intent.get("actions", []), wanted)

static func entry_ids_for_combat_state(combat_state: Dictionary) -> Array[String]:
	var wanted: Dictionary = {}
	var legacy_starter: bool = bool(combat_state.get(GameData.LEGACY_STARTER_CARDS_KEY, false))
	if has_upheaval_rule(combat_state):
		wanted["keyword:upheaval"] = true
	for tile: Vector2i in BoardSurfaces.tiles(combat_state):
		_collect_surface_entry_ids(BoardSurfaces.element_at(combat_state, tile), wanted)
		if BoardSurfaces.has_rubble(combat_state, tile): _collect_surface_entry_ids("rubble", wanted)
	var umbra: Dictionary = combat_state.get("umbra", {}) as Dictionary
	var umbra_stage: String = str(umbra.get("stage", "clear"))
	if not umbra_stage.is_empty() and umbra_stage != "clear":
		wanted["combat:umbra"] = true
	if umbra_stage == "eclipse":
		wanted["keyword:eclipse"] = true
	if not (combat_state.get("traps", []) as Array).is_empty():
		wanted["combat:traps"] = true
	var enemy_types_seen: Dictionary = {}
	for enemy_var: Variant in combat_state.get("enemies", []):
		if typeof(enemy_var) != TYPE_DICTIONARY:
			continue
		var enemy: Dictionary = enemy_var as Dictionary
		var enemy_type: String = str(enemy.get("type", ""))
		if enemy_type.is_empty() or enemy_types_seen.has(enemy_type):
			continue
		enemy_types_seen[enemy_type] = true
		_add_entry_ids_to_set(wanted, _entry_ids_for_enemy_type_ref(enemy_type))
	var equipment_ids: Array = []
	for loot_var: Variant in combat_state.get("loot", []):
		if typeof(loot_var) != TYPE_DICTIONARY:
			continue
		var loot: Dictionary = loot_var as Dictionary
		if str(loot.get("kind", "")) != "equipment" or not bool(loot.get("claimed", false)) or str(loot.get("resolution", "")) == "missed":
			continue
		var loot_equipment_id: String = str(loot.get("equipment_id", ""))
		if not loot_equipment_id.is_empty():
			equipment_ids.append(loot_equipment_id)
	equipment_ids.append_array(combat_state.get("collected_equipment", []))
	_collect_entry_ids_for_equipment_ids(equipment_ids, wanted, legacy_starter)
	var deck: Dictionary = combat_state.get("deck", {}) as Dictionary
	for pile_name: String in ["hand", "draw", "discard", "burned", "consumed"]:
		_collect_entry_ids_for_card_ids(deck.get(pile_name, []), wanted, legacy_starter)
	return _ordered_entry_ids_from_set(wanted)

static func has_upheaval_rule(combat_state: Dictionary) -> bool:
	return str(combat_state.get("battlefield_rule", {}).get("rule", "")) == "upheaval"

static func entry_ids_for_run_state(run_state: Dictionary) -> Array[String]:
	var wanted: Dictionary = {}
	var legacy_starter: bool = bool(run_state.get(GameData.LEGACY_STARTER_CARDS_KEY, false))
	for card_list_key: String in ["deck_cards", "reward_cards", "attuned_magic_cards", "magic_inventory", "item_inventory", "equipped_items"]:
		_collect_entry_ids_for_card_ids(run_state.get(card_list_key, []), wanted, legacy_starter)
	var equipment_ids: Array = []
	equipment_ids.append_array(run_state.get("collected_equipment", []))
	equipment_ids.append_array(run_state.get("equipment_inventory", []))
	for equipment_id_var: Variant in (run_state.get("equipped_equipment", {}) as Dictionary).values():
		equipment_ids.append(equipment_id_var)
	_collect_entry_ids_for_equipment_ids(equipment_ids, wanted, legacy_starter)
	var current_room: Dictionary = _current_room_metadata(run_state)
	var npc_ids: Array = []
	for npc_var: Variant in current_room.get("npcs", []):
		if typeof(npc_var) != TYPE_DICTIONARY:
			continue
		var npc_id: String = str((npc_var as Dictionary).get("id", ""))
		if not npc_id.is_empty():
			npc_ids.append(npc_id)
	_add_entry_ids_to_set(wanted, entry_ids_for_npc_ids(npc_ids))
	var pending_reward: Dictionary = run_state.get("pending_reward", {}) as Dictionary
	_collect_entry_ids_for_card_ids(pending_reward.get("cards", []), wanted, legacy_starter)
	for offer_id_var: Variant in _current_merchant_offer_ids(run_state):
		var offer_id: String = str(offer_id_var)
		var offer_entries: Array = _entry_ids_for_equipment_id_ref(offer_id, legacy_starter) if not GameData.equipment_def(offer_id).is_empty() else _entry_ids_for_card_id_ref(offer_id, legacy_starter)
		_add_entry_ids_to_set(wanted, offer_entries)
	var combat_state: Dictionary = run_state.get("combat_state", {}) as Dictionary
	_add_entry_ids_to_set(wanted, entry_ids_for_combat_state(combat_state))
	return _ordered_entry_ids_from_set(wanted)

static func entry_ids_for_actions(actions: Variant) -> Array[String]:
	var wanted: Dictionary = {}
	_collect_entry_ids_for_actions(actions, wanted)
	return _ordered_entry_ids_from_set(wanted)

static func _collect_entry_ids_for_actions(actions: Variant, wanted: Dictionary) -> void:
	if typeof(actions) != TYPE_ARRAY:
		return
	for action_var: Variant in actions:
		if typeof(action_var) != TYPE_DICTIONARY:
			continue
		var action: Dictionary = action_var as Dictionary
		var action_type: String = str(action.get("type", ""))
		if preload("res://scripts/boss_area_rules.gd").marked(action): wanted["keyword:marked"] = true
		# Reuse authored aliases and the same concept identity shown by the
		# card/intent, including self_flag stances and text-only Outcrops.
		_collect_glossary_keyword(action_type, wanted)
		_collect_glossary_keyword(ActionIcons.action_icon_key(action), wanted)
		var type_entry: String = str(ACTION_TYPE_ENTRY_IDS.get(action_type, ""))
		if not type_entry.is_empty():
			wanted[type_entry] = true
		for extra_entry: Variant in ACTION_TYPE_EXTRA_ENTRY_IDS.get(action_type, []):
			wanted[str(extra_entry)] = true
		if action_type == "terrain_burst" and action.get("guardian_kind") == "crag_outcrop":
			wanted["combat:outcrops"] = true
		if action_type == "all_enemies" and str(action.get("selector", "")) == "on_ice":
			_collect_surface_entry_ids("ice", wanted)
		_collect_surface_entry_ids(str(action.get("surface", "")), wanted)
		for surface_field: String in ["trail_surface", "origin_surface", "consume_center"]:
			_collect_surface_entry_ids(str(action.get(surface_field, "")), wanted)
		_collect_surface_entry_ids(str(action.get("surface_ring", "")), wanted)
		# pla-06: "On Ice: also Stagger N" teaches Ice and Stagger.
		var ground_bonus: Dictionary = action.get("surface_bonus", {}) as Dictionary if typeof(action.get("surface_bonus", null)) == TYPE_DICTIONARY else {}
		if not ground_bonus.is_empty():
			_collect_surface_entry_ids(str(ground_bonus.get("surface", "")), wanted)
			if int(ground_bonus.get("stagger", 0)) > 0:
				wanted["keyword:stagger"] = true
		if int(action.get("illuminate_radius", 0)) > 0:
			wanted["keyword:illuminate"] = true
		# Per-hit state and scale bonuses teach the condition they read.
		for bonus_var: Variant in (action.get("state_bonus", []) if typeof(action.get("state_bonus", [])) == TYPE_ARRAY else []):
			if typeof(bonus_var) != TYPE_DICTIONARY:
				continue
			match str((bonus_var as Dictionary).get("state", "")):
				"light":
					wanted["keyword:illuminate"] = true
		if typeof(action.get("scale_bonus", null)) == TYPE_DICTIONARY:
			match str((action["scale_bonus"] as Dictionary).get("per", "")):
				"stoneskin":
					wanted["keyword:stoneskin"] = true
				"tiles_moved":
					wanted["keyword:move"] = true
		if action_type == "summon_minions":
			var minion_type: String = str(action.get("minion_type", ""))
			var minion_entry: String = "enemy:%s" % minion_type
			if not minion_type.is_empty():
				wanted[minion_entry] = true
		for field_name: String in ACTION_FIELD_ENTRY_IDS.keys():
			if not action.has(field_name) or not _truthy_value(action.get(field_name)):
				continue
			var field_entry: String = str(ACTION_FIELD_ENTRY_IDS.get(field_name, ""))
			if not field_entry.is_empty():
				wanted[field_entry] = true
		_collect_nested_action_entry_ids(action, wanted)

static func _collect_glossary_keyword(concept: String, wanted: Dictionary) -> void:
	var term: Dictionary = Glossary.lookup(concept)
	if not term.is_empty():
		# The final catalog ordering discards terms without a keyword entry.
		wanted["keyword:" + str(term["id"])] = true

static func _entry_ids_for_nested_action_values(value: Variant) -> Array[String]:
	var wanted: Dictionary = {}
	_collect_nested_action_entry_ids(value, wanted)
	return _ordered_entry_ids_from_set(wanted)

static func _collect_nested_action_entry_ids(value: Variant, wanted: Dictionary) -> void:
	match typeof(value):
		TYPE_DICTIONARY:
			for key_var: Variant in (value as Dictionary).keys():
				var key: String = str(key_var)
				var nested_value: Variant = (value as Dictionary).get(key_var)
				if key == "surface" and typeof(nested_value) == TYPE_STRING:
					_collect_surface_entry_ids(str(nested_value), wanted)
				var field_entry: String = str(ACTION_FIELD_ENTRY_IDS.get(key, ""))
				if not field_entry.is_empty() and _truthy_value(nested_value):
					wanted[field_entry] = true
				_collect_nested_action_entry_ids(nested_value, wanted)
			# Push and Pull always teach Collision: stopped forced movement collides.
			for entry_id: String in LINKED_ENTRY_IDS:
				if wanted.has(entry_id):
					for linked_id: String in LINKED_ENTRY_IDS[entry_id]:
						wanted[linked_id] = true
		TYPE_ARRAY:
			for item_var: Variant in value:
				_collect_nested_action_entry_ids(item_var, wanted)

static func _current_merchant_offer_ids(run_state: Dictionary) -> Array:
	var room: Dictionary = _current_room_metadata(run_state)
	var result: Array = []
	for item_var: Variant in room.get(MERCHANT_STOCK_KEY, []):
		var item_id: String = str(item_var)
		if item_id.is_empty() or result.has(item_id):
			continue
		if not GameData.card_def(item_id).is_empty() or not GameData.equipment_def(item_id).is_empty():
			result.append(item_id)
	return result

static func _current_room_metadata(run_state: Dictionary) -> Dictionary:
	var rooms: Dictionary = run_state.get("rooms", {}) as Dictionary
	var coord: Vector2i = run_state.get("current_room", Vector2i.ZERO)
	var key: String = "%d,%d" % [coord.x, coord.y]
	return rooms.get(key, {}) as Dictionary

static func _card_entry_body(card_id: String, card: Dictionary) -> Array:
	var body: Array = []
	var description: String = str(card.get("description", "")).strip_edges()
	if not description.is_empty():
		body.append(description)
	var is_rite: bool = typeof(card.get("rite", null)) == TYPE_DICTIONARY and not (card["rite"] as Dictionary).is_empty()
	if CardFaces.spec_for(card_id).get("compact_grimoire", false):
		if is_rite:
			body.append(Glossary.definition("rite"))
		return body
	var facts: Array = []
	var rarity: String = str(GameData.card_rarity_from_def(card)).capitalize()
	if not rarity.is_empty():
		facts.append("Rarity: %s" % rarity)
	var element: String = str(GameData.card_element_from_def(card))
	if not element.is_empty() and element != "none":
		facts.append("Element: %s" % element.capitalize())
	if card.has("time"):
		facts.append("Time: %d" % int(card.get("time", 0)))
	if int(card.get("health_cost", 0)) > 0:
		facts.append("Lose %d Health" % int(card.get("health_cost", 0)))
	if not facts.is_empty():
		body.append(". ".join(facts) + ".")
	var notes: Array = []
	if is_rite:
		notes.append(Glossary.definition("rite").trim_suffix("."))
	elif bool(card.get("burn", false)):
		notes.append("Exhausts for the rest of combat after use")
	if bool(card.get("consume_on_play", false)):
		notes.append(Glossary.definition("item").trim_suffix("."))
	if bool(card.get("flurry", false)):
		notes.append("Spends every current Card Play; repeats actions and Health cost per play, but pays Time once")
	if typeof(card.get("follow_up", null)) == TYPE_DICTIONARY:
		notes.append("Follow-up: gains its bonus when another card was already played this turn")
	if typeof(card.get("empower", null)) == TYPE_DICTIONARY and not description.contains("Empower for "):
		var empower: String = str(ActionIcons.empower_copy(card)["card_tooltip"]).get_slice("\n", 1)
		notes.append(empower.trim_suffix("."))
	if bool(card.get("starter", false)):
		notes.append("Starter card")
	elif bool(card.get("reward_pool", true)):
		notes.append("Can appear as a card reward")
	if not notes.is_empty():
		body.append(". ".join(notes) + ".")
	return body

static func _equipment_entry_body(equipment_id: String, item: Dictionary) -> Array:
	var body: Array = []
	var description: String = str(item.get("description", "")).strip_edges()
	if not description.is_empty():
		body.append(description)
	var slot_label: String = _equipment_slot_singular(GameData.equipment_slot(equipment_id))
	var rarity: String = GameData.equipment_rarity(equipment_id).capitalize()
	var card_count: int = GameData.equipment_cards(equipment_id).size()
	body.append("%s %s equipment. Adds %d card%s to the deck while equipped." % [
		rarity,
		slot_label,
		card_count,
		"" if card_count == 1 else "s"
	])
	return body

static func _character_entry_body(npc_id: String, npc: Dictionary) -> Array:
	var predefined: Array = (CHARACTER_BODIES.get(npc_id, []) as Array).duplicate(true)
	if not predefined.is_empty():
		return predefined
	var dialogue: Array = npc.get("default_dialogue", [])
	if not dialogue.is_empty():
		return ["NPC encountered in the labyrinth.", "Default dialogue lines: %d." % dialogue.size()]
	return ["NPC encountered in the labyrinth."]

static func _card_element_group(card: Dictionary) -> String:
	var element: String = str(GameData.card_element_from_def(card))
	return element if ELEMENT_TITLES.has(element) else "none"

static func _card_element_group_title(card: Dictionary) -> String:
	var group: String = _card_element_group(card)
	return str(ELEMENT_TITLES.get(group, group.capitalize()))

static func _equipment_slot_singular(slot: String) -> String:
	match slot:
		"weapon":
			return "weapon"
		"offhand":
			return "offhand"
		"armor":
			return "armor"
		"boots":
			return "boots"
		"trinket":
			return "trinket"
	return "gear"

static func is_magick_card_id(card_id: String) -> bool:
	if card_id.is_empty() or GameData.card_is_item(card_id):
		return false
	var card: Dictionary = GameData.card_def(card_id)
	if card.is_empty():
		return false
	if GameData.starting_magic_cards().has(card_id):
		return true
	return bool(card.get("reward_pool", true))

static func _is_equipment_light_vision_card_id(card_id: String) -> bool:
	var card: Dictionary = GameData.card_def(card_id)
	return not card.is_empty() and bool(card.get("light_vision_family", false)) and not is_magick_card_id(card_id) and not _first_equipment_id_for_card(card_id).is_empty()

static func _first_equipment_id_for_card(card_id: String) -> String:
	for equipment_id_var: Variant in GameData.equipment_ids():
		var equipment_id: String = str(equipment_id_var)
		if GameData.equipment_cards(equipment_id).has(card_id):
			return equipment_id
	return ""

static func _truthy_value(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return bool(value)
		TYPE_INT:
			return int(value) != 0
		TYPE_FLOAT:
			return not is_zero_approx(float(value))
		TYPE_STRING:
			return not str(value).is_empty()
		TYPE_NIL:
			return false
	return true

static func _collect_surface_entry_ids(kind: String, wanted: Dictionary) -> void:
	if kind not in ["fire", "ice", "electrified", "rubble"]: return
	wanted["keyword:surface_" + kind] = true
	if kind == "ice": wanted["keyword:expose"] = true
