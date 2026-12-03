extends RefCounted

const History = preload("res://scripts/starter_deck_history.gd")

const DEFAULT := "steel"
const STATE_KEY := "starter_deck"
const UNLOCKED_KEY := "unlocked_starter_decks"
const RECEIPTS_KEY := "starter_deck_unlock_runs"
const LAST_RUN_KEY := "last_starter_deck_run"
const HISTORY_KEY := "starter_deck_history_version"
const HISTORY_VERSION := 1
const MENU_REQUEST := &"labyrinth_requested_starter_deck"

# Read once on demand. Profile normalization can also run on a disk worker.
static func catalog() -> Array:
	_catalog_mutex.lock()
	if _catalog.is_empty():
		_catalog.assign(JSON.parse_string(FileAccess.get_file_as_string("res://data/starter_decks.json")))
	_catalog_mutex.unlock()
	return _catalog

static var _catalog: Array
static var _catalog_mutex := Mutex.new()

static func deck(id: Variant) -> Dictionary:
	for row: Dictionary in catalog():
		if row["id"] == id: return row
	return catalog().front()

static func run_deck(state: Dictionary) -> String:
	return deck(state.get(STATE_KEY, DEFAULT))["id"]

static func has_elemental_deck(profile: Dictionary) -> bool:
	for row: Dictionary in catalog():
		if row["id"] != DEFAULT and unlocked(profile, row["id"]): return true
	return false

static func unlocked(profile: Dictionary, id: String) -> bool:
	return id == DEFAULT or id in profile.get(UNLOCKED_KEY, [])

static func selection(profile: Dictionary, requested: String) -> String:
	return deck(requested)["id"] if unlocked(profile, requested) else DEFAULT

static func last_deck(profile: Dictionary) -> String:
	return selection(profile, str(profile.get(LAST_RUN_KEY, {}).get(STATE_KEY, DEFAULT)))

static func normalize_profile(profile: Dictionary, records: Variant) -> void:
	var receipts := _normalized_receipts(profile.get(RECEIPTS_KEY))
	var known: Dictionary = _id_set(profile.get(UNLOCKED_KEY, []))
	known.merge(receipts)
	if int(profile.get(HISTORY_KEY, 0)) < HISTORY_VERSION:
		for dragon: String in History.killed_dragons(profile, records):
			var id: String = _deck_for_dragon(dragon)
			if not id.is_empty(): known[id] = true
		profile[HISTORY_KEY] = HISTORY_VERSION
	profile[UNLOCKED_KEY] = _ordered_ids(known)
	if not receipts.is_empty(): profile[RECEIPTS_KEY] = receipts
	else: profile.erase(RECEIPTS_KEY)
	var latest := _last_run(profile.get(LAST_RUN_KEY))
	if not latest.is_empty(): profile[LAST_RUN_KEY] = latest
	else: profile.erase(LAST_RUN_KEY)

static func merge_profile(target: Dictionary, source: Dictionary, prefer_source_receipts: bool = false) -> void:
	var known := _id_set(target.get(UNLOCKED_KEY, []))
	known.merge(_id_set(source.get(UNLOCKED_KEY, [])))
	var receipts := _normalized_receipts(target.get(RECEIPTS_KEY))
	receipts.merge(_normalized_receipts(source.get(RECEIPTS_KEY)), prefer_source_receipts)
	known.merge(receipts)
	target[UNLOCKED_KEY] = _ordered_ids(known)
	if not receipts.is_empty(): target[RECEIPTS_KEY] = receipts
	var latest := _last_run(source.get(LAST_RUN_KEY))
	var current := _last_run(target.get(LAST_RUN_KEY))
	if not latest.is_empty() and (current.is_empty() or int(latest["run_index"]) > int(current["run_index"])):
		target[LAST_RUN_KEY] = latest

static func remember_run(profile: Dictionary, state: Dictionary) -> void:
	if state.is_empty() or bool(state.get("debug_boss_run", false)): return
	var index: int = int(state.get("run_index", 0))
	if index >= int(profile.get(LAST_RUN_KEY, {}).get("run_index", -1)):
		profile[LAST_RUN_KEY] = {"run_index": index, STATE_KEY: run_deck(state)}

static func retain_chronicle_kills(profile: Dictionary, record: Dictionary) -> void:
	# A terminal checkpoint written before starter decks may reach Chronicle
	# settlement after the standalone profile has already migrated.
	var kills: Variant = record.get("dragon_kill_ids")
	if not kills is Array: return
	var known := _id_set(profile.get(UNLOCKED_KEY, []))
	for dragon: String in kills:
		var id: String = _deck_for_dragon(dragon)
		if not id.is_empty(): known[id] = true
	profile[UNLOCKED_KEY] = _ordered_ids(known)

static func record_kills(profile: Dictionary, state: Dictionary) -> bool:
	if state.is_empty() or bool(state.get("debug_boss_run", false)): return false
	var known := _id_set(profile.get(UNLOCKED_KEY, []))
	var receipts := _normalized_receipts(profile.get(RECEIPTS_KEY))
	var changed := false
	for dragon: String in state.get("run_stats", {}).get("dragons_slain", []):
		var id: String = _deck_for_dragon(dragon)
		if id.is_empty() or known.has(id): continue
		known[id] = true
		receipts[id] = _run_identity(state)
		changed = true
	if changed:
		profile[UNLOCKED_KEY] = _ordered_ids(known)
		profile[RECEIPTS_KEY] = receipts
	return changed

static func unlocked_this_run(profile: Dictionary, state: Dictionary) -> Array[String]:
	var result: Array[String]
	var receipts := _normalized_receipts(profile.get(RECEIPTS_KEY))
	var identity := _run_identity(state)
	for row: Dictionary in catalog():
		if receipts.get(row["id"], "") == identity: result.append(row["id"])
	return result

static func _deck_for_dragon(dragon: String) -> String:
	if not dragon.is_empty():
		for row: Dictionary in catalog():
			if row["dragon_id"] == dragon: return row["id"]
	return ""

static func _id_set(value: Variant) -> Dictionary:
	var result: Dictionary = {}
	if value is Array:
		for id: Variant in value:
			result[str(id)] = true
	return result

static func _ordered_ids(known: Dictionary) -> Array:
	var ids: Array = []
	for row: Dictionary in catalog():
		if row["id"] == DEFAULT or known.has(row["id"]): ids.append(row["id"])
	return ids

static func _normalized_receipts(value: Variant) -> Dictionary:
	var result: Dictionary = {}
	if value is Dictionary:
		for row: Dictionary in catalog():
			var id: String = row["id"]
			var owner: Variant = value.get(id)
			if id != DEFAULT and owner is String and not owner.is_empty(): result[id] = owner
	return result

static func _last_run(value: Variant) -> Dictionary:
	if not value is Dictionary or int(value.get("run_index", -1)) < 0: return {}
	return {"run_index": int(value["run_index"]), STATE_KEY: run_deck(value)}

static func _run_identity(state: Dictionary) -> String:
	var analytics: Dictionary = state.get("analytics", {})
	var analytics_id: String = str(analytics.get("run_id", "")) if not bool(analytics.get("run_id_minted_on_load", false)) else ""
	return analytics_id if not analytics_id.is_empty() else "run:%d:seed:%d" % [int(state.get("run_index", 0)), int(state.get("seed", 0))]
