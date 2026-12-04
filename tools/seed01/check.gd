extends SceneTree

const SeedCode = preload("res://scripts/seed_code.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Run = preload("res://scripts/run_engine.gd")
const InitialGraph = preload("res://scripts/initial_run_graph.gd")
const DepthRules = preload("res://scripts/depth_rules.gd")
const Chronicle = preload("res://scripts/chronicle_rules.gd")
const Recap = preload("res://scripts/run_end_recap_overlay.gd")
const Boons = preload("res://scripts/opening_boon_rules.gd")
const Guided = preload("res://scripts/guided_combat_scenario.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const History = preload("res://scripts/recent_event_store.gd")
const Events = preload("res://scripts/event_rules.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Snapshots = preload("res://scripts/analytics_snapshots.gd")
const TypedArrays = preload("res://scripts/typed_arrays.gd")
const Menu = preload("res://scenes/main_menu.tscn")
const TEST_SEED: int = SeedCode.MAX_SEED
const TEST_DEPTH: int = 2
const RANDOM_CASES: int = 10000
const RANDOM_SAMPLE_SEED: int = 2035
const LOAD_TIMEOUT_MSEC: int = 60000
const CARRY_RUN_INDEX: int = 4
const CARRY_LOSS_COORD := Vector2i(1, -1)
const CARRY_LOST_EMBERS: int = 83
const CARRY_BANKED_EMBERS: int = 37
const CARRY_HEIRLOOM: String = "duelist_rapier"
const CARRY_RELIC: String = "eclipse_mantle"
const CARRY_GIFT_ID: String = "seed01-menu-gift"
const HISTORY_PATH: String = "user://seed01-recent-events.json"

class FloatingKeyboardStub extends RefCounted:
	var calls: Array[Rect2i]
	var dismissals: int = 0
	func showFloatingGamepadTextInput(_mode: int, x: int, y: int, w: int, h: int) -> bool:
		calls.append(Rect2i(x, y, w, h))
		return true
	func dismissFloatingGamepadTextInput() -> bool:
		dismissals += 1
		return true

var _failures: Array[String]

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	Store.set_storage_path("user://seed01-profile.json")
	Store.set_run_storage_path("user://seed01-run.save")
	Settings.set_storage_path("user://seed01-settings.json")
	History.set_storage_path(HISTORY_PATH)
	Analytics.set_storage_dir("user://seed01-analytics")
	var settings: Dictionary = Settings.default_settings()
	settings["reduced_motion"] = true
	Settings.save_settings(settings)
	_check_codec()
	_check_events()
	var installed: Dictionary = await _check_menu_and_resume()
	if not installed.is_empty(): _check_score(installed)
	print("SEED01 CHECK RESULT: %s" % ("PASS" if _failures.is_empty() else "FAIL (%d)" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)

func _check_codec() -> void:
	var known: Dictionary = {0: "0000000", 1: "0000001", 31: "000000Z", 32: "0000010", InitialGraph.SEED_MASK: "1ZZZZZZ", TEST_SEED: "ZZZZZZZ"}
	for number: int in known:
		_expect(SeedCode.encode(number) == known[number] and SeedCode.decode(known[number]) == number, "seed edge round-trip %d" % number)
	var rng := RandomNumberGenerator.new()
	rng.seed = RANDOM_SAMPLE_SEED
	for index: int in range(RANDOM_CASES):
		var number: int = (rng.randi() << 3) | (rng.randi() & 7)
		var code: String = SeedCode.encode(number)
		if SeedCode.decode(code) != number or code.length() != SeedCode.LENGTH:
			_expect(false, "random round-trip %d at sample %d" % [number, index])
			return
	_expect(SeedCode.decode("o1ilabc") == SeedCode.decode("0111ABC"), "case fold and aliases")
	_expect(SeedCode.decode("11111U1") == null and SeedCode.decode("111111") == null and SeedCode.decode("11111111") == null and SeedCode.decode("11111-1") == null, "invalid alphabet and lengths")
	_expect(SeedCode.encode(-1).is_empty() and SeedCode.encode(TEST_SEED + 1).is_empty(), "out-of-range values do not truncate")
	print("SEED01 CODEC: %d random cases and %d edge values checked" % [RANDOM_CASES, known.size()])

func _check_events() -> void:
	var engine := Run.new()
	var bare: Dictionary = engine.create_new_run(83, Store.default_data())
	var event_id: String = Events.select_event(bare)
	_expect(History.save_recent_events(TypedArrays.strings([event_id])), "write event memory fixture")
	var memory: String = FileAccess.get_file_as_string(HISTORY_PATH)
	var seeded: Dictionary = engine.create_new_run(83, Store.default_data(), true, 0, {}, "steel", true)
	var rotated: Dictionary = engine.create_new_run(83, Store.default_data())
	_expect(seeded["event_memory"].is_empty() and Events.select_event(seeded) == event_id, "seeded run ignores saved rotation")
	_expect(rotated["event_memory"] == [event_id] and Events.select_event(rotated) != event_id, "ordinary run reads saved rotation")
	var choices: Dictionary = {"seeded": true, "mode": "event", "event_state": {"page": "choices"}}
	var result: Dictionary = {"mode": "event", "event_state": {"page": "result", "event_id": event_id}}
	_expect(History.record_resolution(choices, result) and FileAccess.get_file_as_string(HISTORY_PATH) == memory, "seeded resolution leaves the memory file byte-identical")
	choices.erase("seeded")
	_expect(History.record_resolution(choices, result) and History.load_recent_events() == [event_id, event_id], "ordinary resolution still records history")
	print("SEED01 EVENT MEMORY: seeded and ordinary read/write paths checked")

func _check_menu_and_resume() -> Dictionary:
	var profile: Dictionary = Store.default_data()
	profile[Store.UMBRA_DEPTH_UNLOCKED_KEY] = TEST_DEPTH
	profile[Store.UMBRA_DEPTH_SELECTED_KEY] = TEST_DEPTH - 1
	profile["run_counter"] = CARRY_RUN_INDEX
	profile[Store.EMACIATED_AWAKENING_SEEN_KEY] = true
	profile = Tutorial.dismiss_tutorial(profile)
	profile = Store.leave_heirloom(profile, CARRY_HEIRLOOM)
	profile = Store.award_starting_relic_gift(profile, CARRY_GIFT_ID, CARRY_RELIC)
	profile = Store.record_lost_embers(profile, CARRY_LOST_EMBERS, CARRY_LOSS_COORD, CARRY_RUN_INDEX)
	profile = Store.set_embers(profile, CARRY_BANKED_EMBERS)
	_expect(Store.save_data(profile), "write pending profile carry-ins")
	profile = Store.load_data()
	var menu: Control = Menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu._on_start_button_pressed()
	var picker: Control = menu.get("_new_descent_panel")
	if not _expect(picker != null, "main menu opens New Descent"):
		return {}
	var field: LineEdit = picker.get_node("DepthDialog/SeedInput")
	var begin: Button = picker.get_node("DepthDialog/DepthBegin")
	var left: Button = picker.get_node("DepthDialog/DepthPrevious")
	var right: Button = picker.get_node("DepthDialog/DepthNext")
	var back: Button = picker.get_node("DepthDialog/DepthBack")
	_expect(field.get_rect() == Rect2(64, 688, 160, 40) and field.placeholder_text == "Random seed" and field.max_length == 7, "field has the approved geometry and placeholder")
	_expect(picker.typed_seed() == null and not begin.disabled, "empty field permits automatic seed")
	left.grab_focus()
	for control: Control in [right, field, back, begin]:
		_key(KEY_TAB)
		await process_frame
		_expect(root.gui_get_focus_owner() == control, "Tab focus reaches " + str(control.name))
	field.grab_focus()
	field.edit()
	for character: String in "o-iulabc2x":
		_key(KEY_NONE, character.unicode_at(0))
		await process_frame
	_expect(field.text == "011ABC2" and field.caret_column == 7 and not begin.disabled, "native LineEdit filters and caps typing")
	field.select_all()
	_key(KEY_BACKSPACE)
	await process_frame
	_key(KEY_NONE, "z".unicode_at(0))
	await process_frame
	_expect(begin.disabled, "partial code cannot start a descent")
	for count: int in range(6):
		_key(KEY_NONE, "z".unicode_at(0))
		await process_frame
	_expect(picker.typed_seed() == TEST_SEED and not begin.disabled, "complete maximum code starts a descent")
	var router: Node = root.get_node("InputRouter")
	router.call("set_forced_state_for_test", "controller", "steam_deck")
	var steam: Node = root.get_node("SteamService")
	var keyboard := FloatingKeyboardStub.new()
	steam.set("_steam", keyboard)
	steam.set("_initialized", true)
	back.grab_focus()
	field.grab_focus()
	_expect(keyboard.calls.is_empty(), "controller focus leaves floating keyboard closed")
	_pad(JOY_BUTTON_A)
	await process_frame
	var transform: Transform2D = root.get_final_transform() * field.get_global_transform_with_canvas()
	var rect: Rect2 = transform * Rect2(Vector2.ZERO, field.size)
	_expect(keyboard.calls == [Rect2i(rect.position.floor(), rect.end.ceil() - rect.position.floor())] and field.is_editing(), "controller A edits and requests Deck keyboard at field pixels")
	back.grab_focus()
	_expect(keyboard.dismissals == 1, "leaving the field dismisses the Deck keyboard")
	steam.set("_initialized", false)
	steam.set("_steam", null)
	# Verify a developer override cannot replace a typed seed mid-preparation.
	root.set_meta(InitialGraph.SEED_OVERRIDE, 9)
	picker.change_depth(1)
	begin.grab_focus()
	_key(KEY_ENTER)
	var deadline: int = Time.get_ticks_msec() + LOAD_TIMEOUT_MSEC
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("has_installed_run"): break
	root.remove_meta(InitialGraph.SEED_OVERRIDE)
	if not _expect(is_instance_valid(current_scene) and current_scene.has_method("has_installed_run"), "typed descent completed the menu transition"):
		return {}
	var state: Dictionary = current_scene.get("_run_state")
	_expect(state.get("seed") == TEST_SEED and state.get("seeded") == true and DepthRules.depth(state) == TEST_DEPTH, "scene installation retains typed seed and selected depth")
	_expect(state.get("section_map_layout_revision") == 9 and state["map_sections"].size() == 4, "typed menu launch installs a four-section revision-9 map")
	var read: Dictionary = Store.read_resumable_checkpoint().get("state", {})
	_expect(read.get("seed") == TEST_SEED and read.get("seeded") == true, "durable checkpoint retains seed and flag")
	var run_scene: Node = current_scene
	current_scene = null
	run_scene.queue_free()
	await process_frame
	root.set_meta("labyrinth_resume_saved_run", true)
	var resumed: Node = load("res://scenes/run_scene.tscn").instantiate()
	root.add_child(resumed)
	await process_frame
	var resume: Dictionary = resumed.get("_run_state")
	_expect(resume.get("seed") == TEST_SEED and resume.get("seeded") == true and DepthRules.depth(resume) == TEST_DEPTH, "real Continue boot retains seed, flag and depth")
	var pending: Dictionary = Store.load_data()
	_expect(int(pending["embers"]) == CARRY_BANKED_EMBERS and Store.heirloom(pending) == CARRY_HEIRLOOM and Store.pending_starting_relic_gifts(pending) == Store.pending_starting_relic_gifts(profile) and Store.recovery_marker(pending) == Store.recovery_marker(profile), "seeded start and Continue preserve bank, heirloom, gift and marker")
	_expect(Run.new().held_embers(resume) == 0 and not resume.has("starting_relic_gift_ids") and resume["relics"].is_empty() and not resume.has("map_recovery_coord"), "seeded Continue did not apply any pending carry-in")
	_expect(Boons.available_offers(resume).all(func(offer: Dictionary) -> bool: return offer["boon"] != "heirloom"), "seeded opening offers exclude the pending heirloom")
	resumed.call("_analytics_log_run_ended", "abandoned")
	_check_analytics(state)
	# The live Rise Again path uses the same ordinary startup transaction.
	resumed.call("_start_run")
	var ordinary: Dictionary = resumed.get("_run_state")
	var ordinary_profile: Dictionary = Store.load_data()
	_expect(not bool(ordinary.get("seeded", false)) and Run.new().held_embers(ordinary) == CARRY_BANKED_EMBERS, "next ordinary descent carries the stored bank")
	_expect(ordinary["relics"].has(CARRY_RELIC) and Store.pending_starting_relic_gifts(ordinary_profile).is_empty(), "next ordinary descent receives and acknowledges the pending relic")
	_expect(Boons.available_offers(ordinary).any(func(offer: Dictionary) -> bool: return offer["boon"] == "heirloom" and offer["item"] == CARRY_HEIRLOOM), "next ordinary descent offers the pending heirloom")
	var marker: Dictionary = Store.recovery_marker(ordinary_profile)
	_expect(int(marker.get("available_run", -1)) == int(ordinary.get("run_index", 0)) and int(marker.get("amount", 0)) == CARRY_LOST_EMBERS and ordinary.has("map_recovery_coord"), "next ordinary descent stages the deferred Lost Embers")
	_check_tutorial_deferral()
	print("SEED01 CARRY-INS: seeded launch and Continue preserved the pending profile; next ordinary descent offered carry-ins")
	resumed.queue_free()
	await process_frame
	print("SEED01 INPUT AND RESUME: native typing, focus, Deck keyboard request, menu launch and saved Continue checked")
	return state

func _check_tutorial_deferral() -> void:
	var profile: Dictionary = Store.default_data()
	profile = Tutorial.complete_milestone(profile, Tutorial.MILESTONE_MOVE)
	var deferred: Dictionary = Store.prepare_for_new_run(profile, {}, true)
	var seeded: Dictionary = Guided.mark_run_eligible(Run.new().create_new_run(0, deferred, true, 0, {}, "steel", true))
	_expect(Tutorial.completed_steps(deferred) == Tutorial.completed_steps(profile) and not seeded.has(Guided.RUN_ELIGIBILITY_KEY), "typed zero skips tutorial while leaving pending milestones intact")
	var ordinary: Dictionary = Guided.mark_run_eligible(Run.new().create_new_run(0, Store.prepare_for_new_run(deferred, seeded)))
	_expect(bool(ordinary.get(Guided.RUN_ELIGIBILITY_KEY, false)), "next ordinary descent retains the released tutorial restart")

func _check_score(state: Dictionary) -> void:
	var terminal: Dictionary = state.duplicate(true)
	terminal["mode"] = "victory"
	terminal["victory"] = true
	terminal["run_stats"]["dragons_slain"] = ["noctyrax"]
	var profile: Dictionary = terminal["progression"]
	var id: String = Run.run_result_id(terminal)
	var staged: Dictionary = Store.record_run_result(profile, id, Recap.result_stats(terminal))
	var completed: Dictionary = Store.record_run_completion(staged["data"], terminal)
	var record: Dictionary = Store.chronicle_records(completed).front()
	_expect(record.get("seeded") == true and SeedCode.from_state(record) == "ZZZZZZZ" and record["score_total"] > 0, "seeded victory gets a scored Chronicle record and its seed")
	_expect(Store.chronicle_totals(completed)["escapes"] == 1 and Store.chronicle_totals(completed)["best_score"] == 0, "seeded escape contributes to Chronicle totals without a best score")
	_expect(completed[Store.BEST_SCORE_KEY] == 0 and Store.depth_best_scores(completed).is_empty() and Store.unlocked_umbra_depth(completed) == TEST_DEPTH and not staged["result"]["new_best_score"], "seeded victory bypasses both best scores and depth unlock")
	_expect(Store.completion_run_id(terminal) in completed[Store.RUN_COMPLETION_IDS_KEY], "seeded victory retains completion receipt")
	var maximum_profile: Dictionary = profile.duplicate(true)
	maximum_profile[Store.UMBRA_DEPTH_UNLOCKED_KEY] = DepthRules.MAX_DEPTH
	var maximum_run: Dictionary = terminal.duplicate(true)
	maximum_run[DepthRules.STATE_KEY] = DepthRules.MAX_DEPTH
	var maximum_result: Dictionary = Store.record_run_result(maximum_profile, id, Recap.result_stats(maximum_run), maximum_run, "victory")
	_expect(Store.deepest_umbra_escape(maximum_result["data"]) == DepthRules.MAX_DEPTH and Store.depth_best_scores(maximum_result["data"]).is_empty(), "maximum-depth seeded escape still earns the existing completion marker")
	terminal.erase("seeded")
	var ordinary: Dictionary = Store.record_run_result(profile, id, Recap.result_stats(terminal), terminal, "victory")
	var ordinary_profile: Dictionary = ordinary["data"]
	_expect(Store.unlocked_umbra_depth(ordinary_profile) == TEST_DEPTH + 1 and ordinary_profile[Store.BEST_SCORE_KEY] > 0 and Store.depth_best_scores(ordinary_profile)[str(TEST_DEPTH)] > 0 and ordinary["result"]["new_best_score"], "ordinary victory unlocks depth and establishes both best scores")
	_expect(Store.chronicle_totals(ordinary_profile)["best_score"] == ordinary["result"]["score"], "ordinary victory establishes Chronicle best score")
	print("SEED01 PROGRESSION: seeded and ordinary victory settlement checked")

func _check_analytics(state: Dictionary) -> void:
	var engine := Run.new()
	var context: Dictionary = Snapshots.context(engine._combat_engine, engine, state["progression"], state)
	var receipt: Dictionary = Snapshots.run_ended_receipt(engine, state, "abandoned", context)
	var outbox: Dictionary = Snapshots.stage_receipt(state["progression"], receipt)
	var terminal_events: Array[Dictionary] = Store.progression_analytics_outbox(outbox)
	var ended: Dictionary = terminal_events.back()["payload"]
	var start_count: int = 0
	var end_count: int = 0
	for event: Dictionary in Analytics.load_all_events():
		if event["event_type"] not in ["run_started", "run_ended"]: continue
		if event["event_type"] == "run_started": start_count += 1
		else: end_count += 1
		_expect(event["payload"]["seeded"] == true and event["payload"]["seed_code"] == "ZZZZZZZ", "persisted %s payload fields" % event["event_type"])
	_expect(start_count == 1 and end_count == 1 and ended["seeded"] == true and ended["seed_code"] == "ZZZZZZZ", "one run_started and one run_ended JSONL row, with the same fields in the run_ended outbox")
	state = state.duplicate(false)
	state.erase("seeded")
	for payload: Dictionary in [Snapshots.run_started(state, state["progression"]), Snapshots.run_ended(engine, state, "abandoned")]:
		_expect(payload["seeded"] == false and payload["seed_code"] == "ZZZZZZZ", "ordinary payload retains displayable seed with false flag")
	print("SEED01 ANALYTICS: run_started and run_ended JSONL payloads and terminal outbox checked")

func _key(keycode: Key, unicode: int = 0) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.unicode = unicode
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)

func _pad(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)

func _expect(condition: bool, message: String) -> bool:
	if not condition:
		_failures.append(message)
		printerr("SEED01 ASSERTION: ", message)
	return condition
