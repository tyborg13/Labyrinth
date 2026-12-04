extends RefCounted

const DemoBuild = preload("res://scripts/demo_build.gd")
const StarterDecks = preload("res://scripts/starter_deck_rules.gd")
const DragonHistory = preload("res://scripts/starter_deck_history.gd")
const SkillTree = preload("res://scripts/skill_tree_library.gd")
const DepthRules = preload("res://scripts/depth_rules.gd")

const LEDGER_KEY := "achievements_earned"
const MIGRATED_KEY := "achievements_retroactive_v1"
const EVENT_TYPE := "achievement_earned"
const RECEIPTS_KEY := "achievement_analytics_receipts"
const LOGGED_KEY := "achievements_logged"
const TERMINAL_OUTCOMES := ["victory", "defeat", "embrace"]
const RECOVERY := "lost_embers_recovered"
const HEIRLOOM := "heirloom_claimed"
const GRAFT := "graft"

static var _catalog: Array
static var _catalog_mutex := Mutex.new()

static func catalog() -> Array:
	_catalog_mutex.lock()
	if _catalog.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/achievements.json"))
		if data is Dictionary and data.get("achievements") is Array:
			_catalog = data["achievements"]
	_catalog_mutex.unlock()
	return _catalog

static func ledger(profile: Dictionary) -> Dictionary:
	var value: Variant = profile.get(LEDGER_KEY)
	return value if value is Dictionary else {}

static func merge(profile: Dictionary, source: Dictionary, merge_migration: bool = true) -> void:
	var current := ledger(profile)
	var incoming := ledger(source)
	if merge_migration and bool(source.get(MIGRATED_KEY, false)): profile[MIGRATED_KEY] = true
	if not profile.has(LEDGER_KEY) and not source.has(LEDGER_KEY): return
	var combined := current.duplicate()
	for api_name: String in incoming:
		var earned_at: Variant = incoming[api_name]
		if not earned_at is String or earned_at.is_empty(): continue
		if not combined.has(api_name) or earned_at < str(combined[api_name]):
			combined[api_name] = earned_at
	profile[LEDGER_KEY] = combined
	var logged: Dictionary = source.get(LOGGED_KEY, {})
	if not logged.is_empty():
		var merged_logged: Dictionary = (profile.get(LOGGED_KEY, {}) as Dictionary).duplicate()
		merged_logged.merge(logged)
		profile[LOGGED_KEY] = merged_logged
	if not source.has(RECEIPTS_KEY): return
	var receipts := analytics_receipts(profile)
	var known := {}
	for row: Dictionary in receipts:
		known[row["payload"].get("api_name", "")] = true
	for row: Dictionary in analytics_receipts(source):
		var api_name: String = row["payload"].get("api_name", "")
		if known.has(api_name) or not combined.has(api_name): continue
		receipts.append(row)
		known[api_name] = true
	if not receipts.is_empty(): profile[RECEIPTS_KEY] = receipts

static func analytics_receipts(profile: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary]
	var rows: Variant = profile.get(RECEIPTS_KEY)
	if not rows is Array: return result
	for row: Variant in rows:
		if row is Dictionary and row.get("event_type") == EVENT_TYPE and row.get("payload") is Dictionary:
			result.append(row)
	return result

static func unlogged_receipts(profile: Dictionary) -> Array[Dictionary]:
	var logged: Dictionary = profile.get(LOGGED_KEY, {})
	return analytics_receipts(profile).filter(func(row: Dictionary) -> bool:
		return not logged.get(row["payload"].get("api_name", ""), false))

static func before_settlement(state: Dictionary, settled: Dictionary) -> Dictionary:
	var progression: Dictionary = state.get("progression", {})
	if ledger(progression) == ledger(settled): return state
	var snapshot := state.duplicate(false)
	var saved := progression.duplicate(false)
	for key: String in [LEDGER_KEY, RECEIPTS_KEY, LOGGED_KEY]:
		if settled.has(key): saved[key] = settled[key]
		else: saved.erase(key)
	snapshot["progression"] = saved
	return snapshot

static func earn_settled_result(profile: Dictionary, state: Dictionary) -> void:
	var result: Dictionary = state.get("run_result", {})
	if result.get("outcome") not in TERMINAL_OUTCOMES: return
	var facts := run_facts({
		"outcome": result["outcome"], "umbra_depth": DepthRules.depth(state),
		"dragon_kill_ids": state.get("run_stats", {}).get("dragons_slain", []),
	}, result)
	earn(profile, facts)

static func earn(profile: Dictionary, facts: Dictionary = {}, retroactive: bool = false) -> void:
	if DemoBuild.is_demo(): return
	var earned := ledger(profile)
	var timestamp := ""
	var receipts: Array[Dictionary]
	for entry: Dictionary in catalog():
		var api_name: String = entry["api_name"]
		if earned.has(api_name) or not _matches(entry["condition"], profile, facts): continue
		if timestamp.is_empty():
			timestamp = Time.get_datetime_string_from_system(true) + "Z"
			earned = earned.duplicate()
			receipts = analytics_receipts(profile)
		earned[api_name] = timestamp
		receipts.append({
			"event_type": EVENT_TYPE,
			"idempotency_key": EVENT_TYPE + ":" + api_name,
			"context": facts.get("context", {}),
			"payload": {"api_name": api_name, "retroactive": retroactive},
		})
	if timestamp.is_empty(): return
	profile[LEDGER_KEY] = earned
	profile[RECEIPTS_KEY] = receipts

static func _matches(condition: Dictionary, profile: Dictionary, facts: Dictionary) -> bool:
	match str(condition["type"]):
		"dragon_slain": return condition["dragon"] in facts.get("dragons", [])
		"escape": return int(facts.get("escape_depth", -1)) >= int(condition["min_depth"])
		"feat": return condition["feat"] in facts.get("feats", [])
		"all_starting_decks":
			for deck: Dictionary in StarterDecks.catalog():
				if not StarterDecks.unlocked(profile, deck["id"]): return false
			return true
		"level": return int(profile.get("level", 1)) >= int(condition["min"])
		"mastery": return not SkillTree.chosen_mastery(profile.get("skill_ranks", {})).is_empty()
		RECOVERY, HEIRLOOM, GRAFT: return bool(facts.get(condition["type"], false))
		"descents_ended":
			return maxi(int(profile.get("chronicle_totals", {}).get("runs", 0)), profile.get("chronicle_records", []).size()) >= int(condition["min"])
		"daily_scored_ended":
			var entries: Variant = profile.get("daily_descents")
			if entries is Dictionary:
				for entry: Variant in entries.values():
					if entry is Dictionary and entry.get("status") == "ended": return true
	return false

static func run_facts(record: Dictionary, scored: Dictionary) -> Dictionary:
	var feats := {}
	_add_feats(feats, scored.get("feats", []))
	var depth := -1
	if record.get("outcome") == "victory" and not record.get("demo_clear", false):
		depth = DepthRules.depth(record)
	return {"dragons": record.get("dragon_kill_ids", []), "escape_depth": depth, "feats": feats}

static func migrate(profile: Dictionary) -> void:
	if DemoBuild.is_demo() or bool(profile.get(MIGRATED_KEY, false)) or catalog().is_empty(): return
	var records: Array = profile.get("chronicle_records", [])
	var totals: Dictionary = profile.get("chronicle_totals", {})
	var depth: int = clampi(int(profile.get("umbra_depth_unlocked", 0)), 0, DepthRules.MAX_DEPTH) - 1
	if bool(profile.get("umbra_depth_twenty_escaped", false)): depth = DepthRules.MAX_DEPTH
	if int(totals.get("escapes", 0)) > 0 or float(profile.get("best_time_seconds", 0)) > 0:
		depth = maxi(depth, clampi(int(totals.get("deepest_depth", 0)), 0, DepthRules.MAX_DEPTH))
	var feats := {}
	for record: Dictionary in records:
		if record.get("demo_clear", false): continue
		if record["outcome"] == "victory": depth = maxi(depth, DepthRules.depth(record))
		_add_feats(feats, record.get("feats", []))
	for result: Dictionary in profile.get("completed_run_results", []):
		if result.get("outcome") not in TERMINAL_OUTCOMES: continue
		# Score-only history doesn't carry a demo-clear flag. The escape row
		# distinguishes a full victory, including at Depth 0.
		if result["outcome"] == "victory":
			if not _has_score_row(result.get("lines", []), "escaped"): continue
			depth = maxi(depth, DepthRules.depth(result))
		_add_feats(feats, result.get("feats", []))
	earn(profile, {"dragons": DragonHistory.killed_dragons(profile, records), "escape_depth": depth, "feats": feats}, true)
	if not profile.has(LEDGER_KEY): profile[LEDGER_KEY] = {}
	profile[MIGRATED_KEY] = true

static func _has_score_row(rows: Array, id: String) -> bool:
	for row: Dictionary in rows:
		if row.get("id") == id: return true
	return false

static func _add_feats(ids: Dictionary, rows: Array) -> void:
	for row: Dictionary in rows:
		# Older Chronicle rows carry only the printed title. RunScoreRules'
		# canonical labels map to the same ids by lowercasing and using underscores.
		var title := str(row.get("id", row.get("title", "")))
		if not row.has("id"):
			var split := title.rfind(" ")
			var suffix := title.substr(split + 1)
			if split >= 0 and (suffix.begins_with("×") or suffix.begins_with("x")) and suffix.substr(1).is_valid_int():
				title = title.left(split)
		var id := title.to_lower().replace(" ", "_")
		if not id.is_empty(): ids[id] = true
