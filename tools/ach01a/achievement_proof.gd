extends SceneTree

const Store = preload("res://scripts/progression_store.gd")
const Rules = preload("res://scripts/achievement_rules.gd")
const Run = preload("res://scripts/run_engine.gd")
const Decks = preload("res://scripts/starter_deck_rules.gd")
const Chronicle = preload("res://scripts/chronicle_rules.gd")
const Score = preload("res://scripts/run_score_rules.gd")
const Length = preload("res://scripts/descent_length_rules.gd")
const GraftFixture = preload("res://tests/suites/graftwright_suite.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const SaveProof = preload("res://tools/ach01a/save_proof.gd")
const SteamProof = preload("res://tools/ach01a/steam_proof.gd")
const FIXTURE_DATE := "2026-12-02"
const FIXTURE_RUN_ID := "ach-01a-proof"
const MASTERY_PATH := ["kindling", "slow_burn", "kindling", "kindling", "reavers_edge", "reavers_edge", "reavers_edge", "granite"]
const FEAT_STATS := {
	"flawless": ["dragons_flawless", ["tharokh"], []],
	"unscathed": ["guardians_unscathed", ["stone_warden"], []],
	"overkill": ["max_single_hit", 20, 19],
	"chain_reaction": ["max_kills_one_card", 3, 2],
	"seeker": ["mystery_rooms_entered", 7, 6],
	"bargainer": ["events_resolved", 5, 4],
	"ember_hoard": ["max_held_embers", 400, 399],
	"last_light": ["defiance_spent", 1, 0],
	"swift": ["run_seconds", 2399.0, 2400.0],
}
const RETRO_EARNED := [
	"ACH_SLAY_THAROKH", "ACH_SLAY_VYRAKETH", "ACH_ESCAPE", "ACH_DEPTH_5", "ACH_DEPTH_10", "ACH_DEPTH_15",
	"ACH_FEAT_OVERKILL", "ACH_FEAT_BARGAINER", "ACH_LEVEL_10", "ACH_MASTERY", "ACH_ALL_DECKS", "ACH_DESCENTS_10",
]

var _failures: Array[String]
var _engine := Run.new()
var _graft: Dictionary

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	Analytics.set_storage_dir("user://ach01a_analytics")
	_graft = GraftFixture.fixture()
	for entry: Dictionary in Rules.catalog():
		var condition: Dictionary = entry["condition"]
		var id: String = entry["api_name"]
		var earned: bool = Rules.ledger(_scenario(condition, true)).has(id)
		var near_miss: bool = Rules.ledger(_scenario(condition, false)).has(id)
		OS.set_environment("LABYRINTH_DEMO", "1")
		var demo: bool = Rules.ledger(_scenario(condition, true)).has(id)
		OS.unset_environment("LABYRINTH_DEMO")
		_check(earned and not near_miss and not demo, id)
		print("ACHIEVEMENT %s earned=%s near_miss=%s demo=%s" % [id, earned, near_miss, demo])
	var seeded := _scenario({"type": "escape", "min_depth": 20}, true)
	var seeded_earned := Rules.ledger(seeded).has("ACH_DEPTH_20")
	_check(seeded_earned and Store.depth_best_scores(seeded).is_empty(), "seeded descent earns without setting ranked depth bests")
	print("SEEDED depth_20=%s ranked_depth_bests=%d" % [seeded_earned, Store.depth_best_scores(seeded).size()])
	await _retro()
	_aggregated_feats()
	await SaveProof.run(_check, self, OS.get_cmdline_user_args())
	await SteamProof.run(_check, self)
	_check(Rules.catalog().size() == 29, "director catalog size")
	for failure: String in _failures: printerr(failure)
	print("ACH-01A TEST RESULT: %s" % ("PASS" if _failures.is_empty() else "FAIL"))
	quit(int(not _failures.is_empty()))

func _check(ok: bool, description: String) -> void:
	if not ok: _failures.append(description)

func _scenario(condition: Dictionary, meets: bool) -> Dictionary:
	var profile := Store.default_data()
	var state := _terminal_state()
	var kind: String = condition["type"]
	match kind:
		"dragon_slain":
			if meets: state["run_stats"]["dragons_slain"] = [condition["dragon"]]
		"escape":
			state["mode"] = "victory" if meets or condition["min_depth"] > 0 else "defeat"
			state["umbra_depth"] = int(condition["min_depth"]) - int(not meets and condition["min_depth"] > 0)
		"feat":
			var feat: String = condition["feat"]
			if feat in ["last_light", "swift", "ascetic"]: state["mode"] = "victory"
			if feat == "ascetic":
				state["relics"] = ["gilded_eye", "eclipse_mantle"] if meets else ["gilded_eye", "eclipse_mantle", "stone_ward"]
			else:
				var row: Array = FEAT_STATS[feat]
				state["run_stats"][row[0]] = row[1] if meets else row[2]
		"all_starting_decks":
			profile[Decks.UNLOCKED_KEY] = _all_decks()
			var last: String = profile[Decks.UNLOCKED_KEY].pop_back()
			if meets: state["run_stats"]["dragons_slain"] = [Decks.deck(last)["dragon_id"]]
		"level":
			profile["level"] = int(condition["min"]) - (1 if meets else 2)
			profile["embers"] = Store.next_level_cost(profile)
			return Store.purchase_level(profile)
		"mastery":
			profile["level"] = 12
			profile = _learn_mastery_path(profile)
			return Store.learn_skill(profile, "firestorm") if meets else profile
		Rules.RECOVERY:
			profile = Store.record_lost_embers(profile, 7, Vector2i.ZERO, 0)
			state["progression"] = profile
			return _engine._apply_recovered_embers_from_combat(state, {"recovered_embers_total": 7 if meets else 0})["progression"]
		Rules.HEIRLOOM:
			return Store.take_heirloom(Store.leave_heirloom(profile, "duelist_rapier"), "duelist_rapier" if meets else "patched_cloak")
		Rules.GRAFT:
			return _engine.graft_equipment(_graft, "undertaker_plate", "patched_cloak", 1, 1 if meets else 9)["progression"]
		"descents_ended":
			profile[Store.CHRONICLE_TOTALS_KEY]["runs"] = int(condition["min"]) - 1
			state["mode"] = "embrace" if meets else "abandoned"
		"daily_scored_ended":
			Store.set_storage_path("user://ach01a_daily_%s_%s.json" % [OS.get_environment("LABYRINTH_DEMO"), meets])
			_check(Store.save_data(profile), "daily fixture profile")
			_check(Store.save_profile_fields({"daily_descents": {FIXTURE_DATE: {"status": "ended" if meets else "started"}}}), "daily profile commit")
			return Store.load_data()
	return Store.record_run_result(profile, FIXTURE_RUN_ID, {}, state, state["mode"])["data"]

func _terminal_state() -> Dictionary:
	return {
		"mode": "defeat",
		"result_identity": FIXTURE_RUN_ID,
		"seeded": true,
		Length.REVISION_KEY: Length.FOUR_SECTION_REVISION,
		Chronicle.PATH_KEY: [],
		"run_stats": {"run_seconds": 3600.0},
	}

func _learn_mastery_path(profile: Dictionary) -> Dictionary:
	for id: String in MASTERY_PATH: profile = Store.learn_skill(profile, id)
	return profile

func _all_decks() -> Array:
	return Decks.catalog().map(func(row: Dictionary) -> String: return row["id"])

func _retro() -> void:
	var profile := Store.default_data()
	profile["level"] = 12
	profile = Store.learn_skill(_learn_mastery_path(profile), "firestorm")
	profile[Decks.UNLOCKED_KEY] = _all_decks()
	profile[Store.CHRONICLE_TOTALS_KEY] = {"runs": 12, "escapes": 1, "four_section_escapes": 1, "deepest_depth": 15}
	profile[Store.CHRONICLE_RECORDS_KEY] = [{
		"run_id": "legacy", "outcome": "victory", "sections_total": Length.FOUR_SECTIONS, "umbra_depth": 15,
		"dragon_kill_ids": ["tharokh", "vyraketh"], "feats": [{"title": "Overkill"}],
	}]
	profile[Store.RUN_RESULT_LEDGER_KEY] = [{"result_id": "legacy", "outcome": "defeat", "feats": [{"id": "bargainer"}]}]
	profile[Store.BESTS_SECTIONS_KEY] = Length.FOUR_SECTIONS
	profile[Store.UMBRA_DEPTH_BESTS_KEY] = {"20": 800}
	profile.erase(Rules.LEDGER_KEY)
	profile.erase(Rules.MIGRATED_KEY)
	profile[Rules.RECEIPTS_KEY] = []
	Store.set_storage_path("user://ach01a_retro.json")
	SaveProof.write_raw("user://ach01a_retro.json", profile)
	var migrated := Store.load_data()
	var actual := Rules.ledger(migrated).keys()
	actual.sort()
	var expected: Array = RETRO_EARNED.duplicate()
	expected.sort()
	_check(actual == expected and migrated.get(Rules.MIGRATED_KEY) == true, "retroactive exact evidence")
	_check(Store.load_data() == migrated, "retroactive one-shot profile read")
	await process_frame
	var rows := Analytics.load_all_events().filter(func(row: Dictionary) -> bool:
		return row.get("event_type") == Rules.EVENT_TYPE and row.get("payload", {}).get("retroactive") == true)
	var logged := rows.map(func(row: Dictionary) -> String: return row["payload"]["api_name"])
	logged.sort()
	_check(logged == expected, "retroactive analytics exact one row per API name")
	var again := Store.load_data()
	var one_shot := Rules.ledger(again) == Rules.ledger(migrated) and bool(again.get(Rules.MIGRATED_KEY, false))
	_check(one_shot, "the durable analytics acknowledgment leaves the migration intact")
	print("RETROACTIVE old_profile=%d expected=%d one_shot=%s analytics=%d" % [actual.size(), expected.size(), one_shot, rows.size()])
	Store.set_storage_path("user://ach01a_empty.json")
	SaveProof.write_raw("user://ach01a_empty.json", {})
	var empty := Store.load_data()
	_check(Rules.ledger(empty).is_empty() and empty.get(Rules.MIGRATED_KEY) == true, "empty legacy profile")
	print("RETROACTIVE empty_profile=%d" % Rules.ledger(empty).size())

func _aggregated_feats() -> void:
	var state := _terminal_state()
	state["run_stats"]["dragons_flawless"] = ["tharokh", "vyraketh"]
	state["run_stats"]["guardians_unscathed"] = ["stone_warden", "glass_widow"]
	var record := Chronicle.build_record(state, "defeat", Score.score(state, "defeat"))
	var titles: Array = record["feats"].map(func(row: Dictionary) -> String: return row["title"])
	_check(titles.has("Flawless ×2") and titles.has("Unscathed ×2"), "real score and Chronicle builders aggregate both feats")
	var profile := Store.default_data()
	profile.erase(Rules.MIGRATED_KEY)
	profile[Store.CHRONICLE_RECORDS_KEY] = [record]
	Rules.migrate(profile)
	var earned := Rules.ledger(profile)
	_check(earned.has("ACH_FEAT_FLAWLESS") and earned.has("ACH_FEAT_UNSCATHED"), "aggregated titles earn the original feats")
	print("AGGREGATED CHRONICLE Flawless=%s Unscathed=%s" % [earned.has("ACH_FEAT_FLAWLESS"), earned.has("ACH_FEAT_UNSCATHED")])
