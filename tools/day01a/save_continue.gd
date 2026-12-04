extends SceneTree

const AssetLoader = preload("res://scripts/asset_loader.gd")
const Daily = preload("res://scripts/daily_descent.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Boons = preload("res://scripts/opening_boon_rules.gd")
const Chronicle = preload("res://scripts/chronicle_rules.gd")
const StarterDecks = preload("res://scripts/starter_deck_rules.gd")
const SeedCode = preload("res://scripts/seed_code.gd")
const Score = preload("res://scripts/run_score_rules.gd")
const Shutdown = preload("res://scripts/application_shutdown.gd")
const Snapshots = preload("res://scripts/analytics_snapshots.gd")
const FIXTURE_DATE: String = "2026-12-05"
const MIDNIGHT_DATE: String = "2026-12-06"
const WITHDRAWAL_DATE: String = "2026-12-07"
const REPLACEMENT_DATE: String = "2026-12-08"
const EXPECTED_RANKS := {"reavers_edge": 2, "kindling": 3, "slow_burn": 1}
const HIGH_RANKS := {"reavers_edge": 3, "conductor": 3, "live_ground": 1}
const HIGH_LEVEL: int = 15
const DAILY_LEVEL: int = 7
const TERMINAL_SECONDS: float = 133.5
const ROOMS_EXPLORED: int = 4
const EARNED_EMBERS: int = 39
const BANKED_EMBERS: int = 37
const CARRY_HEIRLOOM: String = "duelist_rapier"
const CARRY_GIFT: String = "eclipse_mantle"
const CARRY_LOST_EMBERS: int = 83
const CARRY_LOST_COORD := Vector2i(1, -1)
const CARRY_LOSS_RUN: int = 2
const ESCAPE_DRAGONS := ["vyraketh", "iskaldra", "vaeloryx", "noctyrax"]
const HEADLESS_TIME_SCALE: float = 6.0

class DepartureHost extends "res://scripts/run_scene.gd":
	var departure_path: String
	func _change_scene_to_file(path: String) -> void:
		departure_path = path

var _date: String = FIXTURE_DATE
var _host: DepartureHost
var _failures: Array[String]

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	Store.set_storage_path("user://day01a-proof-profile.json")
	Store.set_run_storage_path("user://day01a-proof.save")
	Settings.set_storage_path("user://day01a-proof-settings.json")
	Analytics.set_storage_dir("user://day01a-proof-analytics")
	root.content_scale_size = Vector2i(1920, 1080)
	Engine.time_scale = HEADLESS_TIME_SCALE
	Daily.utc_date_override = func() -> String: return _date
	if args.has("--demo"):
		_host = DepartureHost.new()
		var before: Dictionary = Store.load_data()
		_check(not _host.start_daily() and not Store.has_saved_run() and Store.load_data() == before, "Demo daily entry refuses before any writes")
		_host.free()
		print("DAILY DEMO REFUSAL: ", "PASS" if _failures.is_empty() else "FAIL")
	elif args.size() == 2:
		await _legacy(args[0], args[1])
	else:
		await _profile_matrix(false)
		await _profile_matrix(true)
		_retention()
	Daily.utc_date_override = Callable()
	AssetLoader._audio_cache.clear()
	await process_frame
	print("DAILY SAVE / CONTINUE: %s (%d failures)" % ["PASS" if _failures.is_empty() else "FAIL", _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func _profile_matrix(high: bool) -> void:
	Store.clear_saved_run()
	Analytics.clear_storage()
	var profile: Dictionary = Store.default_data()
	if high:
		profile["level"] = HIGH_LEVEL
		profile["skill_ranks"] = HIGH_RANKS.duplicate()
		profile = Store.leave_heirloom(profile, CARRY_HEIRLOOM)
		profile = Store.award_starting_relic_gift(profile, "day01a-proof", CARRY_GIFT)
		profile = Store.record_lost_embers(profile, CARRY_LOST_EMBERS, CARRY_LOST_COORD, CARRY_LOSS_RUN)
	var initial_profile: Dictionary = _profile_skills(profile)
	_check(Store.save_data(profile), "Saved isolated profile")
	# Whole-profile writes preserve dates, so use a fresh storage path for each matrix.
	_date = FIXTURE_DATE
	_mount(false)
	var start: Dictionary = _host._run_state
	if not _check(Daily.active(start) and not start.get(Daily.PRACTICE_KEY, true), "First start is scored"):
		await _unmount()
		return
	var id: String = Store.completion_run_id(start)
	_check(not id.is_empty() and _entry(FIXTURE_DATE).get("status") == "started", "Scored attempt reserved at start")
	_check(_enter_first_combat(), "Daily enters its first real combat")
	_check_loadout("scored before Continue")
	if not await _save_quit_continue(MIDNIGHT_DATE):
		await _unmount()
		return
	_check_loadout("scored after Continue")
	var resumed: Dictionary = _host._run_state
	_check(resumed[Daily.DATE_KEY] == FIXTURE_DATE and not resumed[Daily.PRACTICE_KEY] and resumed[Daily.TWISTS_KEY] == start[Daily.TWISTS_KEY] and Store.completion_run_id(resumed) == id, "Continue restores the same scored run after UTC midnight")
	_check(_entry(FIXTURE_DATE).get("status") == "started" and _entry(MIDNIGHT_DATE).is_empty(), "Save & Quit does not consume or move the attempt")
	_date = FIXTURE_DATE
	print("DAILY CONTINUE: profile=%s date=%s same_run=true status=started" % ["high" if high else "clean", FIXTURE_DATE])
	if high:
		# The old scored attempt ends as part of replacing it with practice.
		var prior: Dictionary = _host._run_state
		var prior_score: int = Score.score(prior, "abandoned")["total"]
		_check(_host.start_daily(), "Starting a second daily replaces the first")
		_check(_host._run_state.get(Daily.PRACTICE_KEY, false), "Second start is practice")
		_check(_entry(FIXTURE_DATE).get("outcome") == "abandoned" and _entry(FIXTURE_DATE).get("score") == prior_score, "Replacing a scored run settles the started attempt")
		var recorded: Dictionary = _entry(FIXTURE_DATE).duplicate()
		print("DAILY ENDED: replaced ", JSON.stringify(recorded))
		_check(_enter_first_combat(), "Practice enters the same route")
		_check_loadout("practice before Continue")
		await _save_quit_continue(MIDNIGHT_DATE)
		_check_loadout("practice after Continue")
		_check(_host._run_state.get(Daily.PRACTICE_KEY, false) and _host._run_state[Daily.DATE_KEY] == FIXTURE_DATE and _host._run_state[Daily.TWISTS_KEY] == start[Daily.TWISTS_KEY], "Practice survives Save & Quit and the next UTC date")
		_finish_terminal("defeat")
		_check(recorded == _entry(FIXTURE_DATE), "Practice cannot change the scored entry")
		_check_chronicle("defeat", true, FIXTURE_DATE)
	else:
		_check(not StarterDecks.unlocked(Store.load_data(), "fire") and _host._run_state["starter_deck"] == "fire", "Daily lends a locked recipe deck")
		var with_bank: Dictionary = Store.set_embers(Store.load_data(), BANKED_EMBERS)
		_check(Store.save_data(with_bank), "Installed separate seeded-run bank")
		_host._run_state = _host._run_engine.set_held_embers(_host._run_state, EARNED_EMBERS)
		_finish_terminal("victory")
		_check_chronicle("victory", false, FIXTURE_DATE)
		var settled: Dictionary = Store.load_data()
		_check(StarterDecks.unlocked(settled, "fire") and int(settled["embers"]) == EARNED_EMBERS + BANKED_EMBERS, "Daily dragon credit unlocks Fire and seeded earnings are added to the existing bank")
		print("DAILY SEEDED SETTLEMENT: fire_unlocked=%s bank=%d" % [StarterDecks.unlocked(settled, "fire"), settled["embers"]])
		_date = FIXTURE_DATE
		_check(_host.start_daily() and _host._run_state.get(Daily.PRACTICE_KEY, false), "Replay after escape starts in practice")
		_date = MIDNIGHT_DATE
		_check(_host.start_daily() and not _host._run_state.get(Daily.PRACTICE_KEY, true), "Another date has its own attempt")
		_finish_terminal("defeat")
		_check_chronicle("defeat", false, MIDNIGHT_DATE)
		_date = WITHDRAWAL_DATE
		_check(_host.start_daily(), "Withdrawal fixture starts a daily")
		var hearth: Dictionary = _host._run_state.duplicate(true)
		hearth["mode"] = "campfire"
		hearth["run_stats"]["run_seconds"] = TERMINAL_SECONDS
		_host._run_state = hearth
		_host._on_campfire_embrace_pressed()
		_check_chronicle("embrace", false, WITHDRAWAL_DATE)
		_date = REPLACEMENT_DATE
		_check(_host.start_daily(), "Ordinary New Descent replacement fixture starts a daily")
		_host._start_run()
		_check(not Daily.active(_host._run_state) and _entry(REPLACEMENT_DATE).get("outcome") == "abandoned", "Ordinary New Descent ends the scored daily")
		print("DAILY ENDED: ordinary replacement ", JSON.stringify(_entry(REPLACEMENT_DATE)))
	_check(_profile_skills(Store.load_data()) == initial_profile, "Profile level, ranks and points unchanged")
	print("DAILY PROFILE: profile=%s unchanged=%s" % ["high" if high else "clean", JSON.stringify(_profile_skills(Store.load_data()))])
	await _unmount()
	if not high:
		Store.set_storage_path("user://day01a-proof-high-profile.json")
		Store.set_run_storage_path("user://day01a-proof-high.save")

func _mount(resume: bool) -> void:
	if resume: root.set_meta("labyrinth_resume_saved_run", true)
	var instance: Control = load("res://scenes/run_scene.tscn").instantiate()
	instance.set_script(DepartureHost)
	_host = instance as DepartureHost
	if not resume: _host.set_meta("labyrinth_probe_start_daily", true)
	root.add_child(_host)
	current_scene = _host

func _unmount() -> void:
	current_scene = null
	_host.queue_free()
	await process_frame
	await process_frame

func _save_quit_continue(next_date: String) -> bool:
	await _host._on_save_and_quit_pressed()
	if not _check(_host.departure_path == "res://scenes/main_menu.tscn", "Save & Quit published its checkpoint"):
		return false
	# The harness does not load the title, so it also owns the completed handoff.
	Shutdown.cancel_save_to_title(self)
	await _unmount()
	_date = next_date
	_mount(true)
	return _check(_host.has_installed_run(), "Continue installed the saved checkpoint")

func _enter_first_combat() -> bool:
	var engine: RefCounted = _host._run_engine
	var state: Dictionary = Boons.choose(engine, _host._run_state, "")
	for destination: Vector2i in engine.available_moves(state):
		var next: Dictionary = engine.move_to_pre_battle(state, destination)
		if next["mode"] != "pre_battle": continue
		_host._load_run_state(engine.begin_pre_battle_combat(next))
		return _host._run_state.get("mode") == "combat"
	return false

func _check_loadout(stage: String) -> void:
	var state: Dictionary = _host._run_state
	var combat: Dictionary = state.get("combat_state", {})
	var capacity: int = Store.defiance_capacity_for_level(DAILY_LEVEL)
	var observed: Dictionary = {"ranks": combat.get("skill_ranks", {}), "level": combat.get("player", {}).get("level", 0),
		"defiance": _host._run_engine.defiance_capacity(state)}
	var skill_view: Dictionary = _host._skill_view_options()
	var analytics: Dictionary = Score.analytics_context(state)
	var expected: Dictionary = {"ranks": EXPECTED_RANKS, "level": DAILY_LEVEL, "defiance": capacity}
	_check(observed == expected and int(combat.get("defiance_capacity", -1)) == capacity, stage + " combat loadout")
	_check(skill_view["level"] == DAILY_LEVEL and skill_view["points"] == 0 and not skill_view["editing_enabled"] and not _host._can_level_at_campfire(), stage + " fixed level reads and editing")
	_check(analytics["progression_level"] == DAILY_LEVEL and analytics["progression_skill_ranks"] == EXPECTED_RANKS, stage + " analytics context")
	print("DAILY LOADOUT: %s %s" % [stage, JSON.stringify(observed)])

func _finish_terminal(outcome: String) -> void:
	# Supply an outcome to the real terminal settlement without playing a full
	# descent for every profile. The separate hunt plays normal actions.
	var terminal: Dictionary = _host._run_state.duplicate(true)
	terminal["mode"] = outcome
	terminal["run_stats"]["run_seconds"] = TERMINAL_SECONDS
	terminal["run_stats"]["rooms_explored"] = ROOMS_EXPLORED
	if outcome == "victory":
		var dragons: Array[String]
		dragons.assign(ESCAPE_DRAGONS)
		terminal["run_stats"]["dragons_slain"] = dragons
	terminal = Snapshots.stage_run_ended(_host._run_engine, terminal, outcome, _host._analytics_context_from_states(terminal))
	_host._run_state = terminal
	_host._terminal_receipts_await_settlement = true
	_host._process_terminal_wallet()
	_check(Store.unlocked_umbra_depth(Store.load_data()) == 0 and Store.best_score(Store.load_data()) == 0, "Seeded terminal cannot unlock Depths or write a best score")

func _check_chronicle(outcome: String, practice: bool, date: String) -> void:
	var profile: Dictionary = Store.load_data()
	var records: Array[Dictionary] = Chronicle.normalized_records(profile.get(Store.CHRONICLE_RECORDS_KEY, []))
	if not _check(not records.is_empty(), "Terminal wrote a Chronicle record"): return
	var record: Dictionary = records[0]
	_check(record.get("outcome") == outcome and record.get(Daily.DATE_KEY) == date and record.get(Daily.PRACTICE_KEY) == practice and record.get("seeded", false), "Chronicle daily metadata and seeded tag")
	_check(SeedCode.from_state(record) == SeedCode.encode(Daily.recipe(date)["seed"]), "Chronicle retains today's seed code")
	var label: String = "Daily practice" if practice else "Daily Descent"
	var expected_fact: String = "%s, %d Dec" % [label, int(date.right(2))]
	_check(Chronicle.subline(record, true).ends_with(" · " + expected_fact), "Chronicle appends " + expected_fact)
	var entry: Dictionary = _entry(date)
	if not practice:
		_check(entry == {"status": "ended", "score": int(record["score_total"]), "run_seconds": int(record["run_seconds"]), "outcome": outcome}, "Scored attempt matches Chronicle")
		print("DAILY ENDED: %s %s" % [date, JSON.stringify(entry)])
	print("DAILY CHRONICLE: ", Chronicle.subline(record, true))
	var id: String = Store.completion_run_id(_host._run_state)
	for boundary: String in ["run_started", "run_ended"]:
		var matched: bool = false
		for row: Dictionary in Analytics.load_all_events():
			if row["event_type"] != boundary or row.get("run_id") != id: continue
			var payload: Dictionary = row["payload"]
			matched = payload.get(Daily.DATE_KEY) == date and payload.get(Daily.PRACTICE_KEY) == practice
		_check(matched, boundary + " logs saved daily date and practice flag")

func _retention() -> void:
	var profile: Dictionary = {}
	var timestamp: int = Daily.date_timestamp("2026-12-01")
	for index: int in range(61):
		Daily.start_attempt(profile, Time.get_date_string_from_unix_time(timestamp + index * Daily.DAY_SECONDS))
	var attempts: Dictionary = profile[Daily.ATTEMPTS_KEY]
	_check(attempts.size() == 60 and not attempts.has("2026-12-01") and attempts.has("2027-01-30"), "Attempts keep the 60 newest UTC dates")
	print("DAILY RETENTION: %d dates" % attempts.size())
	var rolled_back: bool = Daily.start_attempt(profile, "2026-12-01")
	_check(not rolled_back and not profile[Daily.ATTEMPTS_KEY].has("2026-12-01"), "A date outside the kept window starts as practice")
	print("DAILY ROLLBACK: scored=%s" % rolled_back)

func _legacy(profile_path: String, run_path: String) -> void:
	Store.set_storage_path(profile_path)
	Store.set_run_storage_path(run_path)
	var before: Dictionary = Store.load_saved_run()
	if not _check(before.get("mode") == "combat" and not Daily.active(before), "Loaded a non-daily patch-14 combat save"): return
	_mount(true)
	var after: Dictionary = _host._run_state
	for key: String in ["mode", "current_room", "map_sections", "deck_cards", "player_hp", "player_max_hp", "held_embers", "equipped_equipment"]:
		_check(before.get(key) == after.get(key), "Patch 14 preserved " + key)
	_check(before["rooms"].keys() == after["rooms"].keys(), "Patch 14 preserved the room graph")
	var old_board: Dictionary = before["combat_state"]
	var new_board: Dictionary = after.get("combat_state", {})
	for key: String in ["enemies", "deck", "player", "initiative_clock", "defiance_capacity", "defiance_remaining"]:
		_check(old_board.get(key) == new_board.get(key), "Patch 14 preserved combat " + key)
	var profile: Dictionary = Store.load_data()
	var level: int = int(before["progression"]["level"])
	_check("quick_wits" in old_board.get("skill_ids", []), "Patch 14 source used its original flat skill data")
	_check(int(profile["level"]) == level and int(profile["embers"]) == int(before["progression"]["embers"]), "Patch 14 preserved profile level and bank")
	_check(new_board.get("skill_ranks") == {} and Store.unspent_skill_points(profile) == Store.skill_points_for_level(level), "Existing ranked-skill migration refunds Patch 14 skills")
	_check(not after.has(Daily.DATE_KEY) and not Store.load_data().has(Daily.ATTEMPTS_KEY), "Patch 14 save did not acquire daily state")
	print("PATCH 14 CONTINUE: %s seed=%s room=%s held=%s level=%s" % [
		"PASS" if _failures.is_empty() else "FAIL", after.get("seed"), after.get("current_room"), after.get("held_embers"), level])
	await _unmount()

func _entry(date: String) -> Dictionary:
	return Store.load_data().get(Daily.ATTEMPTS_KEY, {}).get(date, {})

func _profile_skills(profile: Dictionary) -> Dictionary:
	return {"level": int(profile["level"]), "ranks": Store.skill_ranks(profile), "points": Store.unspent_skill_points(profile)}

func _check(ok: bool, message: String) -> bool:
	if not ok:
		_failures.append(message)
		printerr("FAIL: ", message)
	return ok
