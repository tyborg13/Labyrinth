extends SceneTree
## Reproduce director round-one runtime witnesses through the production boundaries.
const Run = preload("res://scripts/run_engine.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const Store = preload("res://scripts/progression_store.gd")
const Decks = preload("res://scripts/starter_deck_rules.gd")
const Clock = preload("res://scripts/run_score_rules.gd")
const Recap = preload("res://scripts/run_end_recap_overlay.gd")
const SeedCode = preload("res://scripts/seed_code.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Factory = preload("res://tools/dragon_boss_inspection.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Crash = preload("res://tests/helpers/terminal_crash_fixture.gd")
const ChroniclePanel = preload("res://scripts/chronicle_panel.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Settings = preload("res://scripts/settings_store.gd")
const MenuScene = preload("res://scenes/main_menu.tscn")
const LiveRun = preload("res://scenes/run_scene.tscn")
const Flow = preload("res://scripts/start_room_map_flow.gd")
const SEED: int = 16302
const SCENE_WAIT_MSEC: int = 30000
const CLOCK_SECONDS: float = 123.6
const CLOCK_START_USEC: int = 1000000
const CLOCK_TICK_USEC: int = 2000
var failures: int

class ProbeHost extends Crash.Host:
	func _ready() -> void: set_process(false)
	func _refresh_choice_result_ui() -> void: pass

class ProbeClock extends Clock:
	var samples: int
	func sample_play_time(state: Dictionary, active: bool, _now_usec: int = 0) -> void:
		super.sample_play_time(state, active, CLOCK_START_USEC + samples * CLOCK_TICK_USEC)
		samples += 1

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var target: String = OS.get_cmdline_user_args()[0]
	match target:
		"boss": _boss_health()
		"clock":
			for outcome: String in ["embrace", "victory", "defeat"]: await _terminal_clock(outcome)
		"chips": _chips()
		"decks": _decks()
		"fire": await _fire_continue()
		"seed-recap": _seed_recap()
		_: _check(false, "Unknown witness " + target)
	print("ROUND1 %s: %d failures" % [target, failures])
	quit(int(failures > 0))

func _boss_health() -> void:
	for revision: int in [9, 8]:
		var run := Run.new()
		var graph: Dictionary = {"seed": SEED, "section_map_layout_revision": revision}
		Graph.initialize(graph)
		var source: Dictionary = run.create_new_run(SEED, Store.default_data(), true, 0, graph)
		var boss: Vector2i = Graph.section(source, 0)["boss"]
		_approach_boss(source, boss)
		var direct: Dictionary = run.move_to_room(source, boss)
		var pending: Dictionary = run.move_to_pre_battle(source, boss)
		Store.set_run_storage_path("user://boss-%d.save" % revision)
		_check(Store.save_run_state(pending), "Pre-battle checkpoint saved")
		var loaded: Dictionary = run.repair_loaded_run_state(Store.load_checkpoint_for_resume())
		var begin: Dictionary = run.begin_pre_battle_combat(pending)
		var continued: Dictionary = run.begin_pre_battle_combat(loaded)
		var witness: Array[Vector2i]
		for state: Dictionary in [begin, direct, continued]:
			var combat: Dictionary = state.get("combat_state", {})
			var hp: int = 0
			for enemy: Dictionary in combat.get("enemies", []):
				if enemy["type"] == "vyraketh": hp = int(enemy["max_hp"])
			witness.append(Vector2i(hp, int(combat.get("difficulty_stats", {}).get("hp_percent", 0))))
		var expected := Vector2i(65, 125) if revision == 9 else Vector2i(71, 135)
		print("BOSS revision=%d begin=%s direct=%s continue=%s expected=%s" % [revision, witness[0], witness[1], witness[2], expected])
		_check(witness[0] == expected and witness[1] == expected and witness[2] == expected, "Boss Health and tier agree on all entry paths")
		if revision == 9:
			# Represent a pre-battle checkpoint written by the first experiment build.
			pending["current_room_layout"].erase("section_map_layout_revision")
			pending["current_room_layout"]["difficulty_stats"]["hp_percent"] = 135
			_check(Store.save_run_state(pending), "Unstamped revision-9 checkpoint saved")
			var repaired: Dictionary = run.begin_pre_battle_combat(run.repair_loaded_run_state(Store.load_checkpoint_for_resume()))
			var combat: Dictionary = repaired["combat_state"]
			print("BOSS unstamped resume HP=%d tier=%d" % [combat["enemies"][0]["max_hp"], combat["difficulty_stats"]["hp_percent"]])
			_check(combat["difficulty_stats"]["hp_percent"] == 125, "Continue corrects unstamped revision-9 previews")

func _terminal_clock(outcome: String) -> void:
	Store.set_storage_path("user://clock-%s.json" % outcome)
	Store.set_run_storage_path("user://clock-%s.save" % outcome)
	Analytics.set_storage_dir("user://clock-%s-events" % outcome)
	var run := Run.new()
	var profile: Dictionary = Store.default_data()
	var state: Dictionary = run.create_new_run(SEED, profile)
	if outcome == "victory":
		state = Factory.build(run, Combat.new(), state, {"dragon_id": "noctyrax", "dragon_depth": 16, "dragon_case": "reward"})
	elif outcome == "defeat":
		state = run.move_to_room(state, run.available_moves(state)[0])
	else:
		state["mode"] = "campfire"
	state["analytics"] = {"run_id": "round1-clock-" + outcome}
	state["run_stats"]["run_seconds"] = CLOCK_SECONDS
	Store.save_data(profile)
	var instance := LiveRun.instantiate()
	instance.set_script(ProbeHost)
	var host: ProbeHost = instance as ProbeHost
	root.add_child(host)
	host._run_state = state
	host._progression = profile
	var clock := ProbeClock.new()
	host._run_play_clock = clock
	clock.sample_play_time(state, true)
	var terminal: Dictionary
	var seconds: float = -1
	var chronicle_profile: Dictionary
	match outcome:
		"embrace":
			host._on_campfire_embrace_pressed()
			terminal = host._run_state
			chronicle_profile = Store.load_data()
			for row: Dictionary in Analytics.load_all_events():
				if row["event_type"] == "run_ended": seconds = float(row["payload"]["run_seconds"])
		"victory":
			terminal = host._stage_dragon_reward_claim(run.continue_dragon_reward(state), state["pending_reward"])
		"defeat":
			var lethal: Dictionary = state["combat_state"].duplicate(true)
			lethal["player"]["hp"] = 0
			terminal = host._run_state_for_combat_checkpoint(state, lethal)
	if outcome != "embrace":
		terminal = host._terminal_state_with_recorded_run_result(terminal, profile)
		chronicle_profile = terminal["progression"]
		for receipt: Dictionary in Store.progression_analytics_outbox(chronicle_profile):
			if receipt["event_type"] == "run_ended": seconds = float(receipt["payload"]["run_seconds"])
	var records: Array[Dictionary] = Store.chronicle_records(chronicle_profile)
	var recorded: float = float(records[0]["run_seconds"]) if not records.is_empty() else -1.0
	var recap: float = float(Recap.result_stats(terminal).get("_score_result", {}).get("run_seconds", -1))
	print("CLOCK %s Chronicle=%.6f recap=%.6f run_ended=%.6f terminal_samples=%d" % [outcome, recorded, recap, seconds, clock.samples - 1])
	_check(recorded == seconds and is_zero_approx(recorded - recap) and seconds > 0.0 and clock.samples == 2, "Terminal consumers share a single sample")
	host.queue_free()
	await process_frame

func _chips() -> void:
	var panel := ChroniclePanel.new()
	root.add_child(panel)
	var profile: Dictionary = Store.default_data()
	var legacy: Dictionary = {"run_id": "round1-veteran", "outcome": "victory", "score_total": 1050, "sections_total": 6}
	profile = Store.record_chronicle(profile, legacy)
	panel.open(profile, false)
	var before: int = panel._chips.get_child_count()
	var zero_score: bool = _has_chip(panel._chips, "best score")
	profile = Store.record_chronicle(profile, {"run_id": "round1-four", "outcome": "victory", "score_total": 500, "sections_total": 4})
	panel.open(profile, false)
	var has_score: bool = _has_chip(panel._chips, "best score")
	print("CHIPS veteran=%d best_score=%s current=%d best_score=%s" % [before, zero_score, panel._chips.get_child_count(), has_score])
	_check(not zero_score and has_score and panel._chips.get_child_count() == before + 1, "The nonzero score alone adds a chip")
	panel.free()

func _has_chip(node: Node, caption: String) -> bool:
	if node is Label and node.text == caption: return true
	for child: Node in node.get_children():
		if _has_chip(child, caption): return true
	return false

func _decks() -> void:
	var run := Run.new()
	var profile: Dictionary = Store.default_data()
	var state: Dictionary = run.create_new_run(SEED, profile)
	var expected_kills: Array[String]
	for section: Dictionary in state["map_sections"]:
		expected_kills.append(section["boss_id"])
		state = run.continue_dragon_reward(_win_boss(run, state, section["boss"]))
	var kills: Array = state["run_stats"]["dragons_slain"]
	_check(state["mode"] == "victory" and kills == expected_kills, "All four wins settled through the run engine")
	profile = Store.record_run_result(state["progression"], Run.run_result_id(state), {}, state, "victory")["data"]
	var normalized: Dictionary = Store.normalized_data(profile)
	var expected: Array[String]
	for deck: Dictionary in Decks.catalog():
		if deck["id"] == "steel" or kills.has(deck["dragon_id"]): expected.append(deck["id"])
	_check(normalized[Decks.UNLOCKED_KEY] == expected, "Ordinary revision-9 escape unlocks actual kills")
	# Exercise an unmarked profile carrying the new escape as its only evidence.
	profile.erase(Decks.HISTORY_KEY)
	normalized = Store.normalized_data(profile)
	print("DECKS revision=9 killed=%s unlocked=%s expected=%s" % [kills, normalized[Decks.UNLOCKED_KEY], expected])
	_check(normalized[Decks.UNLOCKED_KEY] == expected, "Migration recognizes four-section escape")
	var legacy: Dictionary = Store.default_data()
	legacy.erase(Decks.HISTORY_KEY)
	legacy["chronicle_totals"] = {"escapes": 1}
	var old: Dictionary = Store.normalized_data(legacy)
	print("DECKS legacy escape unlocked=%s" % [old[Decks.UNLOCKED_KEY]])
	_check(old[Decks.UNLOCKED_KEY].size() == Decks.catalog().size(), "Legacy escape still migrates all killed dragons")

func _fire_continue() -> void:
	Store.set_storage_path("user://round1-fire.json")
	Store.set_run_storage_path("user://round1-fire.save")
	Settings.set_storage_path("user://round1-fire-settings.json")
	var options: Dictionary = Settings.default_settings()
	options["reduced_motion"] = true
	Settings.save_settings(options)
	var profile: Dictionary = Store.default_data()
	profile[Decks.UNLOCKED_KEY] = ["steel", "fire"]
	var run := Run.new()
	var state: Dictionary = run.create_new_run(SEED, profile, true, 0, {}, "fire")
	var original: Dictionary = state.duplicate(true)
	var third: Dictionary = Graph.section(state, 2)
	state = _win_boss(run, state, third["boss"])
	var completed: Dictionary = run.continue_dragon_reward(state)
	var destination: Vector2i = Flow.next_section_destination(completed, run)
	state = Flow.transition_entry(completed, run, destination, "auto_transition")
	_check(Graph.active_section(state) == 3, "Section III claim reaches IV")
	_check(state[Decks.STATE_KEY] == original[Decks.STATE_KEY] and state["attuned_magic_cards"] == original["attuned_magic_cards"], "Section IV retains the chosen Fire deck")
	var checkpoint: Dictionary = state.duplicate(true)
	_check(Store.save_data(state["progression"]) and Store.save_run_state(state), "Fire checkpoint saved at IV")
	var menu := MenuScene.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu._on_continue_button_pressed()
	var active: Node = await _wait_for_scene(true)
	if active == null:
		_check(false, "Continue installed Fire at IV")
		return
	await active.call("_on_save_and_quit_pressed")
	menu = await _wait_for_scene(false)
	if menu == null:
		_check(false, "Save and Quit returned to title")
		return
	menu._on_continue_button_pressed()
	active = await _wait_for_scene(true)
	if active == null:
		_check(false, "Final Continue installed Fire at IV")
		return
	var resumed: Dictionary = active.get("_run_state")
	print("FIRE CONTINUE revision=%d section=%d deck=%s cards=%s" % [Graph.Length.revision(resumed), Graph.active_section(resumed) + 1, Decks.run_deck(resumed), resumed["attuned_magic_cards"]])
	_check(Graph.Length.sections_total(resumed) == 4 and Graph.active_section(resumed) == 3, "Continue remains in IV")
	for key: String in [Decks.STATE_KEY, "attuned_magic_cards", "deck_cards", "equipped_equipment"]:
		_check(resumed[key] == checkpoint[key], "Save and Quit preserves " + key)
	active.queue_free()
	await process_frame

func _seed_recap() -> void:
	var code: String = SeedCode.encode(SEED)
	var profile: Dictionary = Store.default_data()
	var state: Dictionary = Run.new().create_new_run(int(SeedCode.decode(code)), profile, true, 0, {}, "steel", true)
	state["mode"] = "defeat"
	var recap := Recap.new()
	root.add_child(recap)
	recap.present(Recap.build_model(state, profile, "defeat", 0))
	recap.skip_presentation()
	var seed_label: Label = recap.find_child("RunSeed", true, false)
	_check(seed_label != null and seed_label.is_visible_in_tree() and seed_label.text == "Seed " + code, "Recap shows the same typed code")
	print("SEEDED RECAP revision=%d sections=%d caption=%s" % [Graph.Length.revision(state), Graph.Length.sections_total(state), seed_label.text if seed_label != null else "missing"])
	recap.free()

func _approach_boss(state: Dictionary, boss: Vector2i) -> void:
	for candidate: Dictionary in state["rooms"].values():
		if (candidate["connections"] as Array).any(func(link: Dictionary) -> bool: return link["coord"] == boss):
			state["current_room"] = candidate["coord"]
			candidate["cleared"] = true
			break
	Graph.refresh_knowledge(state)

func _win_boss(run: Run, state: Dictionary, boss: Vector2i) -> Dictionary:
	_approach_boss(state, boss)
	var entered: Dictionary = run.move_to_room(state, boss)
	var combat: Dictionary = entered["combat_state"].duplicate(true)
	for enemy: Dictionary in combat["enemies"]: enemy["hp"] = 0
	return run.finish_combat(entered, combat)

func _wait_for_scene(want_run: bool) -> Node:
	var deadline: int = Time.get_ticks_msec() + SCENE_WAIT_MSEC
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if not is_instance_valid(current_scene) or root.gui_disable_input: continue
		if want_run and current_scene.has_method("has_installed_run") and current_scene.has_installed_run(): return current_scene
		if not want_run and current_scene.has_method("_prepare_new_game"): return current_scene
	return null

func _check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	printerr("ROUND1 FAIL: " + message)
