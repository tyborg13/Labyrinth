extends SceneTree
## The real Continue cover, dialogue widget and departure save drive this proof.
## The follow-up row is installed only in this process.

const Menu = preload("res://scenes/main_menu.tscn")
const Run = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Table = preload("res://scripts/npc_line_table.gd")
const Memory = preload("res://scripts/npc_line_memory.gd")
const Boons = preload("res://scripts/opening_boon_rules.gd")
const NPC := "emaciated_man"
const AWAKENING := "em_awakening"
const FOLLOWUP := "proof_round2_followup"
const FIXTURE_SEED := 73491
const FIXTURE_RUN := 2
const SETTLE_FRAMES := 6
const WAIT_MSEC := 30000

var _failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	Settings.set_storage_path("user://npc01_round2_settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["reduced_motion"] = true
	settings["dialogue_speed"] = Settings.DIALOGUE_STANDARD
	Settings.save_settings(settings)
	var table: Array = Table.entries()
	Table._entries = table + [{
		"id": FOLLOWUP, "npc": NPC, "moment": "entrance_greeting", "priority": 900, "once": true,
		"cooldown_runs": 1, "weight": 1, "when": {"awakening_due": false}, "effects": [],
		"lines": [{"text": "First proof line."}, {"text": "Final proof line."}]
	}]
	await _early_departures()
	await _second_greeting()
	Table._entries = table
	print("NPC01 R2 PROOF: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)

func _fixture(name: String) -> void:
	Store.set_storage_path("user://npc01_round2_%s_profile.json" % name)
	Store.set_run_storage_path("user://npc01_round2_%s_run.save" % name)
	var profile: Dictionary = Store.mark_emaciated_first_meeting_seen(Store.default_data())
	profile["run_counter"] = FIXTURE_RUN
	profile["moltshards"] = 1
	var state: Dictionary = Run.new().create_new_run(FIXTURE_SEED, profile)
	state.erase(Boons.STATE_KEY)
	_check("fixture " + name, Store.save_data(profile) and Store.save_run_state(state), "fresh awakening due")

func _early_departures() -> void:
	_fixture("early")
	var cancelled: Dictionary = await _continue(true)
	var cancelled_receipt: Dictionary = _receipt()
	_check("Continue cancelled under cover", cancelled.get("covered_final") == AWAKENING and cancelled.get("covered_text_complete", false) and _unrecorded(cancelled_receipt), str(cancelled_receipt))
	var scene: Control = (await _continue()).get("scene")
	if not _check("Continue after cancellation", scene != null and _entry(scene) == AWAKENING, _entry(scene)):
		await _free_run(scene)
		return
	scene.call("_advance_dialogue")
	await _settle()
	var first: Dictionary = _receipt()
	_check("first line", bool(scene.get("_dialogue_text_complete")) and int(scene.get("_dialogue_line_index")) == 0 and _unrecorded(first), str(first))
	scene.call("_close_dialogue")
	await _settle()
	scene.call("_close_large_map")
	scene.call("_speak_to_emaciated_man")
	var after_close: Dictionary = _receipt()
	if not _check("early close replays awakening", _entry(scene) == AWAKENING and _unrecorded(after_close), "%s %s" % [_entry(scene), after_close]):
		await _free_run(scene)
		return
	_jump_to_final(scene)
	await _settle()
	var partial: Dictionary = _receipt()
	_check("partial final line", not bool(scene.get("_dialogue_text_complete")) and _unrecorded(partial), str(partial))
	_check("quit on partial final line", await scene.call("_save_for_quit"), "checkpoint saved")
	await _free_run(scene)
	var resumed: Control = (await _continue()).get("scene")
	var after_quit: Dictionary = _receipt()
	_check("Continue after early quit", _entry(resumed) == AWAKENING and _unrecorded(after_quit), "%s %s" % [_entry(resumed), after_quit])
	await _free_run(resumed)

func _second_greeting() -> void:
	_fixture("second")
	var scene: Control = (await _continue()).get("scene")
	if not _check("first greeting in visit", _entry(scene) == AWAKENING, _entry(scene)):
		await _free_run(scene)
		return
	_finish_greeting(scene)
	await _settle()
	var first: Dictionary = _receipt()
	_check("first final line records awakening", first["awakening"] and first["seen"] == [AWAKENING] and first["times"] == 1, str(first))
	await _close_and_save(scene)

	var next_scene: Control = (await _continue()).get("scene")
	if not _check("same visit selects follow-up", _entry(next_scene) == FOLLOWUP, _entry(next_scene)):
		await _free_run(next_scene)
		return
	next_scene.call("_advance_dialogue")
	await _settle()
	var early: Dictionary = _receipt()
	_check("follow-up first line leaves prior receipt intact", early == first, str(early))
	_finish_greeting(next_scene)
	await _settle()
	var both: Dictionary = _receipt()
	_check("same visit records both final lines", both["seen"] == [AWAKENING, FOLLOWUP] and both["times"] == 2
		and both["presentation"] == first["presentation"] and both["presented_id"] == FOLLOWUP
		and both["recent"] == [FOLLOWUP, AWAKENING] and both["cooldowns"] == {FOLLOWUP: FIXTURE_RUN}, str(both))
	await _close_and_save(next_scene)

	var reopened: Control = (await _continue()).get("scene")
	if not _check("finished once-entry skipped on the next Continue", not _entry(reopened).is_empty() and _entry(reopened) != FOLLOWUP, _entry(reopened)):
		await _free_run(reopened)
		return
	var first_idle: String = _entry(reopened)
	_finish_greeting(reopened)
	await _settle()
	var idle_receipt: Dictionary = _receipt()
	await _close_and_save(reopened)
	var rotated: Control = (await _continue()).get("scene")
	var pending_idle: String = _entry(rotated)
	if not _check("ordinary room greeting rotates", not pending_idle.is_empty() and pending_idle != first_idle, "%s -> %s" % [first_idle, pending_idle]):
		await _free_run(rotated)
		return
	_check("quit with rotated greeting unread", await rotated.call("_save_for_quit"), pending_idle)
	await _free_run(rotated)
	var restored: Control = (await _continue()).get("scene")
	_check("Continue retains exact unread room entry", _entry(restored) == pending_idle and _receipt() == idle_receipt,
		"%s -> %s %s" % [pending_idle, _entry(restored), _receipt()])
	await _free_run(restored)

func _continue(cancel: bool = false) -> Dictionary:
	var menu: Node = Menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu.continue_button.pressed.emit()
	var cover: Node = current_scene
	var result: Dictionary = {}
	if cover == null or not cover.has_signal("finished"):
		menu.queue_free()
		return result
	cover.phase_changed.connect(func(phase: StringName) -> void:
		if not cancel or phase != &"revealing": return
		var destination: Control = cover.destination
		result["covered_final"] = _entry(destination)
		_finish_greeting(destination)
		result["covered_text_complete"] = bool(destination.get("_dialogue_text_complete"))
		cover.cancel_loading_for_quit()
		cover.queue_free()
	)
	cover.finished.connect(func(destination: Node) -> void: result["scene"] = destination)
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	while not result.has("scene") and is_instance_valid(cover) and Time.get_ticks_msec() < deadline:
		await process_frame
	await _settle()
	if is_instance_valid(menu): menu.queue_free()
	return result

func _receipt() -> Dictionary:
	var profile: Dictionary = Store.load_data()
	var memory: Dictionary = Memory.for_npc(profile, NPC)
	return {
		"awakening": bool(profile.get(Store.EMACIATED_AWAKENING_SEEN_KEY, false)),
		"seen": memory.get("seen_once", []), "recent": memory.get("recent", []),
		"cooldowns": memory.get("last_picked_runs", {}), "times": memory.get("times_met", 0),
		"presentation": memory.get("presentation", ""), "presented_id": memory.get("presented_id", "")
	}

func _unrecorded(receipt: Dictionary) -> bool:
	return not receipt["awakening"] and receipt["seen"].is_empty() and receipt["recent"].is_empty() and receipt["times"] == 0

func _entry(scene: Control) -> String:
	if not is_instance_valid(scene): return ""
	var script_data: Dictionary = scene.get("_dialogue_script")
	return str(script_data.get("npc_line_pick", {}).get("id", ""))

func _jump_to_final(scene: Control) -> void:
	var script_data: Dictionary = scene.get("_dialogue_script")
	var lines: Array = script_data.get("lines", [])
	if not lines.is_empty(): scene.call("_show_dialogue_line", lines.size() - 1)

func _finish_greeting(scene: Control) -> void:
	_jump_to_final(scene)
	scene.call("_advance_dialogue")

func _close_and_save(scene: Control) -> void:
	scene.call("_close_dialogue")
	await _settle()
	scene.call("_close_large_map")
	_check("save after closing greeting and map", await scene.call("_save_for_quit"), "checkpoint saved")
	await _free_run(scene)

func _free_run(scene: Control) -> void:
	if is_instance_valid(scene):
		preload("res://scripts/run_persistence.gd").flush(scene)
		scene.queue_free()
	await process_frame

func _settle() -> void:
	for _frame: int in SETTLE_FRAMES: await process_frame

func _check(label: String, passed: bool, evidence: String) -> bool:
	if not passed: _failures += 1
	print("NPC01 R2 %s %s %s" % [label, "PASS" if passed else "FAIL", evidence])
	return passed
