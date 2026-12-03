extends SceneTree
## Exercise the review scenarios through Continue, the save boundary and the
## real dialogue views. Released fixtures come from round3_legacy_fixture.gd.

const Menu = preload("res://scenes/main_menu.tscn")
const Run = preload("res://scripts/run_engine.gd")
const Profile = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Dialogue = preload("res://scripts/dialogue_engine.gd")
const Table = preload("res://scripts/npc_line_table.gd")
const Facts = preload("res://scripts/npc_line_facts.gd")
const Memory = preload("res://scripts/npc_line_memory.gd")
const Flow = preload("res://scripts/start_room_map_flow.gd")
const SEED := 73491
const RUN_INDEX := 2
const LEGACY_ROOM := "room_0_0_emaciated_man"
const RETURN_FINAL := "Maybe this time's the one. Then again... probably not."
const NPC := "emaciated_man"
const IDLE := "em_idle_1"
const FRAMES := 6
const WAIT_MSEC := 30000

var _failed: bool = false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		_result("arguments", false, "expected the directory of released fixtures")
		quit(1)
		return
	Settings.set_storage_path("user://npc01_round3_settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["dialogue_speed"] = Settings.DIALOGUE_STANDARD
	settings["reduced_motion"] = true
	Settings.save_settings(settings)
	await _receipts()
	await _shop(args[0])
	await _legacy_shop_dialogue(args[0])
	for patch: String in ["patch14", "patch15"]:
		await _legacy_return(args[0], patch)
	await _explicit_pin()
	_history()
	_samples()
	print("NPC01 R3 PROOF: %s" % ("FAIL" if _failed else "PASS"))
	quit(int(_failed))

func _receipts() -> void:
	_set_storage("receipts")
	_write_room({})
	var scene: Control = await _continue()
	if not _is_entry(scene, IDLE, "01 initial returning greeting"): return
	await _finish_line(scene)
	for _talk: int in 3:
		await _close_dialogue(scene)
		scene.call("_speak_to_emaciated_man")
		await _finish_line(scene)
	await _close_dialogue(scene)
	await _depart(scene)
	scene = await _continue()
	if not _is_entry(scene, IDLE, "01 same entry opens again"): return
	var before: Dictionary = _memory(NPC)
	var unread: Dictionary = await _depart(scene)
	scene = await _continue()
	if not _is_entry(scene, IDLE, "01 unread entry resumes"): return
	await _finish_line(scene)
	var after: Dictionary = _memory(NPC)
	_result("01 new showing of same entry", before.get("times_met") == 4 and unread.get("npc_line_recorded") == false
		and after.get("times_met") == 5 and after.get("recent", []).front() == IDLE,
		"times_met %s -> %s, recent=%s, unread flag=%s" % [before.get("times_met"), after.get("times_met"), after.get("recent"), unread.get("npc_line_recorded")])
	var read: Dictionary = await _depart(scene)
	scene = await _continue()
	if not _is_entry(scene, IDLE, "01 recorded entry resumes"): return
	await _finish_line(scene)
	_result("01 recorded showing", read.get("npc_line_recorded") == true and _memory(NPC) == after,
		"recorded flag=%s, times_met=%s" % [read.get("npc_line_recorded"), _memory(NPC).get("times_met")])
	await _free_scene(scene)

func _shop(directory: String) -> void:
	if not _open_fixture(directory, "patch15-shop"): return
	var scene: Control = await _continue()
	if scene == null: return
	var map: Control = scene.get("_large_map_scrim")
	var shop: Control = scene.get("_scavenger_shop_view")
	var covered: bool = map.visible and shop.greeting_visible() and _memory("scavenger").is_empty()
	scene.call("_close_large_map")
	await process_frame
	var shown: Dictionary = _memory("scavenger")
	_result("02 patch15 Scavenger behind map", covered and not map.visible and shown.get("times_met") == 1 and not str(shown.get("presented_id", "")).is_empty(),
		"unrecorded while covered=%s, first uncovered frame=%s" % [covered, shown.get("presented_id")])
	await _free_scene(scene)

func _legacy_shop_dialogue(directory: String) -> void:
	if not _open_fixture(directory, "patch15-shop"): return
	var state: Dictionary = Profile.load_saved_run()
	var coord: Vector2i = state["current_room"]
	state[Flow.DEPARTURE_PRESENTATION_KEY] = {"dialogue_id": "room_%d_%d_scavenger" % [coord.x, coord.y], "line_index": 1}
	_result("fixture released Scavenger room dialogue", Profile.save_run_state(state), str(coord))
	var scene: Control = await _continue()
	if scene == null: return
	_result("03 released Scavenger room ID", _entry(scene) == "scavenger_default" and scene.get("_dialogue_line_index") == 1,
		"%s line %d" % [_entry(scene), int(scene.get("_dialogue_line_index")) + 1])
	await _free_scene(scene)

func _legacy_return(directory: String, patch: String) -> void:
	if not _open_fixture(directory, patch + "-return"): return
	var scene: Control = await _continue()
	if scene == null: return
	var body: RichTextLabel = scene.get("_dialogue_text_label")
	_result("03 " + patch + " returning greeting", _entry(scene) == "em_return" and scene.get("_dialogue_line_index") == 2
		and body.get_parsed_text() == RETURN_FINAL, "%s line %d" % [_entry(scene), int(scene.get("_dialogue_line_index")) + 1])
	await _free_scene(scene)

func _explicit_pin() -> void:
	_set_storage("raised-priority")
	_write_room({"dialogue_id": LEGACY_ROOM, "line_index": 0, "npc_line_id": IDLE})
	var original: Array = Table.entries()
	var altered: Array = original.duplicate(true)
	for entry: Dictionary in altered:
		if entry["id"] == IDLE: entry["priority"] = 50
	Table._entries = altered
	var scene: Control = await _continue()
	if scene != null:
		var dialog: Dictionary = scene.get("_dialogue_script")
		_result("03 raised-priority pin", _entry(scene) == IDLE and dialog.get("id") != LEGACY_ROOM and scene.get("_dialogue_line_index") == 0,
			"%s %s" % [dialog.get("id"), _entry(scene)])
		await _free_scene(scene)
	Table._entries = original

	_set_storage("unmatched")
	_write_room({"dialogue_id": "unmatched", "line_index": 2})
	scene = await _continue()
	if scene != null:
		_result("03 unmatched pin", _entry(scene) == IDLE and scene.get("_dialogue_line_index") == 0, "%s line %d" % [_entry(scene), int(scene.get("_dialogue_line_index")) + 1])
		await _free_scene(scene)

func _history() -> void:
	var profile: Dictionary = Profile.default_data()
	profile[Profile.UMBRA_DEPTH_UNLOCKED_KEY] = 4
	profile[Profile.UMBRA_DEPTH_BESTS_KEY] = {"3": 400}
	var flags: Array = []
	for id: String in ["seeded-a", "seeded-b", "normal"]:
		profile = Profile.record_chronicle(profile, {"run_id": id, "outcome": "defeat", "umbra_depth": 4, "seeded": id != "normal"})
		flags.append(profile[Profile.CHRONICLE_RECORDS_KEY].front()["new_depth"])
	_result("04 new depth", flags == [false, false, true], "two seeded defeats and one normal finish: %s" % [flags])

	for escaped: bool in [true, false]:
		var old: Dictionary = Profile.default_data()
		old["progression_schema"] = 7
		var defeats: Array[Dictionary]
		for n: int in 50: defeats.append({"run_id": "old-%d" % n, "outcome": "defeat"})
		old[Profile.CHRONICLE_RECORDS_KEY] = defeats
		old[Profile.CHRONICLE_TOTALS_KEY] = {"escapes": int(escaped), "runs": 50 + int(escaped)}
		old[Profile.UMBRA_DEPTH_UNLOCKED_KEY] = int(escaped)
		old = Profile.record_chronicle(Profile.normalized_data(old), {"run_id": "vyraketh", "outcome": "defeat", "slain_dragon_ids": ["vyraketh"]})
		var facts: Dictionary = Facts.collect(NPC, old, {})
		var expected: Array = [] if escaped else ["vyraketh"]
		_result("05 old profile escaped=%s" % escaped, facts["last_first_kills"] == expected and facts["dragons_ever"].size() == (6 if escaped else 1),
			"dragons_ever=%s first_kills=%s" % [facts["dragons_ever"], facts["last_first_kills"]])

func _samples() -> void:
	var samples: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tools/npc_lines_samples.json"))
	for sample: Dictionary in samples:
		var row: Dictionary = {}
		for npc: String in Dialogue.MOMENTS:
			var facts: Dictionary = {"first_meeting_seen": false, "awakening_due": false, "umbra_warning_due": false, "runs_total": 0, "scavenger_shop_panel": true}
			facts.merge(sample.get("facts", {}), true)
			facts.merge(sample.get("per_npc", {}).get(npc, {}), true)
			var tokens: Dictionary = {"runs_total": str(int(facts["runs_total"]))}
			tokens.merge(sample.get("tokens", {}), true)
			var memory: Dictionary = sample.get("memory", {}).get(npc, {})
			var visit: String = str(sample.get("presentation", {}).get(npc, ""))
			var pin: String = sample.get("resume_entry", {}).get(npc, "")
			if pin.is_empty() and not visit.is_empty() and visit == memory.get("presentation"):
				pin = memory.get("presented_id", "")
			var selected: Dictionary = Table.pick(Table.entries(), npc, Dialogue.MOMENTS[npc], facts, tokens, memory, int(sample["run_counter"]), pin)
			row[npc + "/" + Dialogue.MOMENTS[npc]] = selected.get("id")
		print("NPC01 R3 SAMPLE " + JSON.stringify({"name": sample["name"], "picks": row}))
		if sample["name"] == "awakening checkpoint pin without receipt":
			_result("06 checkpoint pin with no receipt", row["emaciated_man/entrance_greeting"] == "em_awakening", str(row["emaciated_man/entrance_greeting"]))

func _set_storage(label: String) -> void:
	Profile.set_storage_path("user://npc01_round3_%s_profile.json" % label)
	Profile.set_run_storage_path("user://npc01_round3_%s_run.save" % label)

func _write_room(presentation: Dictionary) -> void:
	var profile: Dictionary = Profile.mark_emaciated_first_meeting_seen(Profile.default_data())
	profile["run_counter"] = RUN_INDEX
	var state: Dictionary = Run.new().create_new_run(SEED, profile)
	state.erase("opening_boon")
	if not presentation.is_empty(): state[Flow.DEPARTURE_PRESENTATION_KEY] = presentation
	_result("fixture", Profile.save_data(profile) and Profile.save_run_state(state), str(presentation))

func _open_fixture(directory: String, name: String) -> bool:
	var source: String = directory.path_join(name)
	var profile: String = "user://npc01_round3_%s_profile.json" % name
	var run: String = "user://npc01_round3_%s_run.save" % name
	for pair: Array in [["progression.json", profile], ["run.save", run]]:
		if DirAccess.copy_absolute(source.path_join(pair[0]), ProjectSettings.globalize_path(pair[1])) != OK:
			_result("fixture " + name, false, "missing released save")
			return false
	_set_storage(name)
	return true

func _continue() -> Control:
	var menu: Control = Menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu.get("continue_button").pressed.emit()
	var cover: Node = current_scene
	if cover == null or not cover.has_signal("finished"):
		_result("Continue", false, "loading cover missing")
		return null
	var proof: Dictionary = {}
	cover.connect("finished", func(scene: Control) -> void: proof["scene"] = scene)
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	while not proof.has("scene") and is_instance_valid(cover) and Time.get_ticks_msec() < deadline:
		await process_frame
	await _settle()
	if not proof.has("scene"): _result("Continue", false, "handoff missing")
	return proof.get("scene")

func _depart(scene: Control) -> Dictionary:
	_result("Save & Quit", await scene.call("_save_for_quit"), "checkpoint saved")
	var presentation: Dictionary = Profile.load_saved_run().get(Flow.DEPARTURE_PRESENTATION_KEY, {})
	await _free_scene(scene)
	return presentation

func _memory(npc: String) -> Dictionary:
	return Memory.for_npc(Profile.load_data(), npc)

func _entry(scene: Control) -> String:
	if scene == null: return ""
	var dialogue: Dictionary = scene.get("_dialogue_script")
	return str(dialogue.get("npc_line_pick", {}).get("id", ""))

func _is_entry(scene: Control, expected: String, label: String) -> bool:
	var entry: String = _entry(scene)
	_result(label, entry == expected, entry)
	return entry == expected

func _finish_line(scene: Control) -> void:
	var script: Dictionary = scene.get("_dialogue_script")
	var lines: Array = script.get("lines", [])
	scene.call("_show_dialogue_line", lines.size() - 1)
	scene.call("_advance_dialogue")
	await _settle()

func _close_dialogue(scene: Control) -> void:
	scene.call("_close_dialogue")
	await _settle()
	scene.call("_close_large_map")

func _settle() -> void:
	for _frame: int in FRAMES: await process_frame

func _free_scene(scene: Control) -> void:
	preload("res://scripts/run_persistence.gd").flush(scene)
	scene.queue_free()
	await process_frame

func _result(label: String, passed: bool, evidence: String) -> void:
	if not passed: _failed = true
	print("NPC01 R3 %s %s %s" % [label, "PASS" if passed else "FAIL", evidence])
