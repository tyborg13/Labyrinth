extends RefCounted
## Chronicle facts (absent before the first completed run): last_outcome, last_killer
## (enemy id), last_killer_kind (normal, guardian, dragon, or recorded cause),
## last_section (1-based), last_dragons_slain and last_first_kills (id arrays),
## last_depth, last_new_depth, last_minutes (fractional), last_seeded.
## Profile facts: runs_total (completed Chronicle runs), victories_total (victory
## outcomes), defeat_streak and victory_streak (consecutive retained Chronicle
## rows), level, levels_since_met, dragons_ever,
## first_meeting_seen, awakening_due, umbra_warning_due.
## Live facts (when a run is supplied): section (1-based), health_pct (0–100),
## embers_held, deck_size, relic_count, dragons_slain_this_run, met_this_run.
## NPC memory also supplies times_met, runs_since_met, seen_once and recent.
## scavenger_shop_panel distinguishes the built-in shop welcome from the legacy
## room dialogue list. Token values are separate from predicate facts.

const Profile = preload("res://scripts/progression_store.gd")
const Memory = preload("res://scripts/npc_line_memory.gd")
const Chronicle = preload("res://scripts/chronicle_rules.gd")
const Score = preload("res://scripts/run_score_rules.gd")
const Data = preload("res://scripts/game_data.gd")

const Decks = preload("res://scripts/starter_deck_rules.gd")
const Dragons = preload("res://scripts/dragon_boss_library.gd")

static func collect(npc: String, profile: Dictionary, state: Dictionary, shop_panel: bool = false) -> Dictionary:
	var records: Array = profile.get(Profile.CHRONICLE_RECORDS_KEY, [])
	var last: Dictionary = records.front() if not records.is_empty() else {}
	var totals: Dictionary = Profile.chronicle_totals(profile)
	var full_history: bool = int(totals["runs"]) <= records.size()
	var memory: Dictionary = Memory.for_npc(profile, npc)
	var run_counter: int = int(profile.get("run_counter", 0))
	var run_index: int = int(state.get("run_index", run_counter))
	var level: int = int(profile.get("level", 1))
	var facts: Dictionary = {
		"runs_total": maxi(int(totals["runs"]), records.size()),
		"victories_total": maxi(int(totals["escapes"]) + int(totals.get("demo_clears", 0)), _count_outcome(records, "victory")),
		"defeat_streak": _streak(records, "defeat"), "victory_streak": _streak(records, "victory"),
		"level": level, "levels_since_met": maxi(0, level - int(memory.get("last_met_level", level))),
		"dragons_ever": Chronicle.dragons_ever(profile),
		"first_meeting_seen": bool(profile.get(Profile.EMACIATED_FIRST_MEETING_SEEN_KEY, false)),
		"awakening_due": Profile.emaciated_awakening_is_due(profile),
		"umbra_warning_due": Profile.umbra_warning_is_due(profile, run_index),
		"times_met": int(memory.get("times_met", 0)),
		"runs_since_met": maxi(0, run_counter - int(memory["last_met_run"])) if memory.has("last_met_run") else 0,
		"seen_once": memory.get("seen_once", []).duplicate(), "recent": memory.get("recent", []).duplicate(),
		"scavenger_shop_panel": shop_panel
	}
	if not last.is_empty():
		facts.merge({
			"last_outcome": str(last["outcome"]), "last_killer": str(last.get("killer_id", "")),
			"last_killer_kind": Chronicle.dialogue_killer_kind(last, profile),
			"last_section": int(last.get("section_index", 0)) + 1,
			"last_dragons_slain": Chronicle.slain_dragon_ids(last),
			"last_first_kills": _first_kills(records, full_history),
			"last_depth": int(last.get("umbra_depth", 0)), "last_new_depth": _new_depth(records, full_history, Profile.deepest_completed_umbra_depth(profile)),
			"last_minutes": float(last.get("run_seconds", 0)) / 60.0, "last_seeded": bool(last.get("seeded", false))
		})
	if not state.is_empty():
		var location: Dictionary = Score.location(state)
		var stats: Dictionary = state.get("run_stats", {})
		facts.merge({
			"section": maxi(1, int(location["section"])),
			"health_pct": clampf(100.0 * float(state.get("player_hp", 0)) / maxf(1.0, float(state.get("player_max_hp", 1))), 0.0, 100.0),
			"embers_held": int(state.get("held_embers", 0)),
			"deck_size": (state.get("deck_cards", []) as Array).size(), "relic_count": (state.get("relics", []) as Array).size(),
			"dragons_slain_this_run": Score.string_ids(stats.get("dragons_slain", [])),
			"met_this_run": int(memory.get("met_this_run", 0)) if memory.get("last_met_run", -1) == run_index else 0
		})
	return facts

static func tokens(npc: String, facts: Dictionary, profile: Dictionary, state: Dictionary) -> Dictionary:
	var records: Array = profile.get(Profile.CHRONICLE_RECORDS_KEY, [])
	var last: Dictionary = records.front() if not records.is_empty() else {}
	var entrance: bool = npc == "emaciated_man"
	var slain: Array = facts.get("last_dragons_slain" if entrance else "dragons_slain_this_run", [])
	var section: String = str(last.get("section_name", "")) if entrance else str(Score.location(state)["biome_name"])
	return {
		"killer_name": _enemy_name(str(facts.get("last_killer", ""))),
		"dragon_name": _enemy_name(str(slain.back())) if not slain.is_empty() else "",
		"section_name": Chronicle.display_section_name(section) if not section.is_empty() else "",
		"runs_total": str(facts["runs_total"]),
		"deck_name": str(Decks.deck(Decks.run_deck(state)).get("name", "")) if not state.is_empty() else ""
	}

# Older Chronicle rows omit these receipts. Derive them only when the
# retained Chronicle covers the profile's recorded history.
static func _first_kills(records: Array, full_history: bool) -> Array:
	var last: Dictionary = records.front()
	if last.has("first_dragon_kills"): return last["first_dragon_kills"].duplicate()
	var first: Array[String]
	if not full_history: return first
	var prior: Dictionary = {}
	for record: Dictionary in records.slice(1):
		for id: String in Chronicle.slain_dragon_ids(record): prior[id] = true
	for id: String in Chronicle.slain_dragon_ids(last):
		if not prior.has(id): first.append(id)
	return first

static func _new_depth(records: Array, full_history: bool, deepest_completed: int) -> bool:
	var last: Dictionary = records.front()
	if bool(last.get("seeded", false)): return false
	if last.has("new_depth"): return bool(last["new_depth"])
	if not full_history: return false
	var depth: int = int(last.get("umbra_depth", 0))
	if depth <= 0 or depth < deepest_completed: return false
	for record: Dictionary in records.slice(1):
		if int(record.get("umbra_depth", 0)) >= depth: return false
	return true

static func _enemy_name(id: String) -> String:
	var name: String = str(Data.enemy_def(id).get("name", "")) if not id.is_empty() else ""
	if name.is_empty(): return ""
	if id == "crawler": return "Crawler"
	return Score.dragon_name(id) if Dragons.is_dragon_boss_id(id) else name

static func _count_outcome(records: Array, outcome: String) -> int:
	var count: int = 0
	for record: Dictionary in records:
		if record.get("outcome") == outcome: count += 1
	return count

static func _streak(records: Array, outcome: String) -> int:
	var count: int = 0
	for record: Dictionary in records:
		if record.get("outcome") != outcome: break
		count += 1
	return count
