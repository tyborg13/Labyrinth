extends RefCounted
class_name GameData

const TypedArrays = preload("res://scripts/typed_arrays.gd")
const Difficulty = preload("res://scripts/difficulty_tier_rules.gd")
const DragonTrophyRules = preload("res://scripts/dragon_trophy_rules.gd")
const DefenseRelicRules = preload("res://scripts/defense_relic_rules.gd")
const ItemRelicRules = preload("res://scripts/item_relic_rules.gd")
const RiteRules = preload("res://scripts/rite_rules.gd")
const TempoRules = preload("res://scripts/tempo_rules.gd")
const SurfaceVarietyRules = preload("res://scripts/surface_variety_relic_rules.gd")
const TempoRelicRules = preload("res://scripts/tempo_relic_rules.gd")

const ElementData = preload("res://scripts/element_data.gd")

const BALANCE_REVISION: String = "pla_rollout_2026_11"

const CARDS_PATH: String = "res://data/cards.json"
const ENEMIES_PATH: String = "res://data/enemies.json"
const EQUIPMENT_PATH: String = "res://data/equipment.json"
const NPCS_PATH: String = "res://data/npcs.json"
const EVENTS_PATH: String = "res://data/events.json"
const RELICS_PATH: String = "res://data/relics.json"
const SCAVENGER_PRICES_PATH: String = "res://data/scavenger_prices.json"
const UPGRADES_PATH: String = "res://data/upgrades.json"
const PROGRESSION_LEVELS_PATH: String = "res://data/progression_levels.json"
## Combat values are authored and resolved in the same natural, player-facing units.
## Keep the compatibility helper names below so older callers and tests do not need
## to reintroduce a second unit system.
const FIXED_POINT_SCALE: int = 1
const LEGACY_FIXED_POINT_SCALE: int = 10
const ATTACK_ACTION_TYPES: Array = ["melee", "ranged", "aoe", "push", "pull", "detonate"]
const FIXED_POINT_ATTACK_ACTION_TYPES: Array = [
	"melee", "ranged", "aoe", "push", "pull", "lightning_strikes",
	"terrain_burst", "detonate", "detonate_cinders", "gale_force", "umbra_eclipse"
]
const STATUS_UPGRADE_FIELDS: Array = ["expose"]
const SURFACE_KINDS: Array = ["fire", "ice", "electrified", "rubble"]
const LEGACY_PROGRESSION_STAT_IDS = [
	"might",
	"dexterity",
	"agility",
	"vigor",
	"guard",
	"focus",
	"fire_magick",
	"ice_magick",
	"lightning_magick",
	"air_magick",
	"earth_magick"
]
const FIXED_RELIC_STAT_BONUS_KEYS: Array[String] = Array([
	"max_hp",
	"start_combat_block",
	"start_combat_stoneskin",
	"first_attack_bonus"
], TYPE_STRING, "", null)
const RELIC_RARITY_ACCENTS := {
	"common": "#8f9499",
	"rare": "#4b84d8",
	"epic": "#9b62d6",
	"legendary": "#d9862f"
}
const RELIC_RARITY_OFFER_WEIGHTS := {
	"common": 10,
	"rare": 8,
	"epic": 6,
	"legendary": 5
}
const CARD_RARITY_TIERS: Array[String] = Array(["common", "rare", "epic", "legendary"], TYPE_STRING, "", null)
const EQUIPMENT_SLOTS: Array[String] = Array(["weapon", "offhand", "armor", "boots", "trinket"], TYPE_STRING, "", null)
const ITEM_LOADOUT_LIMIT: int = 2
const UMBRA_REWARD_EQUIPMENT_ID: String = "cracked_lantern"
const LEGACY_STARTER_CARDS_KEY: String = "legacy_starter_cards"
const LegacyStarterCards = preload("res://scripts/legacy_starter_cards.gd")
const STARTING_MAGIC_CARDS: Array[String] = Array([
	"pale_spark",
	"dull_bolt",
	"waning_pulse",
	"buffet"
], TYPE_STRING, "", null)
const LEGACY_STARTING_MAGIC_CARDS: Array[String] = Array([
	"pale_spark",
	"pale_spark",
	"dull_bolt",
	"dull_bolt",
	"waning_pulse",
	"waning_pulse"
], TYPE_STRING, "", null)
const STARTING_EQUIPMENT_BY_SLOT := {
	"weapon": "training_sword",
	"offhand": "splintered_shield",
	"armor": "patched_cloak",
	"boots": "skirmisher_boots",
	"trinket": ""
}

static var _cache: Dictionary = {}

static func cards() -> Dictionary:
	return _load_json_dict(CARDS_PATH)

static func scavenger_prices() -> Dictionary:
	return _load_json_dict(SCAVENGER_PRICES_PATH)

static func enemies() -> Dictionary:
	if _cache.has(ENEMIES_PATH):
		return _cache[ENEMIES_PATH]
	var catalog: Dictionary = _load_json_dict(ENEMIES_PATH)
	# Presentation profiles may own the scale. Keep the resolved field on the
	# catalog so lineup, framing and other metadata readers share the value.
	const Presentation = preload("res://scripts/actor_presentation.gd")
	for unit_type: String in Presentation.PROFILES:
		if catalog.has(unit_type) and Presentation.PROFILES[unit_type].has("art_scale"):
			catalog[unit_type]["art_scale"] = Presentation.art_scale(unit_type)
	return catalog

static func equipment() -> Dictionary:
	return _load_json_dict(EQUIPMENT_PATH)

static func npcs() -> Dictionary:
	return _load_json_dict(NPCS_PATH)

static func relics() -> Dictionary:
	return _load_json_dict(RELICS_PATH)

static func events() -> Dictionary:
	return _load_json_dict(EVENTS_PATH).get("events", {})

static func event_def(id: String) -> Dictionary:
	return events().get(id, {})

static func omen_def(id: String) -> Dictionary:
	var definition: Dictionary = omens().get(id, {})
	if id == "hunted" and not definition.is_empty():
		definition = definition.duplicate(false)
		definition["description"] = str(definition["description"]).format({"starter_cap": Difficulty.MAX_STARTERS})
	return definition

static func omens() -> Dictionary:
	return _load_json_dict(EVENTS_PATH).get("omens", {})

static func upgrades() -> Dictionary:
	return _load_json_dict(UPGRADES_PATH)

static func progression_levels() -> Dictionary:
	return _load_json_dict(PROGRESSION_LEVELS_PATH)

static func card_def(card_id: String, legacy_starter: bool = false) -> Dictionary:
	return _scale_card_fixed_point(_printed_card_def(card_id, legacy_starter))

static func _printed_card_def(card_id: String, legacy_starter: bool) -> Dictionary:
	var card: Dictionary = _raw_card_def(card_id)
	if legacy_starter:
		card.merge(_duplicate_dict(LegacyStarterCards.DEFINITIONS.get(card_id, {})), true)
	return card

static func card_def_with_upgrades(card_id: String, card_upgrades: Dictionary) -> Dictionary:
	var entry: Variant = card_upgrades.get(card_id, "")
	if typeof(entry) == TYPE_ARRAY:
		return card_def_with_card_mods(card_id, {card_id: entry})
	var upgrade_id: String = str(entry)
	if not upgrade_id.is_empty():
		var upgraded: Dictionary = upgraded_card_def(upgrade_id)
		return upgraded if not upgraded.is_empty() else card_def(card_id)
	return card_def(card_id)

static func card_def_with_card_mods(card_id: String, card_mods: Dictionary) -> Dictionary:
	var card: Dictionary = _raw_card_def(card_id)
	if card.is_empty():
		return {}
	var mods: Array = (card_mods.get(card_id, []) as Array).duplicate(true)
	card = _apply_card_mods(card, mods)
	card = _scale_card_fixed_point(card)
	if not mods.is_empty():
		card["base_card_id"] = card_id
		card["upgraded"] = true
		card["upgrade_count"] = mods.size()
	return card

const DEFAULT_CARD_TIME_COST: int = 5
const MIN_CARD_TIME_COST: int = 1
const MAX_CARD_TIME_COST: int = 10

static func card_time_cost_from_def(card: Dictionary) -> int:
	if card.has("time"):
		return clampi(int(card.get("time", DEFAULT_CARD_TIME_COST)), MIN_CARD_TIME_COST, MAX_CARD_TIME_COST) + int(card.get("_tempo_time_surcharge", 0)) + int(card.get("_item_time_surcharge", 0))
	return _estimated_card_time_cost(card)

static func _estimated_card_time_cost(card: Dictionary) -> int:
	var total: int = 1
	for action_var: Variant in card.get("actions", []):
		if typeof(action_var) != TYPE_DICTIONARY:
			continue
		var action: Dictionary = action_var
		match str(action.get("type", "")):
			"move", "blink", "block", "stoneskin", "draw", "card_play", "surface", "consume_surface", "illuminate", "vision":
				total += 1
			"heal", "illusion", "vision":
				total += 2
			"melee", "ranged", "push", "pull":
				total += 2
				if int(action.get("damage", 0)) >= 10:
					total += 1
			"aoe":
				total += 3
			_:
				total += 1
	if bool(card.get("burn", false)):
		total = maxi(1, total - 1)
	return clampi(total, MIN_CARD_TIME_COST, MAX_CARD_TIME_COST)

static func card_def_for_progression(card_id: String, progression: Dictionary) -> Dictionary:
	# Meta-progression changes available tactics, never a card's printed numbers.
	# Run-scoped relics may still transform cards for the current attempt.
	var card: Dictionary = card_def(card_id, bool(progression.get(LEGACY_STARTER_CARDS_KEY, false)))
	# Combat states also carry active Rites; they read exactly like relics.
	var effects: Array[Dictionary] = relic_effects_for_state(progression)
	card = _apply_relic_card_effect_list(card, effects)
	# Quicken and Rite discounts precede the Hourglass reserve, so the reserve
	# only pays whatever Time remains above the minimum of 1.
	card = TempoRules.card_with_time_discount(card, progression, effects)
	card = DragonTrophyRules.card_with_time_reserve(card, progression, effects)
	card = TempoRelicRules.modify_card(card, progression, effects, card_is_item(card_id))
	card = ItemRelicRules.modify_card(card, effects, _record_relic_action_modifier)
	var granted: Dictionary = {}
	if not SurfaceVarietyRules.effect(effects, "matching_equipment_card_bonus").is_empty():
		for item_id: Variant in (progression.get("equipped_equipment", {}) as Dictionary).values():
			granted[str(item_id)] = equipment_cards(str(item_id), progression)
	card["id"] = card_id
	card = SurfaceVarietyRules.modify_card(card, progression, effects, equipment(), granted)
	card = DefenseRelicRules.modify_card(card, effects)
	card = _tag_card_actions_for_combat(card)
	var priced_effects: Array[Dictionary]
	for effect: Dictionary in effects:
		if _card_action_mod_uses_play_time(effect):
			priced_effects.append(effect)
	if not priced_effects.is_empty():
		card["_priced_action_effects"] = priced_effects
		card["_unpriced_actions"] = card["actions"]
		card["actions"] = actions_with_play_time_modifiers(card, card["actions"], card_time_cost_from_def(card))
	return card

static var _enemy_definitions: Dictionary = {}

static func enemy_def(enemy_type: String) -> Dictionary:
	return _enemy_definition(enemy_type, true)

static func enemy_status_immunities(enemy_type: String) -> Array[String]:
	var immunities: Array[String]
	# Immunity IDs are unscaled. Read the live catalog without copying intents.
	var raw_definition: Variant = enemies().get(enemy_type, {})
	var definition: Dictionary = raw_definition if raw_definition is Dictionary else {}
	var raw_immunities: Variant = definition.get("status_immunities", [])
	if not raw_immunities is Array: return immunities
	for value: Variant in raw_immunities:
		var status_id: String = str(value)
		if not status_id.is_empty() and not immunities.has(status_id): immunities.append(status_id)
	return immunities

# Scalar readers need no complete definition copy. Mutable fields still own
# their nested data, so reading a field cannot expose the memo's private entry.
static func enemy_property(enemy_type: String, field: String, fallback: Variant = null) -> Variant:
	var value: Variant = _enemy_definition(enemy_type, false).get(field, fallback)
	return value.duplicate(true) if value is Dictionary or value is Array else value

static func _enemy_definition(enemy_type: String, copy_result: bool) -> Dictionary:
	# One scaled value per definition revision. Unlike the general preview memo,
	# this needs neither an input-array allocation, a closure nor a hashed bucket.
	# Keep an owned source: catalogs are mutable, including nested test edits.
	var raw: Variant = enemies().get(enemy_type, {})
	var source: Dictionary = raw if raw is Dictionary else {}
	var entry: Dictionary = _enemy_definitions.get(enemy_type, {})
	if entry.is_empty() or entry["source"] != source:
		entry = {"source": source.duplicate(true), "value": _scale_enemy_fixed_point(source)}
		# Missing names must not grow the cache with arbitrary caller input.
		if not source.is_empty(): _enemy_definitions[enemy_type] = entry
	return entry["value"].duplicate(true) if copy_result else entry["value"]

static func npc_def(npc_id: String) -> Dictionary:
	return _duplicate_dict(npcs().get(npc_id, {}))

static func relic_def(relic_id: String) -> Dictionary:
	var relic: Dictionary = _duplicate_dict(relics().get(resolve_relic_id(relic_id), {}))
	if relic.is_empty():
		return relic
	relic["description"] = _format_relic_description(relic)
	return relic

static func upgrade_def(upgrade_id: String) -> Dictionary:
	return _duplicate_dict(upgrades().get(upgrade_id, {}))

static func upgraded_card_def(upgrade_id: String) -> Dictionary:
	return _scale_card_fixed_point(_raw_upgraded_card_def(upgrade_id))

static func _raw_upgraded_card_def(upgrade_id: String) -> Dictionary:
	var upgrade: Dictionary = upgrade_def(upgrade_id)
	var card_id: String = str(upgrade.get("card_id", ""))
	var card: Dictionary = _raw_card_def(card_id)
	if card.is_empty():
		return {}
	var overrides: Dictionary = upgrade.get("card_overrides", {}) as Dictionary
	for key_var: Variant in overrides.keys():
		var key: String = str(key_var)
		card[key] = _duplicate_variant(overrides[key_var])
	card["base_card_id"] = card_id
	card["upgrade_id"] = upgrade_id
	card["upgraded"] = true
	return card

static func _raw_card_def(card_id: String) -> Dictionary:
	var card: Dictionary = _duplicate_dict(cards().get(card_id, {}))
	if bool(card.get("retired", false)):
		var replacement_id: String = str(card.get("replacement_id", ""))
		if not replacement_id.is_empty() and replacement_id != card_id:
			return _duplicate_dict(cards().get(replacement_id, {}))
	return card

static func _raw_card_def_for_progression(card_id: String, progression: Dictionary) -> Dictionary:
	var entry: Variant = (progression.get("card_upgrades", {}) as Dictionary).get(card_id, "")
	if typeof(entry) == TYPE_ARRAY:
		return _raw_card_def(card_id)
	var upgrade_id: String = str(entry)
	if not upgrade_id.is_empty():
		var upgraded: Dictionary = _raw_upgraded_card_def(upgrade_id)
		return upgraded if not upgraded.is_empty() else _raw_card_def(card_id)
	return _raw_card_def(card_id)

static func starting_deck() -> Array:
	return compile_deck_cards(starting_equipped_equipment(), starting_magic_cards())

static func item_loadout_limit() -> int:
	return ITEM_LOADOUT_LIMIT

static func magic_card_is_purgeable(card_id: String) -> bool:
	# Ownership is checked by RunEngine; equipment-granted and item cards never
	# become removal candidates even if a malformed save lists them as magic.
	if card_def(card_id).is_empty() or card_is_item(card_id): return false
	for equipment_id: String in equipment_ids():
		if equipment_cards(equipment_id).has(card_id): return false
	return true

static func starting_magic_cards(legacy: bool = false) -> Array:
	return LEGACY_STARTING_MAGIC_CARDS.duplicate() if legacy else STARTING_MAGIC_CARDS.duplicate()

static func reward_card_pool_by_rarity(element_filter: String = "", elemental_only: bool = false) -> Dictionary:
	var result: Dictionary = {
		"common": [],
		"rare": [],
		"epic": [],
		"legendary": []
	}
	for card_id: String in cards().keys():
		var card: Dictionary = cards()[card_id]
		if not bool(card.get("reward_pool", true)):
			continue
		if bool(card.get("starter", false)):
			continue
		var rarity: String = card_rarity_from_def(card)
		var card_element: String = card_element_from_def(card)
		if elemental_only and not ElementData.is_elemental(card_element) and not bool(card.get("light_vision_family", false)):
			continue
		if not element_filter.is_empty() and card_element != element_filter:
			continue
		if not result.has(rarity):
			result[rarity] = []
		(result[rarity] as Array).append(card_id)
	return result

static func card_rarity(card_id: String) -> String:
	return card_rarity_from_def(_raw_card_def(card_id))

static func card_rarity_from_def(card: Dictionary) -> String:
	var rarity: String = str(card.get("rarity", "common"))
	if rarity == "uncommon":
		return "rare"
	if rarity == "starter":
		return "common"
	return rarity if RELIC_RARITY_ACCENTS.has(rarity) else "common"

static func card_rarity_accent(rarity: String) -> String:
	return relic_rarity_accent(rarity)

static func rarity_offer_weight(rarity: String) -> int:
	return int(RELIC_RARITY_OFFER_WEIGHTS.get(str(rarity), RELIC_RARITY_OFFER_WEIGHTS["common"]))

static func card_element(card_id: String) -> String:
	return card_element_from_def(card_def(card_id))

static func card_element_from_def(card: Dictionary) -> String:
	var element_id: String = str(card.get("element", ElementData.NONE))
	return element_id if ElementData.ELEMENTS.has(element_id) else ElementData.NONE

static func card_has_action_type(card_id: String, action_type: String) -> bool:
	var card: Dictionary = card_def(card_id)
	for action_var: Variant in card.get("actions", []):
		var action: Dictionary = action_var
		if str(action.get("type", "")) == action_type:
			return true
	return false

static func reward_offer_weight(card_id: String) -> int:
	return 1 if card_has_action_type(card_id, "heal") else 3

static func item_card_ids() -> Array:
	var result: Array = []
	for card_id: String in cards().keys():
		if card_is_item(card_id):
			result.append(card_id)
	result.sort()
	return result

static func card_is_item(card_id: String) -> bool:
	var card: Dictionary = _raw_card_def(card_id)
	return bool(card.get("item", false))

static func card_consumes_on_play(card_id: String) -> bool:
	var card: Dictionary = _raw_card_def(card_id)
	return bool(card.get("consume_on_play", false))

static func item_icon_path(card_id: String) -> String:
	return str(_raw_card_def(card_id).get("icon_path", "")) if card_is_item(card_id) else ""

static func item_offer_weight(card_id: String) -> int:
	return rarity_offer_weight(card_rarity(card_id))

static func equipment_slots() -> Array[String]:
	return TypedArrays.strings(EQUIPMENT_SLOTS.duplicate())

static func equipment_ids() -> Array:
	return equipment().keys()

static func equipment_is_pool_eligible(equipment_id: String) -> bool:
	# The first-Umbra reward stays reserved for victory after ownership ends.
	return equipment_id != UMBRA_REWARD_EQUIPMENT_ID

static func equipment_def(equipment_id: String) -> Dictionary:
	return _duplicate_dict(equipment().get(equipment_id, {}))

static func equipment_slot(equipment_id: String) -> String:
	var slot: String = str(equipment_def(equipment_id).get("slot", ""))
	return slot if EQUIPMENT_SLOTS.has(slot) else ""

static func equipment_rarity(equipment_id: String) -> String:
	var rarity: String = str(equipment_def(equipment_id).get("rarity", "common"))
	return rarity if RELIC_RARITY_ACCENTS.has(rarity) else "common"

static func equipment_rarity_accent(rarity: String) -> String:
	return relic_rarity_accent(rarity)

static func equipment_accent(equipment_id: String) -> String:
	var item: Dictionary = equipment_def(equipment_id)
	return str(item.get("accent", equipment_rarity_accent(equipment_rarity(equipment_id))))

static func equipment_offer_weight(equipment_id: String) -> int:
	return int(RELIC_RARITY_OFFER_WEIGHTS.get(equipment_rarity(equipment_id), RELIC_RARITY_OFFER_WEIGHTS["common"]))

static func starting_equipped_equipment(legacy: bool = false) -> Dictionary:
	var equipped: Dictionary = STARTING_EQUIPMENT_BY_SLOT.duplicate(true)
	if legacy:
		equipped["trinket"] = UMBRA_REWARD_EQUIPMENT_ID
	return equipped

static func starter_equipment_ids() -> Array:
	var result: Array = []
	for slot: String in EQUIPMENT_SLOTS:
		var equipment_id: String = str(STARTING_EQUIPMENT_BY_SLOT.get(slot, ""))
		if not equipment_id.is_empty():
			result.append(equipment_id)
	return result

static func equipment_cards(equipment_id: String, run_state: Dictionary = {}) -> Array:
	var item: Dictionary = equipment_def(equipment_id)
	var result: Array = []
	var raw_cards: Array = item.get("cards", [])
	for entry_var: Variant in raw_cards:
		if typeof(entry_var) == TYPE_STRING:
			result.append(str(entry_var))
			continue
		if typeof(entry_var) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_var as Dictionary
		var card_id: String = str(entry.get("id", entry.get("card_id", "")))
		if card_id.is_empty():
			continue
		var count: int = maxi(1, int(entry.get("count", 1)))
		for _copy_index: int in range(count):
			result.append(card_id)
	var grafts: Dictionary = run_state.get("equipment_grafts", {}) as Dictionary
	var graft: Dictionary = grafts.get(equipment_id, {}) as Dictionary
	var index: int = int(graft.get("index", -1))
	var card_id: String = str(graft.get("card_id", ""))
	if index >= 0 and index < result.size() and not card_def(card_id).is_empty():
		result[index] = card_id
	return result

static func compile_deck_cards(equipped_equipment: Dictionary, magic_cards: Array, item_cards: Array = [], run_state: Dictionary = {}) -> Array:
	var result: Array = []
	for slot: String in EQUIPMENT_SLOTS:
		var equipment_id: String = str(equipped_equipment.get(slot, ""))
		if equipment_id.is_empty():
			continue
		result.append_array(equipment_cards(equipment_id, run_state))
	for card_id_var: Variant in magic_cards:
		var card_id: String = str(card_id_var)
		if not card_id.is_empty():
			result.append(card_id)
	for card_id_var: Variant in item_cards:
		var card_id: String = str(card_id_var)
		if card_is_item(card_id):
			result.append(card_id)
	return result

static func relic_ids() -> Array:
	var result: Array = []
	for relic_id: String in relics().keys():
		if not bool((relics()[relic_id] as Dictionary).get("retired", false)):
			result.append(relic_id)
	return result

## Retired IDs remain readable for old saves, but only live IDs enter loadouts.
static func resolve_relic_id(relic_id: String) -> String:
	var visited: Dictionary = {}
	while not relic_id.is_empty() and not visited.has(relic_id):
		visited[relic_id] = true
		var relic: Dictionary = relics().get(relic_id, {}) as Dictionary
		if relic.is_empty():
			return ""
		if not bool(relic.get("retired", false)):
			return relic_id
		relic_id = str(relic.get("replacement_id", ""))
	return ""

static func normalized_relic_ids(ids: Array, excluded: Array = []) -> Array[String]:
	var result: Array[String]
	var original_live_ids: Dictionary = {}
	for id_var: Variant in ids:
		var raw_id: String = str(id_var)
		if not raw_id.is_empty() and raw_id == resolve_relic_id(raw_id):
			original_live_ids[raw_id] = true
	for id_var: Variant in ids:
		var raw_id: String = str(id_var)
		var live_id: String = resolve_relic_id(raw_id)
		# Drop the retired alias rather than moving an already owned live relic.
		if raw_id != live_id and original_live_ids.has(live_id):
			continue
		if not live_id.is_empty() and not excluded.has(live_id) and not result.has(live_id):
			result.append(live_id)
	return result

static func relic_rarity(relic_id: String) -> String:
	var rarity: String = str(relic_def(relic_id).get("rarity", "common"))
	return rarity if RELIC_RARITY_ACCENTS.has(rarity) else "common"

static func relic_rarity_accent(rarity: String) -> String:
	return str(RELIC_RARITY_ACCENTS.get(str(rarity), RELIC_RARITY_ACCENTS["common"]))

static func relic_accent(relic_id: String) -> String:
	var relic: Dictionary = relic_def(relic_id)
	return str(relic.get("accent", relic_rarity_accent(relic_rarity(relic_id))))

static func relic_offer_weight(relic_id: String) -> int:
	return int(RELIC_RARITY_OFFER_WEIGHTS.get(relic_rarity(relic_id), RELIC_RARITY_OFFER_WEIGHTS["common"]))

static func relic_effects(relic_id: String) -> Array[Dictionary]:
	# Effect expansion does not consume display copy. Avoid cloning the complete
	# relic and formatting its description on every rules/preview lookup; each
	# returned effect below is still a separately owned mutable dictionary.
	relic_id = resolve_relic_id(relic_id)
	var relic: Dictionary = relics().get(relic_id, {}) as Dictionary
	var result: Array[Dictionary]
	var raw_effects: Array = relic.get("effects", [])
	for effect_var: Variant in raw_effects:
		if typeof(effect_var) != TYPE_DICTIONARY:
			continue
		var effect: Dictionary = (effect_var as Dictionary).duplicate(true)
		effect["relic_id"] = relic_id
		result.append(effect)
	var legacy_effect: String = str(relic.get("effect", ""))
	if result.is_empty() and not legacy_effect.is_empty():
		result.append({
			"type": legacy_effect,
			"value": int(relic.get("value", 0)),
			"relic_id": relic_id
		})
	return result

static func relic_effects_for_ids(relic_ids_list: Array) -> Array[Dictionary]:
	var result: Array[Dictionary]
	for relic_id_var: Variant in relic_ids_list:
		result.append_array(relic_effects(str(relic_id_var)))
	return result

## Relic effects plus the combat-scoped Rite effects (combat states only). Every
## rules reader that accepts a state should use this rather than relic ids.
static func relic_effects_for_state(state: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = relic_effects_for_ids(state.get("relics", []) as Array)
	if state.has(RiteRules.ACTIVE_KEY):
		result.append_array(RiteRules.effects(state))
	return result

static func upgrade_ids() -> Array:
	return upgrades().keys()

static func card_upgrade_ids() -> Array:
	var result: Array = []
	for upgrade_id: String in upgrade_ids():
		if not str(upgrade_def(upgrade_id).get("card_id", "")).is_empty():
			result.append(upgrade_id)
	result.sort_custom(func(a: Variant, b: Variant) -> bool:
		var a_card: Dictionary = card_def(str(upgrade_def(str(a)).get("card_id", "")))
		var b_card: Dictionary = card_def(str(upgrade_def(str(b)).get("card_id", "")))
		var a_rarity: int = _card_rarity_sort_index(a_card)
		var b_rarity: int = _card_rarity_sort_index(b_card)
		if a_rarity == b_rarity:
			return str(a_card.get("name", a)) < str(b_card.get("name", b))
		return a_rarity < b_rarity
	)
	return result

static func upgrade_card_id(upgrade_id: String) -> String:
	return str(upgrade_def(upgrade_id).get("card_id", ""))

static func upgrade_cost(upgrade_id: String) -> int:
	var upgrade: Dictionary = upgrade_def(upgrade_id)
	if upgrade.has("cost") and int(upgrade.get("cost", 0)) > 0:
		return int(upgrade.get("cost", 0))
	var card_id: String = str(upgrade.get("card_id", ""))
	if card_id.is_empty():
		return int(upgrade.get("cost", 0))
	var base_card: Dictionary = card_def(card_id)
	var upgraded_card: Dictionary = upgraded_card_def(upgrade_id)
	if base_card.is_empty() or upgraded_card.is_empty():
		return 0
	var delta: float = maxf(1.0, _card_value(upgraded_card) - _card_value(base_card))
	var rarity_floor: int = _upgrade_floor_for_card(base_card)
	var scaled_cost: int = ceili(delta * 8.0 / 5.0) * 5
	return maxi(rarity_floor, scaled_cost)

static func upgrade_delta_summary(upgrade_id: String) -> String:
	var card_id: String = upgrade_card_id(upgrade_id)
	var base_card: Dictionary = card_def(card_id)
	var upgraded_card: Dictionary = upgraded_card_def(upgrade_id)
	if base_card.is_empty() or upgraded_card.is_empty():
		return ""
	var base_value: float = _card_value(base_card)
	var upgraded_value: float = _card_value(upgraded_card)
	return "+%.1f value" % maxf(0.0, upgraded_value - base_value)

static func upgradeable_card_ids() -> Array:
	var result: Array = []
	for card_id: String in cards().keys():
		if card_is_item(card_id):
			continue
		result.append(card_id)
	result.sort_custom(func(a: Variant, b: Variant) -> bool:
		var a_card: Dictionary = card_def(str(a))
		var b_card: Dictionary = card_def(str(b))
		var a_rarity: int = _card_rarity_sort_index(a_card)
		var b_rarity: int = _card_rarity_sort_index(b_card)
		if a_rarity == b_rarity:
			return str(a_card.get("name", a)) < str(b_card.get("name", b))
		return a_rarity < b_rarity
	)
	return result

static func upgradeable_elements_for_card(card_id: String, progression: Dictionary) -> Array:
	var card: Dictionary = card_def_for_progression(card_id, progression)
	var elements: Array = []
	var actions: Array = (card.get("actions", []) as Array).duplicate(true)
	for index: int in range(actions.size()):
		if typeof(actions[index]) != TYPE_DICTIONARY:
			continue
		var action: Dictionary = actions[index]
		var action_type: String = str(action.get("type", ""))
		if action.has("damage"):
			_append_upgrade_element_if_available(elements, card_id, progression, {
				"key": "stat:%d:damage" % index,
				"kind": "stat",
				"action_index": index,
				"field": "damage",
				"label": "Damage"
			})
		if action.has("range") and int(action.get("range", 0)) > 0 and str(action.get("target", "")) != "previous_target":
			var range_label: String = "Move Range" if action_type == "move" else "Blink Range" if action_type == "blink" else "Illusion Range" if action_type == "illusion" else "Ground Range" if action_type == "surface" else "Attack Range"
			_append_upgrade_element_if_available(elements, card_id, progression, {
				"key": "stat:%d:range" % index,
				"kind": "stat",
				"action_index": index,
				"field": "range",
				"label": range_label
			})
		if action.has("amount"):
			_append_upgrade_element_if_available(elements, card_id, progression, {
				"key": "stat:%d:amount" % index,
				"kind": "stat",
				"action_index": index,
				"field": "amount",
				"label": _amount_upgrade_label(action_type)
			})
		if action.has("health"):
			_append_upgrade_element_if_available(elements, card_id, progression, {
				"key": "stat:%d:health" % index,
				"kind": "stat",
				"action_index": index,
				"field": "health",
				"label": "Illusion Health" if action_type == "illusion" else "Health"
			})
		if action_type in ATTACK_ACTION_TYPES:
			for status_field: String in STATUS_UPGRADE_FIELDS:
				_append_upgrade_element_if_available(elements, card_id, progression, {
					"key": "status:%d:%s" % [index, status_field],
					"kind": "status",
					"action_index": index,
					"field": status_field,
					"label": "%s Effect" % _status_label(status_field)
				})
		if action_type in ["aoe", "surface", "detonate"] and not (action.get("pattern", []) as Array).is_empty():
			_append_upgrade_element_if_available(elements, card_id, progression, {
				"key": "pattern:%d" % index,
				"kind": "pattern",
				"action_index": index,
				"field": "pattern",
				"label": "Area Pattern"
			})
	_append_upgrade_element_if_available(elements, card_id, progression, {
		"key": "action:new",
		"kind": "action",
		"label": "New Action"
	})
	return elements

static func upgrade_options_for_element(card_id: String, element: Dictionary, progression: Dictionary) -> Array:
	var card: Dictionary = card_def_for_progression(card_id, progression)
	var actions: Array = card.get("actions", [])
	var options: Array = []
	if str(element.get("kind", "")) == "action":
		options = _action_upgrade_options(card, element)
		for option: Dictionary in options:
			option["cost"] = card_mod_cost(card_id, option, progression)
		return options
	var action_index: int = int(element.get("action_index", -1))
	if action_index < 0 or action_index >= actions.size() or typeof(actions[action_index]) != TYPE_DICTIONARY:
		return []
	var action: Dictionary = actions[action_index]
	match str(element.get("kind", "")):
		"stat":
			options = _stat_upgrade_options(action, element)
		"status":
			options = _status_upgrade_options(action, element)
		"pattern":
			options = _pattern_upgrade_options(action, element)
	for option: Dictionary in options:
		option["cost"] = card_mod_cost(card_id, option, progression)
	return options

static func preview_card_with_mod(card_id: String, mod: Dictionary, progression: Dictionary) -> Dictionary:
	var card: Dictionary = card_def_for_progression(card_id, progression)
	var preview: Dictionary = _apply_card_mod(card, mod)
	preview["upgraded"] = true
	return preview

static func card_mod_cost(card_id: String, mod: Dictionary, progression: Dictionary) -> int:
	var current_card: Dictionary = card_def_for_progression(card_id, progression)
	var preview_card: Dictionary = _apply_card_mod(current_card, mod)
	var value_delta: float = maxf(0.1, _card_value(preview_card) - _card_value(current_card))
	var value_cost: int = ceili(value_delta * 120.0 / 10.0) * 10
	var base_cost: int = maxi(int(mod.get("cost_base", 180)), value_cost)
	var rarity_multiplier: float = _rarity_cost_multiplier_for_card(card_def(card_id))
	var upgrade_count: int = card_upgrade_count(progression, card_id)
	var stack_multiplier: float = 1.0 + float(upgrade_count) * 0.65 + float(upgrade_count * upgrade_count) * 0.22
	return ceili(float(base_cost) * rarity_multiplier * stack_multiplier / 10.0) * 10

static func card_upgrade_count(progression: Dictionary, card_id: String) -> int:
	var total: int = 0
	if not str((progression.get("card_upgrades", {}) as Dictionary).get(card_id, "")).is_empty():
		total += 1
	total += ((progression.get("card_mods", {}) as Dictionary).get(card_id, []) as Array).size()
	return total

static func normalized_legacy_progression_stats(stats_value: Variant) -> Dictionary:
	var source: Dictionary = {}
	if typeof(stats_value) == TYPE_DICTIONARY:
		source = stats_value as Dictionary
	var result: Dictionary = {}
	for stat_id: String in LEGACY_PROGRESSION_STAT_IDS:
		result[stat_id] = clampi(int(source.get(stat_id, 0)), 0, 10)
	return result

static func max_progression_level() -> int:
	return maxi(1, int(progression_levels().get("max_level", 20)))

static func progression_level_cost(target_level: int) -> int:
	var max_level: int = max_progression_level()
	if target_level <= 1 or target_level > max_level:
		return 0
	var costs: Dictionary = progression_levels().get("costs", {}) as Dictionary
	return maxi(0, int(costs.get(str(target_level), 0)))

static func progression_level_total_cost(level: int) -> int:
	var total: int = 0
	for target_level: int in range(2, mini(level, max_progression_level()) + 1):
		total += progression_level_cost(target_level)
	return total

static func stat_bonus_from_relics(relic_ids_list: Array, effect_key: String) -> int:
	return _stat_bonus_from_effects(relic_effects_for_ids(relic_ids_list), effect_key)

static func stat_bonus_from_state(state: Dictionary, effect_key: String) -> int:
	return _stat_bonus_from_effects(relic_effects_for_state(state), effect_key)

static func _stat_bonus_from_effects(effects: Array[Dictionary], effect_key: String) -> int:
	var total: int = 0
	for effect: Dictionary in effects:
		if str(effect.get("type", "")) == effect_key:
			total += int(effect.get("value", 0))
	if effect_key in FIXED_RELIC_STAT_BONUS_KEYS:
		total *= FIXED_POINT_SCALE
	return total

static func fixed_point_amount(amount: int) -> int:
	return amount * FIXED_POINT_SCALE

static func status_tick_reduction(_status_id: String) -> int:
	return 1

static func action_field_uses_fixed_point(action_type: String, field: String) -> bool:
	if field in ["damage", "self_damage", "expose"]:
		return action_type in FIXED_POINT_ATTACK_ACTION_TYPES or action_type in ["trap", "all_enemies_damage", "all_enemies_status"]
	if field == "amount":
		return action_type in ["block", "stoneskin", "heal", "heal_self", "heal_ally", "guard_ally"]
	if field == "health":
		return action_type in ["illusion", "raise_terrain", "outcrop"]
	return false

static func scaled_action_field_delta(action_type: String, field: String, amount: int) -> int:
	return amount * FIXED_POINT_SCALE if action_field_uses_fixed_point(action_type, field) else amount

static func _format_relic_description(relic: Dictionary) -> String:
	var template: String = str(relic.get("description", ""))
	if template.is_empty():
		return template
	var values: Dictionary = _relic_description_values(relic)
	for key_var: Variant in values.keys():
		var key: String = str(key_var)
		template = template.replace("{%s}" % key, str(values.get(key, "")))
	return template

static func _relic_description_values(relic: Dictionary) -> Dictionary:
	var values: Dictionary = {}
	var raw_effects: Variant = relic.get("effects", [])
	if typeof(raw_effects) != TYPE_ARRAY:
		return values
	var effects: Array = raw_effects as Array
	for effect_index: int in range(effects.size()):
		if typeof(effects[effect_index]) != TYPE_DICTIONARY:
			continue
		var effect: Dictionary = effects[effect_index] as Dictionary
		for key_var: Variant in effect.keys():
			var key: String = str(key_var)
			var display_value: Variant = _relic_effect_display_value(effect, key)
			_store_relic_description_value(values, "%d.%s" % [effect_index, key], display_value)
			if effect_index == 0:
				_store_relic_description_value(values, key, display_value)
		if str(effect.get("type", "")) == "prevent_lethal_once":
			_store_relic_description_value(values, "%d.lethal_health" % effect_index, FIXED_POINT_SCALE)
			if effect_index == 0:
				_store_relic_description_value(values, "lethal_health", FIXED_POINT_SCALE)
		_append_relic_action_description_values(values, effect, effect_index)
		_append_relic_reward_description_values(values, effect, effect_index)
	return values

static func _append_relic_action_description_values(values: Dictionary, effect: Dictionary, effect_index: int) -> void:
	var raw_action: Variant = effect.get("action", {})
	if typeof(raw_action) != TYPE_DICTIONARY:
		return
	var action: Dictionary = raw_action as Dictionary
	for key_var: Variant in action.keys():
		var key: String = str(key_var)
		var display_value: Variant = _relic_action_display_value(action, key)
		_store_relic_description_value(values, "%d.action.%s" % [effect_index, key], display_value)
		if effect_index == 0:
			_store_relic_description_value(values, "action.%s" % key, display_value)

static func _append_relic_reward_description_values(values: Dictionary, effect: Dictionary, effect_index: int) -> void:
	var raw_rewards: Variant = effect.get("rewards", [])
	var rewards: Array = []
	if typeof(raw_rewards) == TYPE_ARRAY:
		rewards = raw_rewards as Array
	elif typeof(raw_rewards) == TYPE_DICTIONARY:
		rewards = [raw_rewards]
	for reward_index: int in range(rewards.size()):
		if typeof(rewards[reward_index]) != TYPE_DICTIONARY:
			continue
		var reward: Dictionary = rewards[reward_index] as Dictionary
		for key_var: Variant in reward.keys():
			var key: String = str(key_var)
			var display_value: Variant = _relic_reward_display_value(reward, key)
			_store_relic_description_value(values, "%d.reward%d.%s" % [effect_index, reward_index, key], display_value)
			if effect_index == 0:
				_store_relic_description_value(values, "reward%d.%s" % [reward_index, key], display_value)

static func _store_relic_description_value(values: Dictionary, key: String, value: Variant) -> void:
	values[key] = value
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return
	var dot_index: int = key.rfind(".")
	var abs_key: String = "abs_%s" % key
	if dot_index >= 0:
		abs_key = "%sabs_%s" % [key.substr(0, dot_index + 1), key.substr(dot_index + 1)]
	values[abs_key] = absi(int(value))

static func _relic_effect_display_value(effect: Dictionary, key: String) -> Variant:
	var raw_value: Variant = effect.get(key, "")
	if typeof(raw_value) != TYPE_INT and typeof(raw_value) != TYPE_FLOAT:
		return raw_value
	var amount: int = int(raw_value)
	var effect_type: String = str(effect.get("type", ""))
	match effect_type:
		"max_hp", "first_attack_bonus", "start_combat_stoneskin", "start_combat_block", "damage_vs_status", "kill_status_heal", "glass_attack_bonus", "bloodied_glass_attack_bonus", "stoneskin_thorns", "first_card_attack_bonus":
			if key == "value":
				return fixed_point_amount(amount)
		"overheal_to_stoneskin":
			if key in ["cap", "value", "max_value"]:
				return fixed_point_amount(amount)
		"start_combat_stoneskin_per_deck_element":
			if key == "value" or key == "max_value":
				return fixed_point_amount(amount)
		"card_action_mod", "player_state_action_mod", "target_state_action_mod":
			if (key == "amount" or key == "value") and _relic_card_action_mod_uses_fixed_point(effect):
				return fixed_point_amount(amount)
	return amount

static func _relic_action_display_value(action: Dictionary, key: String) -> Variant:
	var raw_value: Variant = action.get(key, "")
	if typeof(raw_value) != TYPE_INT and typeof(raw_value) != TYPE_FLOAT:
		return raw_value
	var amount: int = int(raw_value)
	return scaled_action_field_delta(str(action.get("type", "")), key, amount)

static func _relic_reward_display_value(reward: Dictionary, key: String) -> Variant:
	var raw_value: Variant = reward.get(key, "")
	if typeof(raw_value) != TYPE_INT and typeof(raw_value) != TYPE_FLOAT:
		return raw_value
	var amount: int = int(raw_value)
	if key != "amount" and key != "value":
		return amount
	match str(reward.get("type", "")):
		"block", "stoneskin", "heal", "all_enemies_damage", "block_to_stoneskin":
			return fixed_point_amount(amount)
		"all_enemies_status":
			var status_id: String = str(reward.get("status", ""))
			return fixed_point_amount(amount) if status_id == "expose" else amount
		_:
			return amount

static func _relic_card_action_mod_uses_fixed_point(effect: Dictionary) -> bool:
	var field: String = str(effect.get("field", ""))
	var raw_action_types: Variant = effect.get("action_types", [])
	if typeof(raw_action_types) != TYPE_ARRAY:
		return false
	for action_type_var: Variant in raw_action_types as Array:
		if action_field_uses_fixed_point(str(action_type_var), field):
			return true
	return false

static func shuffle_cards(card_ids: Array, rng: RandomNumberGenerator) -> Array[String]:
	var result: Array[String]
	for card_id_var: Variant in card_ids:
		result.append(str(card_id_var))
	if rng == null:
		return result
	for index: int in range(result.size() - 1, 0, -1):
		var swap_index: int = rng.randi_range(0, index)
		var tmp: String = result[index]
		result[index] = result[swap_index]
		result[swap_index] = tmp
	return result

static func _load_json_dict(path: String) -> Dictionary:
	if _cache.has(path):
		return _cache[path]
	if not FileAccess.file_exists(path):
		push_error("Missing data file: %s" % path)
		_cache[path] = {}
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Unable to open data file: %s" % path)
		_cache[path] = {}
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Expected dictionary JSON in %s" % path)
		_cache[path] = {}
		return {}
	_cache[path] = (parsed as Dictionary).duplicate(true)
	return _cache[path]

static func _duplicate_dict(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	return (value as Dictionary).duplicate(true)

static func _duplicate_variant(value: Variant) -> Variant:
	match typeof(value):
		TYPE_DICTIONARY:
			return (value as Dictionary).duplicate(true)
		TYPE_ARRAY:
			return (value as Array).duplicate(true)
		_:
			return value

static func _scale_card_fixed_point(card: Dictionary) -> Dictionary:
	var next_card: Dictionary = card.duplicate(true)
	if next_card.is_empty():
		return next_card
	if next_card.has("health_cost"):
		next_card["health_cost"] = int(next_card.get("health_cost", 0)) * FIXED_POINT_SCALE
	var actions: Array = []
	for action_var: Variant in next_card.get("actions", []):
		if typeof(action_var) != TYPE_DICTIONARY:
			continue
		actions.append(_scale_action_fixed_point(action_var as Dictionary))
	next_card["actions"] = actions
	return next_card

static func _scale_enemy_fixed_point(enemy: Dictionary) -> Dictionary:
	var next_enemy: Dictionary = enemy.duplicate(true)
	if next_enemy.is_empty():
		return next_enemy
	if next_enemy.has("max_hp"):
		next_enemy["max_hp"] = int(next_enemy.get("max_hp", 0)) * FIXED_POINT_SCALE
	var intents: Array = []
	for intent_var: Variant in next_enemy.get("intents", []):
		if typeof(intent_var) != TYPE_DICTIONARY:
			continue
		var intent: Dictionary = (intent_var as Dictionary).duplicate(true)
		var actions: Array = []
		for action_var: Variant in intent.get("actions", []):
			if typeof(action_var) != TYPE_DICTIONARY:
				continue
			var action: Dictionary = _scale_action_fixed_point(action_var as Dictionary)
			# Generated enemy variants inherit their element only when the attack
			# does not explicitly declare a physical or different-element strike.
			if str(action.get("type", "")) in FIXED_POINT_ATTACK_ACTION_TYPES and not action.has("element"):
				action["element"] = str(next_enemy.get("element", ElementData.NONE))
			actions.append(action)
		intent["actions"] = actions
		if typeof(intent.get("surface_fuel", null)) == TYPE_DICTIONARY:
			var fuel: Dictionary = (intent["surface_fuel"] as Dictionary).duplicate(true)
			var bonuses: Dictionary = (fuel.get("action_bonuses", {}) as Dictionary).duplicate(true)
			for index_var: Variant in bonuses.keys():
				var action_index: int = int(str(index_var))
				if action_index < 0 or action_index >= actions.size() or typeof(bonuses[index_var]) != TYPE_DICTIONARY:
					continue
				var bonus: Dictionary = (bonuses[index_var] as Dictionary).duplicate(true)
				var action_type: String = str((actions[action_index] as Dictionary).get("type", ""))
				for field_var: Variant in bonus.keys():
					if action_field_uses_fixed_point(action_type, str(field_var)):
						bonus[field_var] = int(bonus[field_var]) * FIXED_POINT_SCALE
				bonuses[index_var] = bonus
			fuel["action_bonuses"] = bonuses
			intent["surface_fuel"] = fuel
		intents.append(intent)
	next_enemy["intents"] = intents
	return next_enemy

static func _scale_action_fixed_point(action: Dictionary) -> Dictionary:
	var next_action: Dictionary = action.duplicate(true)
	var action_type: String = str(next_action.get("type", ""))
	for field: String in ["damage", "self_damage", "expose", "amount", "health"]:
		if next_action.has(field) and action_field_uses_fixed_point(action_type, field):
			next_action[field] = int(next_action.get(field, 0)) * FIXED_POINT_SCALE
	if typeof(next_action.get("surface_bonus", null)) == TYPE_DICTIONARY:
		var bonus: Dictionary = (next_action["surface_bonus"] as Dictionary).duplicate(true)
		for field: String in ["damage", "self_damage", "expose", "amount", "health"]:
			if bonus.has(field) and action_field_uses_fixed_point(action_type, field):
				bonus[field] = int(bonus.get(field, 0)) * FIXED_POINT_SCALE
		next_action["surface_bonus"] = bonus
	if typeof(next_action.get("rewards", null)) == TYPE_ARRAY:
		var rewards: Array = []
		for reward_var: Variant in next_action["rewards"]:
			if typeof(reward_var) == TYPE_DICTIONARY:
				rewards.append(_scale_action_fixed_point(reward_var as Dictionary))
		next_action["rewards"] = rewards
	return next_action

static func _rarity_sort_index(rarity: String) -> int:
	match rarity:
		"starter":
			return 0
		"common":
			return 1
		"rare":
			return 2
		"epic":
			return 3
		"legendary":
			return 4
		_:
			return 5

static func _card_rarity_sort_index(card: Dictionary) -> int:
	if bool(card.get("starter", false)):
		return 0
	return _rarity_sort_index(card_rarity_from_def(card))

static func _upgrade_floor_for_card(card: Dictionary) -> int:
	if bool(card.get("starter", false)):
		return 15
	return _upgrade_floor_for_rarity(card_rarity_from_def(card))

static func _upgrade_floor_for_rarity(rarity: String) -> int:
	match rarity:
		"starter":
			return 15
		"common":
			return 20
		"rare":
			return 30
		"epic":
			return 45
		"legendary":
			return 65
		_:
			return 20

static func _rarity_cost_multiplier_for_card(card: Dictionary) -> float:
	if bool(card.get("starter", false)):
		return 1.0
	return _rarity_cost_multiplier(card_rarity_from_def(card))

static func _rarity_cost_multiplier(rarity: String) -> float:
	match rarity:
		"starter":
			return 1.0
		"common":
			return 1.12
		"rare":
			return 1.28
		"epic":
			return 1.48
		"legendary":
			return 1.72
		_:
			return 1.12

static func _append_upgrade_element_if_available(elements: Array, card_id: String, progression: Dictionary, element: Dictionary) -> void:
	if not upgrade_options_for_element(card_id, element, progression).is_empty():
		elements.append(element)

static func _amount_upgrade_label(action_type: String) -> String:
	match action_type:
		"block":
			return "Block"
		"stoneskin":
			return "Stoneskin"
		"heal":
			return "Healing"
		"draw":
			return "Draw"
		"card_play":
			return "Card Play"
		_:
			return "Amount"

static func _status_label(status_field: String) -> String:
	return status_field.capitalize()

static func _stat_upgrade_options(action: Dictionary, element: Dictionary) -> Array:
	var action_index: int = int(element.get("action_index", -1))
	var field: String = str(element.get("field", ""))
	var action_type: String = str(action.get("type", ""))
	var options: Array = []
	match field:
		"damage":
			var base_cost: int = 230 if action_type == "detonate" else 190 if action_type == "aoe" else 130
			for amount: int in [1, 2, 3]:
				options.append(_stat_mod(action_index, field, amount, "Damage +%d" % amount, base_cost * amount * amount))
		"range":
			if action_type in ["move", "blink", "illusion"]:
				var base_cost: int = 150 if action_type == "move" else 170 if action_type == "illusion" else 190
				for amount: int in [1, 2]:
					options.append(_stat_mod(action_index, field, amount, "Range +%d" % amount, base_cost * amount * amount))
			elif action_type in ATTACK_ACTION_TYPES or action_type == "surface":
				var attack_base: int = 260 if action_type in ["surface", "detonate"] else 210 if action_type == "aoe" else 170
				options.append(_stat_mod(action_index, field, 1, "Range +1", attack_base))
				if action_type in ["ranged", "aoe", "surface", "detonate"]:
					options.append(_stat_mod(action_index, field, 2, "Range +2", attack_base * 4))
		"amount":
			match action_type:
				"block":
					for amount: int in [2, 4]:
						options.append(_stat_mod(action_index, field, amount, "Block +%d" % amount, 75 * amount))
				"stoneskin":
					for amount: int in [1, 2]:
						options.append(_stat_mod(action_index, field, amount, "Stoneskin +%d" % amount, 170 * amount * amount))
				"heal":
					for amount: int in [1, 2]:
						options.append(_stat_mod(action_index, field, amount, "Heal +%d" % amount, 210 * amount * amount))
				"draw":
					options.append(_stat_mod(action_index, field, 1, "Draw +1", 520))
		"health":
			if action_type == "illusion":
				for amount: int in [1, 2]:
					options.append(_stat_mod(action_index, field, amount, "Health +%d" % amount, 130 * amount * amount))
	return options

static func _status_upgrade_options(action: Dictionary, element: Dictionary) -> Array:
	var action_index: int = int(element.get("action_index", -1))
	var field: String = str(element.get("field", ""))
	var options: Array = []
	# Control from Ice and Shock remains a positional payoff. Upgrades can
	# strengthen printed physical riders without turning every spell into one.
	if field not in STATUS_UPGRADE_FIELDS or int(action.get(field, 0)) <= 0:
		return options
	for amount: int in [1, 2]:
		var base_cost: int = 210
		options.append(_stat_mod(action_index, field, amount, "%s +%d" % [_status_label(field), amount], base_cost * amount * amount, "status"))
	return options

static func _pattern_upgrade_options(action: Dictionary, element: Dictionary) -> Array:
	var action_index: int = int(element.get("action_index", -1))
	var pattern: Array = (action.get("pattern", []) as Array).duplicate(true)
	var options: Array = []
	var territory_multiplier: int = 2 if action.has("surface") or str(action.get("type", "")) == "detonate" else 1
	if str(action.get("surface", "")) == "electrified":
		# Conduction needs cardinally connected territory. Expand its frontier,
		# never offer isolated diagonals that only work as Chain relays.
		var frontier: Array = []
		for offset_var: Variant in pattern:
			var origin: Vector2i = _offset_to_vector(offset_var)
			for delta: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var candidate: Vector2i = origin + delta
				var pair: Array = [candidate.x, candidate.y]
				if not pattern.has(pair) and not frontier.has(pair):
					frontier.append(pair)
		if not frontier.is_empty():
			options.append({"kind": "pattern_add", "action_index": action_index, "label": "Add %d tiles" % frontier.size(), "offsets": frontier, "cost_base": 460 * frontier.size()})
		return options
	var diagonal_offsets: Array = [[1, 1], [1, -1], [-1, 1], [-1, -1]]
	var added_diagonals: int = _missing_offsets(pattern, diagonal_offsets).size()
	if added_diagonals > 0:
		options.append({
			"kind": "pattern_add",
			"action_index": action_index,
			"label": "Add %d tiles" % added_diagonals,
			"offsets": diagonal_offsets,
			"cost_base": 920 * territory_multiplier
		})
	var extended_cross: Array = [[2, 0], [-2, 0], [0, 2], [0, -2]]
	var added_outer_tiles: int = _missing_offsets(pattern, extended_cross).size()
	if added_outer_tiles > 0:
		options.append({
			"kind": "pattern_add",
			"action_index": action_index,
			"label": "Add %d tiles" % added_outer_tiles,
			"offsets": extended_cross,
			"cost_base": 1080 * territory_multiplier
		})
	return options

static func _action_upgrade_options(card: Dictionary, _element: Dictionary) -> Array:
	if (card.get("actions", []) as Array).size() >= 4:
		return []
	var options: Array = []
	var has_targeted_action: bool = false
	for action_var: Variant in card.get("actions", []):
		if typeof(action_var) != TYPE_DICTIONARY:
			continue
		var action: Dictionary = action_var as Dictionary
		var action_type: String = str(action.get("type", ""))
		# Mirrors CombatEngine.player_action_needs_target for every wave-4 family:
		# a card that already asks for a target never gains a second decision.
		if action_type in ["move", "blink", "melee", "ranged", "push", "pull", "illusion", "illuminate", "outcrop", "swap", "stagger", "illusion_swap", "destroy_illusion", "burst_terrain"] or (action_type in ["aoe", "surface", "detonate", "consume_surface", "convert_surface", "discharge", "meteor_marks"] and int(action.get("range", 0)) > 0) or (action_type == "force_area" and str(action.get("center", "self")) == "target"):
			has_targeted_action = true
			break
	if not has_targeted_action:
		options.append({
			"kind": "action_add",
			"label": "Add Move 1",
			"action": {"type": "move", "range": 1},
			"cost_base": 360
		})
	options.append_array([
		{
			"kind": "action_add",
			"label": "Add Block 3",
			"action": {"type": "block", "amount": 3},
			"cost_base": 360
		},
		{
			"kind": "action_add",
			"label": "Add Draw 1",
			"action": {"type": "draw", "amount": 1},
			"cost_base": 680
		}
	])
	return options

static func _stat_mod(action_index: int, field: String, amount: int, label: String, cost_base: int, kind: String = "stat") -> Dictionary:
	return {
		"kind": kind,
		"action_index": action_index,
		"field": field,
		"amount": amount,
		"label": label,
		"cost_base": cost_base
	}

static func _apply_card_mods(card: Dictionary, mods: Array) -> Dictionary:
	var next_card: Dictionary = card.duplicate(true)
	for mod_var: Variant in mods:
		if typeof(mod_var) != TYPE_DICTIONARY:
			continue
		next_card = _apply_card_mod(next_card, mod_var as Dictionary)
	return next_card

static func _apply_relic_card_effects(card: Dictionary, relic_ids_list: Array) -> Dictionary:
	if relic_ids_list.is_empty():
		return card.duplicate(true)
	return _apply_relic_card_effect_list(card, relic_effects_for_ids(relic_ids_list))

static func _card_action_mod_uses_play_time(effect: Dictionary) -> bool:
	return str(effect.get("type", "")) == "card_action_mod" and (effect.has("min_time") or effect.has("max_time"))

static func actions_with_play_time_modifiers(card: Dictionary, actions: Array, time: int) -> Array:
	var priced: Dictionary = card.duplicate(false)
	priced["time"] = time
	priced["actions"] = actions
	for effect: Dictionary in card.get("_priced_action_effects", []):
		priced = _apply_relic_action_mod(priced, effect)
	return priced["actions"]

static func _apply_relic_card_effect_list(card: Dictionary, effects: Array[Dictionary]) -> Dictionary:
	var next_card: Dictionary = card.duplicate(true)
	for effect: Dictionary in effects:
		match str(effect.get("type", "")):
			"card_action_mod":
				if not _card_action_mod_uses_play_time(effect):
					next_card = _apply_relic_action_mod(next_card, effect)
			"card_append_action":
				next_card = _apply_relic_append_action(next_card, effect)
	return next_card

static func _apply_relic_action_mod(card: Dictionary, effect: Dictionary) -> Dictionary:
	if not _relic_effect_matches_card(card, effect):
		return card
	var actions: Array = (card.get("actions", []) as Array).duplicate(true)
	for index: int in range(actions.size()):
		if typeof(actions[index]) != TYPE_DICTIONARY:
			continue
		var action: Dictionary = (actions[index] as Dictionary).duplicate(true)
		if not _relic_effect_matches_action(action, effect):
			continue
		var field: String = str(effect.get("field", ""))
		if field.is_empty():
			continue
		var before_value: Variant = action.get(field, null)
		if typeof(effect.get("value", null)) == TYPE_BOOL:
			action[field] = bool(effect.get("value", false))
		elif field == "pierce":
			action[field] = true
		else:
			action[field] = int(action.get(field, 0)) + scaled_action_field_delta(
				str(action.get("type", "")),
				field,
				int(effect.get("amount", effect.get("value", 0)))
			)
		action = _record_relic_action_modifier(action, effect, field, before_value, action.get(field, null))
		actions[index] = action
	var next_card: Dictionary = card.duplicate(true)
	next_card["actions"] = actions
	return next_card

static func _apply_relic_append_action(card: Dictionary, effect: Dictionary) -> Dictionary:
	if not _relic_effect_matches_card(card, effect):
		return card
	if not _relic_effect_matches_card_action_requirement(card, effect):
		return card
	var appended_action: Variant = effect.get("action", {})
	if typeof(appended_action) != TYPE_DICTIONARY:
		return card
	var actions: Array = (card.get("actions", []) as Array).duplicate(true)
	var action: Dictionary = (appended_action as Dictionary).duplicate(true)
	action = _scale_action_fixed_point(action)
	action = _record_relic_action_modifier(action, effect, "_action", null, action.get("type", ""))
	actions.append(action)
	var next_card: Dictionary = card.duplicate(true)
	next_card["actions"] = actions
	return next_card

static func _record_relic_action_modifier(action: Dictionary, effect: Dictionary, field: String, before_value: Variant, after_value: Variant) -> Dictionary:
	var next_action: Dictionary = action.duplicate(true)
	var modifiers_by_field: Dictionary = {}
	if typeof(next_action.get("_modifiers", {})) == TYPE_DICTIONARY:
		modifiers_by_field = (next_action.get("_modifiers", {}) as Dictionary).duplicate(true)
	var field_modifiers: Array = []
	if typeof(modifiers_by_field.get(field, [])) == TYPE_ARRAY:
		field_modifiers = (modifiers_by_field.get(field, []) as Array).duplicate(true)
	field_modifiers.append({
		"source": _relic_effect_source_name(effect),
		"amount": _relic_modifier_amount(effect, before_value, after_value),
		"label": _relic_modifier_label(effect, field, before_value, after_value),
		"field": field,
		"before": _duplicate_variant(before_value),
		"after": _duplicate_variant(after_value)
	})
	modifiers_by_field[field] = field_modifiers
	next_action["_modifiers"] = modifiers_by_field
	return next_action

static func _relic_modifier_amount(effect: Dictionary, before_value: Variant, after_value: Variant) -> int:
	if typeof(before_value) in [TYPE_INT, TYPE_FLOAT] and typeof(after_value) in [TYPE_INT, TYPE_FLOAT]:
		return int(after_value) - int(before_value)
	if typeof(effect.get("amount", null)) in [TYPE_INT, TYPE_FLOAT]:
		return int(effect.get("amount", 0))
	if typeof(effect.get("value", null)) in [TYPE_INT, TYPE_FLOAT]:
		return int(effect.get("value", 0))
	return 0

static func _relic_modifier_label(effect: Dictionary, field: String, before_value: Variant, after_value: Variant) -> String:
	var label: String = str(effect.get("modifier_label", ""))
	if not label.is_empty():
		return label
	if field == "_action":
		return "added action"
	if typeof(after_value) == TYPE_BOOL:
		return "adds %s" % field.capitalize()
	var amount: int = _relic_modifier_amount(effect, before_value, after_value)
	return "%s %s" % [("%+d" % amount).replace("-", "−"), field.replace("_", " ")]

static func _relic_effect_source_name(effect: Dictionary) -> String:
	if effect.has("source_name"):
		return str(effect["source_name"])
	var relic_id: String = str(effect.get("relic_id", ""))
	var relic: Dictionary = relic_def(relic_id)
	return str(relic.get("name", relic_id))

static func _relic_effect_matches_card(card: Dictionary, effect: Dictionary) -> bool:
	var element: String = str(effect.get("element", ""))
	if not element.is_empty() and element != card_element_from_def(card):
		return false
	var action_types: Array[String] = _relic_card_action_types(card)
	for required_type_var: Variant in effect.get("requires_action_types", []):
		if not action_types.has(str(required_type_var)):
			return false
	var any_required: Array = effect.get("requires_any_action_types", [])
	if not any_required.is_empty():
		var matched_any: bool = false
		for required_type_var: Variant in any_required:
			if action_types.has(str(required_type_var)):
				matched_any = true
				break
		if not matched_any:
			return false
	for excluded_type_var: Variant in effect.get("excludes_action_types", []):
		if action_types.has(str(excluded_type_var)):
			return false
	var action_count: int = (card.get("actions", []) as Array).size()
	if effect.has("min_action_count") and action_count < int(effect.get("min_action_count", 0)):
		return false
	if effect.has("max_action_count") and action_count > int(effect.get("max_action_count", action_count)):
		return false
	var card_time: int = int(card.get("time", 0))
	if effect.has("min_time") and card_time < int(effect.get("min_time", 0)):
		return false
	if effect.has("max_time") and card_time > int(effect.get("max_time", card_time)):
		return false
	if effect.has("min_health_cost") and int(card.get("health_cost", 0)) < int(effect.get("min_health_cost", 0)):
		return false
	if effect.has("burn_card") and bool(card.get("burn", false)) != bool(effect.get("burn_card", false)):
		return false
	return true

static func _relic_card_action_types(card: Dictionary) -> Array[String]:
	var result: Array[String]
	for action_var: Variant in card.get("actions", []):
		if typeof(action_var) != TYPE_DICTIONARY:
			continue
		var action_type: String = str((action_var as Dictionary).get("type", ""))
		if not action_type.is_empty() and not result.has(action_type):
			result.append(action_type)
		if not str((action_var as Dictionary).get("surface", "")).is_empty() and not result.has("surface"):
			result.append("surface")
		if (int((action_var as Dictionary).get("illuminate_radius", 0)) > 0 or (action_var as Dictionary).has("trail_light")) and not result.has("illuminate"):
			result.append("illuminate")
		if typeof((action_var as Dictionary).get("rewards", null)) == TYPE_ARRAY:
			for reward_type: String in _relic_card_action_types({"actions": (action_var as Dictionary)["rewards"]}):
				if not result.has(reward_type):
					result.append(reward_type)
	return result

static func _relic_effect_matches_action(action: Dictionary, effect: Dictionary) -> bool:
	if effect.has("min_range") and int(action.get("range", 0)) < int(effect["min_range"]):
		return false
	var action_types: Array = effect.get("action_types", [])
	if not action_types.is_empty() and not action_types.has(str(action.get("type", ""))):
		return false
	var required_field: String = str(effect.get("requires_field", ""))
	if not required_field.is_empty() and not _action_has_field_or_surface_bonus(action, required_field):
		return false
	return true

static func _relic_effect_matches_card_action_requirement(card: Dictionary, effect: Dictionary) -> bool:
	var required_field: String = str(effect.get("requires_field", ""))
	var required_type: String = str(effect.get("requires_action_type", ""))
	if required_field.is_empty() and required_type.is_empty():
		return true
	if required_field.is_empty():
		return _relic_card_action_types(card).has(required_type)
	for action_var: Variant in card.get("actions", []):
		if typeof(action_var) != TYPE_DICTIONARY:
			continue
		var action: Dictionary = action_var
		if not required_type.is_empty() and str(action.get("type", "")) != required_type:
			continue
		if not required_field.is_empty() and not _action_has_field_or_surface_bonus(action, required_field):
			continue
		return true
	return false

static func _action_has_field_or_surface_bonus(action: Dictionary, field: String) -> bool:
	var value: Variant = action.get(field, null)
	if (typeof(value) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL] and int(value) > 0) or (typeof(value) == TYPE_STRING and not str(value).is_empty()):
		return true
	var raw_bonus: Variant = action.get("surface_bonus", {})
	if typeof(raw_bonus) != TYPE_DICTIONARY:
		return false
	return int((raw_bonus as Dictionary).get(field, 0)) > 0

static func _tag_card_actions_for_combat(card: Dictionary) -> Dictionary:
	var next_card: Dictionary = card.duplicate(true)
	var expend: bool = preload("res://scripts/surface_expend_rules.gd").definition_uses_expend(card)
	var element_id: String = card_element_from_def(card)
	var card_action_types: Array[String] = _relic_card_action_types(card)
	var actions: Array = (next_card.get("actions", []) as Array).duplicate(true)
	for index: int in range(actions.size()):
		if typeof(actions[index]) != TYPE_DICTIONARY:
			continue
		var action: Dictionary = (actions[index] as Dictionary).duplicate(true)
		action["_card_element"] = element_id
		action["_card_surface_consume"] = expend
		action["_card_action_types"] = card_action_types.duplicate()
		# A follow-up which reuses this target must not require a second click.
		# Preserve ordinary unit targets while admitting ground useful to that effect.
		if str(action.get("type", "")) in ["melee", "ranged", "aoe", "push", "pull"]:
			for later_index: int in range(index + 1, actions.size()):
				var later: Dictionary = actions[later_index]
				var target_mode: String = str(later.get("target", ""))
				if target_mode == "previous_target":
					if str(later.get("type", "")) == "detonate":
						action["_ground_target_surface"] = str(later.get("_detonate_surface", "fire"))
					if str(later.get("type", "")) == "surface" or later.has("surface"):
						action["_ground_target_any"] = true
				elif target_mode != "player" and (int(later.get("range", 0)) > 0 or str(later.get("type", "")) in ["melee", "ranged", "move", "blink", "push", "pull", "illusion"]):
					break
		actions[index] = action
	next_card["actions"] = actions
	return next_card

static func _apply_card_mod(card: Dictionary, mod: Dictionary) -> Dictionary:
	var next_card: Dictionary = card.duplicate(true)
	var actions: Array = (next_card.get("actions", []) as Array).duplicate(true)
	var action_index: int = int(mod.get("action_index", -1))
	if str(mod.get("kind", "")) == "action_add":
		var added_action: Variant = mod.get("action", {})
		if typeof(added_action) == TYPE_DICTIONARY and str((added_action as Dictionary).get("type", "")) in ["move", "block", "draw"]:
			actions.append((added_action as Dictionary).duplicate(true))
			next_card["actions"] = actions
		return next_card
	if action_index < 0 or action_index >= actions.size() or typeof(actions[action_index]) != TYPE_DICTIONARY:
		return next_card
	var action: Dictionary = (actions[action_index] as Dictionary).duplicate(true)
	match str(mod.get("kind", "")):
		"pattern_add":
			action["pattern"] = _pattern_with_added_offsets((action.get("pattern", []) as Array), mod.get("offsets", []) as Array)
		_:
			var field: String = str(mod.get("field", ""))
			if field in ["damage", "range", "amount", "health", "expose"]:
				action[field] = int(action.get(field, 0)) + int(mod.get("amount", 0))
	actions[action_index] = action
	next_card["actions"] = actions
	return next_card

static func _pattern_with_added_offsets(pattern: Array, offsets: Array) -> Array:
	var result: Array = pattern.duplicate(true)
	var seen: Dictionary = {}
	for existing_var: Variant in result:
		var offset: Vector2i = _offset_to_vector(existing_var)
		seen[offset] = true
	for offset_var: Variant in offsets:
		var offset: Vector2i = _offset_to_vector(offset_var)
		if seen.has(offset):
			continue
		seen[offset] = true
		result.append([offset.x, offset.y])
	return result

static func _missing_offsets(pattern: Array, offsets: Array) -> Array:
	var seen: Dictionary = {}
	for existing_var: Variant in pattern:
		seen[_offset_to_vector(existing_var)] = true
	var missing: Array = []
	for offset_var: Variant in offsets:
		var offset: Vector2i = _offset_to_vector(offset_var)
		if not seen.has(offset):
			missing.append([offset.x, offset.y])
	return missing

static func _offset_to_vector(value: Variant) -> Vector2i:
	match typeof(value):
		TYPE_VECTOR2I:
			return value
		TYPE_ARRAY:
			var pair: Array = value
			if pair.size() >= 2:
				return Vector2i(int(pair[0]), int(pair[1]))
		TYPE_DICTIONARY:
			var dict: Dictionary = value
			return Vector2i(int(dict.get("x", 0)), int(dict.get("y", 0)))
	return Vector2i.ZERO

static func _card_value(card: Dictionary) -> float:
	var total: float = 0.0
	for action_var: Variant in card.get("actions", []):
		if typeof(action_var) != TYPE_DICTIONARY:
			continue
		total += _action_value(action_var as Dictionary)
	total -= float(int(card.get("health_cost", 0))) * 1.6
	if bool(card.get("burn", false)):
		total -= 1.2
	return total

static func _action_value(action: Dictionary) -> float:
	var action_type: String = str(action.get("type", ""))
	var value: float = 0.0
	match action_type:
		"melee":
			value += float(int(action.get("damage", 0))) * 1.05
			value += float(maxi(0, int(action.get("range", 1)) - 1)) * 0.5
		"ranged":
			value += float(int(action.get("damage", 0))) * 1.0
			value += float(int(action.get("range", 0))) * 0.22
		"aoe", "detonate":
			value += float(int(action.get("damage", 0))) * (0.95 if action_type == "detonate" else 1.35)
			value += float(int(action.get("range", 0))) * 0.25
			value += float((action.get("pattern", []) as Array).size()) * 0.15
		"push":
			value += float(int(action.get("damage", 0))) * 0.9
			value += float(int(action.get("push", 0))) * 0.9
			value += float(int(action.get("range", 0))) * 0.18
		"pull":
			value += float(int(action.get("damage", 0))) * 0.9
			value += float(int(action.get("pull", 0))) * 0.65
			value += float(int(action.get("range", 0))) * 0.18
		"surface":
			value += float(int(action.get("range", 0))) * 0.30
		"move":
			value += float(int(action.get("range", 0))) * 0.75
		"blink":
			value += float(int(action.get("range", 0))) * 0.95
		"block":
			value += float(int(action.get("amount", 0))) * 0.62
		"stoneskin":
			value += float(int(action.get("amount", 0))) * 0.88
		"heal":
			value += float(int(action.get("amount", 0))) * 1.35
		"draw":
			value += float(int(action.get("amount", 0))) * 2.4
		"card_play":
			value += float(int(action.get("amount", 0))) * 2.0
		"illusion":
			value += float(int(action.get("health", action.get("amount", 0)))) * 0.95
			value += float(int(action.get("range", 0))) * 0.28
		"illuminate":
			value += float(int(action.get("radius", 1))) * 0.85
			value += float(int(action.get("range", 0))) * 0.10 + 0.90
		"vision":
			var duration: int = int(action.get("duration", 1))
			value += float(3 if duration < 0 else maxi(1, duration)) * 2.2
		# Wave-3 tempo and reactive actions (spec/card_keywords_wave3.md). Their
		# bonuses are conditional, so they price below a printed hit.
		"next_attack":
			value += float(int(action.get("damage", 0))) * 0.85
			if bool(action.get("pierce", false)):
				value += 1.1
			var per_tile: Variant = action.get("per_tile_moved", {})
			if typeof(per_tile) == TYPE_DICTIONARY:
				value += float(int((per_tile as Dictionary).get("max", 0))) * 0.5
		"retaliate":
			value += float(int(action.get("amount", 0))) * 0.55
			value += float(int(action.get("push", 0))) * 0.4
		"quicken":
			value += float(int(action.get("amount", 0))) * 0.6
		# Wave-4 damage types (spec/card_mechanics_surfaces.md,
		# spec/card_mechanics_illusions_terrain.md). Selectors and surface networks
		# reach several enemies; delayed marks and terrain/illusion blasts need setup.
		"all_enemies", "convert_surface", "discharge":
			value += float(int(action.get("damage", 0))) * 1.2
			value += float(mini(int(action.get("range", 0)), 8)) * 0.2
		"meteor_marks":
			value += float(int(action.get("damage", 0))) * 1.0
			value += float(int(action.get("range", 0))) * 0.25
			value += float((action.get("pattern", []) as Array).size()) * 0.15
		"burst_terrain", "destroy_illusion":
			value += float(int(action.get("damage", 0)) + int(action.get("line_damage", 0))) * 0.95
			value += float(mini(int(action.get("range", 0)), 8)) * 0.2
	value += float(int(action.get("expose", 0))) * 0.95
	value += float(int(action.get("shock", 0))) * 2.4
	if bool(action.get("immobilize", false)):
		value += 1.7
	value += float(int(action.get("chain", 0))) * 1.5
	if bool(action.get("pierce", false)) and action_type in ATTACK_ACTION_TYPES:
		value += 1.1
	if not str(action.get("surface", "")).is_empty():
		var footprint: Array = action.get("surface_pattern", action.get("pattern", [[0, 0]])) as Array
		# Persistent territory has a finite setup premium. The cohort scorer owns
		# combat balance; this local proxy prices incremental campfire upgrades.
		value += 0.8 + sqrt(float(maxi(1, footprint.size()))) * 0.75
	if action_type == "consume_surface":
		for reward_var: Variant in action.get("rewards", []):
			if typeof(reward_var) == TYPE_DICTIONARY:
				value += _action_value(reward_var as Dictionary) * 0.55
	value += _surface_bonus_value(action, action_type)
	return value * (0.62 if action.has("requires_surface") else 1.0)

static func _surface_bonus_value(action: Dictionary, action_type: String) -> float:
	var raw: Variant = action.get("surface_bonus", {})
	if typeof(raw) != TYPE_DICTIONARY or (raw as Dictionary).is_empty():
		return 0.0
	var bonus: Dictionary = (raw as Dictionary).duplicate(true)
	bonus["type"] = action_type
	bonus.erase("surface")
	bonus.erase("subject")
	bonus.erase("present")
	bonus.erase("surface_bonus")
	return _action_value(bonus) * 0.62
