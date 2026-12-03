extends SceneTree
## Run on either side of the review changes. Scratch rows never touch director data.

const Table = preload("res://scripts/npc_line_table.gd")
const Facts = preload("res://scripts/npc_line_facts.gd")
const Memory = preload("res://scripts/npc_line_memory.gd")
const Greeting = preload("res://scripts/npc_greeting_presentation.gd")
const Dialogue = preload("res://scripts/dialogue_engine.gd")
const Profile = preload("res://scripts/progression_store.gd")
const Chronicle = preload("res://scripts/chronicle_rules.gd")
const Decks = preload("res://scripts/starter_deck_rules.gd")
const Graft = preload("res://tests/suites/graftwright_suite.gd")
const Menu = preload("res://scenes/main_menu.tscn")
const Settings = preload("res://scripts/settings_store.gd")
const EM := "emaciated_man"
const GW := "graftwright"
const EM_MOMENT := "entrance_greeting"
const EFFECT := "mark_umbra_warning_seen"
const RUN := 7
const LEVEL := 2
const WAIT_MSEC := 30000

class Host extends Control:
	var _progression: Dictionary
	var _run_state: Dictionary
	func _persist_committed_boundary(_boundary: String) -> void: pass
	func _init() -> void:
		_progression = Profile.default_data()
		_progression["run_counter"] = RUN
		_run_state = {"progression": _progression.duplicate(true), "run_index": RUN, "debug_boss_run": true}

var _failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await _cover()
	_receipts()
	_effect()
	_recent()
	_history()
	_memory()
	_pin()
	_lists_and_tokens()
	print("NPC01 R1 GODOT: %s (%d findings failed)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)

func _cover() -> void:
	Profile.set_storage_path("user://npc01_r1_profile.json")
	Profile.set_run_storage_path("user://npc01_r1_run.save")
	Settings.set_storage_path("user://npc01_r1_settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["reduced_motion"] = true
	Settings.save_settings(settings)
	var state: Dictionary = Graft.fixture()
	var profile: Dictionary = state["progression"]
	Profile.save_data(profile)
	Profile.save_run_state(state)
	var original: Array = Table.entries()
	var scratch: Dictionary = _entry("proof_cover", GW, "greeting", true)
	Table._entries = original + [scratch]
	var covered: Dictionary = await _continue(true)
	var before: Array = covered.get("seen", [])
	# Reset disk only on the failing side to test another clean opening there.
	if "proof_cover" in before: Profile.save_data(profile)
	var uncovered: Dictionary = await _continue(false)
	var after: Array = uncovered.get("seen", [])
	_result("01 cover", not "proof_cover" in before and "proof_cover" in after and covered.get("phase") == "revealing",
		"reveal=%s after_cancel=%s uncovered=%s" % [covered.get("phase"), before, after])
	Table._entries = original

func _continue(cancel: bool) -> Dictionary:
	var menu: Node = Menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu.continue_button.pressed.emit()
	var cover: Node = current_scene
	if cover == null or not cover.has_signal("finished"): return {}
	var proof: Dictionary = {}
	cover.phase_changed.connect(func(phase: StringName) -> void:
		if phase != &"revealing": return
		proof["phase"] = str(phase)
		if cancel:
			cover.cancel_loading_for_quit()
			cover.queue_free()
	)
	cover.finished.connect(func(destination: Node) -> void: proof["destination"] = destination)
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	while not proof.has("destination") and is_instance_valid(cover) and Time.get_ticks_msec() < deadline:
		await process_frame
	for _frame: int in 6: await process_frame
	proof["seen"] = Memory.for_npc(Profile.load_data(), GW).get("seen_once", [])
	if is_instance_valid(proof.get("destination")):
		proof["destination"].queue_free()
	if is_instance_valid(menu): menu.queue_free()
	await process_frame
	return proof

func _receipts() -> void:
	var host := Host.new()
	var first: Dictionary = _entry("em_awakening", EM, EM_MOMENT, true, ["mark_emaciated_awakening_seen"])
	var second: Dictionary = _entry("proof_followup", EM, EM_MOMENT, true)
	var visit: String = Greeting.visit_key(host._run_state, EM)
	var original: Array = Table.entries()
	Table._entries = original + [second]
	Greeting.shown(host, first, visit)
	var memory: Dictionary = Memory.for_npc(host._progression, EM)
	Greeting.shown(host, second, visit)
	memory = Memory.for_npc(host._progression, EM)
	var next: Dictionary = Table.pick([second], EM, EM_MOMENT, {}, {}, memory, RUN)
	var followup_seen: Array = memory.get("seen_once", [])
	var repeat: Dictionary = _entry("em_return", EM, EM_MOMENT, false)
	Greeting.shown(host, repeat, visit)
	Greeting.shown(host, repeat, visit)
	var heard: int = int(Memory.for_npc(host._progression, EM).get("times_met", 0))
	_result("02 second_receipt", "proof_followup" in followup_seen and next.is_empty() and heard == 4,
		"seen=%s next=%s fresh_receipts=%d" % [followup_seen, next.get("id", "(none)"), heard])
	Table._entries = original
	host.free()

func _effect() -> void:
	var host := Host.new()
	var empty: Dictionary = _entry("proof_empty", GW, "greeting", false, [EFFECT], [])
	Greeting.shown(host, empty, "workshop")
	var warning: bool = bool(host._progression[Profile.UMBRA_WARNING_SEEN_KEY])
	_result("03 empty_effect", not warning, "warning_seen=%s" % warning)
	host.free()

func _recent() -> void:
	var rows: Array = [_entry("recent", EM, EM_MOMENT, false, [EFFECT]), _entry("alternative", EM, EM_MOMENT, false)]
	rows[0]["weight"] = 9999
	var pick: Dictionary = Table.pick(rows, EM, EM_MOMENT, {}, {}, {"recent": ["recent"]}, RUN)
	_result("04 recency", pick.get("id") == "alternative", "picked=%s" % pick.get("id"))

func _history() -> void:
	var profile: Dictionary = Profile.default_data()
	profile[Profile.UMBRA_DEPTH_BESTS_KEY] = {"7": 400}
	var old: Array = []
	for n: int in Chronicle.RECORD_LIMIT: old.append({"run_id": str(n), "outcome": "victory", "umbra_depth": 1})
	profile[Profile.CHRONICLE_RECORDS_KEY] = old
	profile[Profile.CHRONICLE_TOTALS_KEY] = {"runs": 60, "escapes": 60}
	var capped: int = Facts.collect(EM, profile, {})["victory_streak"]
	var with_depth: Dictionary = Profile.record_chronicle(profile, {"run_id": "depth", "outcome": "victory", "umbra_depth": 2})
	var ended: Dictionary = Facts.collect(EM, with_depth, {})
	_result("05 depth", not ended["last_new_depth"], "best=7 ended=2 new=%s" % ended["last_new_depth"])
	_result("06 retained_streak", capped == Chronicle.RECORD_LIMIT and ended["victory_streak"] == Chronicle.RECORD_LIMIT,
		"lifetime_before=60 retained_before=%d retained_after=%d" % [capped, ended["victory_streak"]])
	var abandoned: Dictionary = {"mode": "abandoned", "seed": 51, "run_index": RUN, "analytics": {"run_id": "abandoned-proof"},
		"run_stats": {"dragons_slain": ["vyraketh"]}}
	var after_abandon: Dictionary = Profile.record_run_completion(Profile.default_data(), abandoned)
	var ever: Array = Facts.collect(EM, after_abandon, {})["dragons_ever"]
	var after_repeat: Dictionary = Profile.record_chronicle(after_abandon, {"run_id": "repeat", "outcome": "defeat", "slain_dragon_ids": ["vyraketh"]})
	var first_kills: Array = Facts.collect(EM, after_repeat, {})["last_first_kills"]
	_result("07 abandoned", "vyraketh" in ever and first_kills.is_empty(), "ever=%s repeated_first=%s" % [ever, first_kills])
	var kinds: Array = []
	for text: String in ["Worn down by fatigue", "Slain by an Ice Trap", "Slain by Fire", "Felled by a Crawler"]:
		var legacy: Dictionary = {"chronicle_records": [{"run_id": "old", "outcome": "defeat", "killer_text": text}]}
		var facts: Dictionary = Facts.collect(EM, legacy, {})
		kinds.append([facts["last_killer_kind"], facts["last_killer"]])
	var ledger: Dictionary = {"chronicle_records": [{"run_id": "old", "outcome": "defeat"}],
		"completed_run_results": [{"result_id": "old", "killer": {"cause": "self_damage"}}]}
	var ledger_facts: Dictionary = Facts.collect(EM, ledger, {})
	kinds.append([ledger_facts["last_killer_kind"], ledger_facts["last_killer"]])
	_result("08 old_causes", kinds == [["fatigue", ""], ["trap", ""], ["surface", ""], ["", ""], ["self_damage", ""]], "kinds=%s" % [kinds])

func _memory() -> void:
	var profile: Dictionary = Profile.default_data()
	profile[Memory.KEY] = {EM: {"seen_once": ["retired_id"], "last_picked_runs": {"retired_id": 1}, "recent": ["a", "b", "c", "d"]}}
	profile = Profile.normalized_data(profile)
	var shown: Dictionary = Memory.shown_fields(profile, _entry("em_return", EM, EM_MOMENT, false), RUN, LEVEL, "new", false)
	var memory: Dictionary = shown[Memory.KEY][EM]
	_result("09 bounded_memory", (memory["seen_once"] as Array).is_empty() and (memory["last_picked_runs"] as Dictionary).is_empty() and memory["recent"].size() == 3,
		"seen=%s picks=%s recent=%s" % [memory["seen_once"], memory["last_picked_runs"], memory["recent"]])

func _pin() -> void:
	var entry: Dictionary = _entry("pinned", EM, EM_MOMENT, true)
	var memory: Dictionary = {"seen_once": ["pinned"], "recent": ["pinned"]}
	var resumed: Dictionary = Table.pick([entry], EM, EM_MOMENT, {}, {}, memory, RUN, "pinned")
	_result("10 runtime_pin", resumed.get("id") == "pinned", "picked=%s" % resumed.get("id"))

func _lists_and_tokens() -> void:
	var state: Dictionary = {"run_stats": {"dragons_slain": ["tharokh", "vyraketh"]}, Decks.STATE_KEY: Decks.catalog()[1]["id"]}
	var profile: Dictionary = {"chronicle_records": [{"run_id": "last", "outcome": "defeat", "killer_id": "tharokh"}]}
	var facts: Dictionary = Facts.collect(GW, profile, state)
	var tokens: Dictionary = Facts.tokens(GW, facts, profile, state)
	var count: Dictionary = _entry("count", GW, "greeting", false)
	count["when"] = {"dragons_slain_this_run": {"min": 1, "max": 2}}
	var picked: Dictionary = Table.pick([count], GW, "greeting", facts, tokens, {}, RUN)
	_result("12 list_counts", picked.get("id") == "count" and Table.pick([count], GW, "greeting", {"dragons_slain_this_run": []}, {}, {}, RUN).is_empty(), "picked=%s" % picked.get("id"))
	var missing: Dictionary = _entry("missing", GW, "greeting", false, [], [{"text": "{dragon_name}"}])
	var missing_pick: Dictionary = Table.pick([missing], GW, "greeting", {}, {"dragon_name": ""}, {}, RUN, "missing")
	var deck_name: String = str(Decks.deck(state[Decks.STATE_KEY]).get("name", ""))
	_result("13 names", tokens["killer_name"] == "Tharokh" and tokens["dragon_name"] == "Vyraketh" and not deck_name.is_empty()
		and tokens["deck_name"] == deck_name and missing_pick.is_empty(), "tokens=%s empty_pin=%s" % [tokens, missing_pick.is_empty()])

func _entry(id: String, npc: String, moment: String, once: bool, effects: Array = [], lines: Array = [{"text": "Proof"}]) -> Dictionary:
	return {"id": id, "npc": npc, "moment": moment, "once": once, "effects": effects, "lines": lines, "cooldown_runs": 0,
		"priority": 900, "weight": 1, "when": {}}

func _result(name: String, ok: bool, evidence: String) -> void:
	if not ok: _failures += 1
	print("NPC01 R1 %s %s %s" % [name, "PASS" if ok else "FAIL", evidence])
