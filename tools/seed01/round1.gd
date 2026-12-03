extends SceneTree

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const EngineRules = preload("res://scripts/run_engine.gd")
const Recap = preload("res://scripts/run_end_recap_overlay.gd")
const Opening = preload("res://tests/helpers/opening_boon_fixture.gd")
const Heirloom = preload("res://tests/helpers/heirloom_fixture.gd")
const MenuScene = preload("res://scenes/main_menu.tscn")
const RunScene = preload("res://scenes/run_scene.tscn")

const FIXTURE_SEED: int = 83
const FIXTURE_CODE: String = "000002K"
const SPENT_BANK: int = 300
const EARLIER_LOSS: int = 91
const DEFEAT_LOSS: int = 20
const SOURCE_RUN: int = 4
const LOSS_ROOM := Vector2i(1, -1)
const LOAD_TIMEOUT_MSEC: int = 60000
const PROMPT: String = "opening_boon_heirloom_prompt"
const CONFIRMATION: String = "opening_boon_heirloom_confirmation"

var _engine := EngineRules.new()
var _failures: int = 0
var _release: bool

func _initialize() -> void:
	Runtime.apply_from_environment()
	_release = OS.get_cmdline_user_args().has("--release")
	_run.call_deferred()

func _run() -> void:
	if OS.get_cmdline_user_args().has("--measure-note"):
		var font: Font = preload("res://scripts/ui_typography.gd").text_font()
		var line: String = "Your heirloom, lost Embers and waiting relics stay for your next unseeded descent."
		var width: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		print("SEED01 R1 NOTE WIDTH: %.2f / 732 px at 17 px" % width)
		quit(0 if width <= 732 else 1)
		return
	Settings.set_storage_path("user://seed01-r1-settings.json")
	var settings := Settings.default_settings()
	settings["reduced_motion"] = true
	Settings.save_settings(settings)
	for kind: String in ["spent", "recovered"]:
		var control: Dictionary = await _replacement(kind, false)
		_expect(control == {"first_bank": 0, "first_loss": 0, "next_held": 0, "next_loss": 0}, "automatic control settles " + kind)
		if _release: continue
		var typed: Dictionary = await _replacement(kind, true)
		_expect(typed == control, "typed replacement matches the automatic control for " + kind)
	if not _release:
		await _defeat(true)
		await _defeat(false)
	for phase: String in ["choice", "ceremony", "confirmation"]:
		await _heirloom(phase)
	if not _release:
		await _seed_edit("key")
		await _seed_edit("paste")
	print("SEED01 R1 RESULT: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)

func _isolate(id: String) -> void:
	Store.set_storage_path("user://seed01-r1-" + id + "-profile.json")
	Store.set_run_storage_path("user://seed01-r1-" + id + "-run.save")
	Analytics.set_storage_dir("user://seed01-r1-" + id + "-analytics")

func _replacement(kind: String, typed: bool) -> Dictionary:
	var variant: String = "typed" if typed else "automatic"
	_isolate(kind + "-" + variant)
	var profile := Opening.unlocked_profile()
	profile["run_counter"] = SOURCE_RUN
	if kind == "spent":
		profile = Store.set_embers(profile, SPENT_BANK)
	else:
		profile = Store.record_lost_embers(profile, EARLIER_LOSS, LOSS_ROOM, SOURCE_RUN - 1)
	var old := _engine.create_new_run(FIXTURE_SEED, profile)
	old["analytics"] = {"run_id": "seed01-r1-outgoing-" + kind + "-" + variant}
	_expect(Store.save_data(profile) and Store.save_run_state(old), "install outgoing " + kind)
	if kind == "spent":
		var old_scene: Node = await _open_run(true)
		old_scene._run_state = _engine.spend_held_embers(old_scene._run_state, SPENT_BANK)
		_expect(await old_scene._save_for_quit(), "Save & Quit after spending the starting bank")
		await _dispose(old_scene)
		_expect(int(Store.load_data()["embers"]) == SPENT_BANK and _engine.held_embers(Store.load_saved_run()) == 0, "only the outgoing checkpoint owns the spent wallet")
	else:
		old["current_room"] = old.get("map_recovery_coord", LOSS_ROOM)
		old = _engine._apply_recovered_embers_from_combat(old, {"recovered_embers_total": EARLIER_LOSS})
		_expect(Store.save_run_state(old), "checkpoint the pickup without a profile write")
		_expect(Store.recovery_marker(old["progression"]).is_empty() and _loss(Store.load_data()) == EARLIER_LOSS and _engine.held_embers(old) == EARLIER_LOSS, "simulate exit with the durable pickup ahead of the disk profile")
	var first: Node = await _open_run(false, typed)
	_expect(bool(first._run_state.get("seeded", false)) == typed, "replacement starts in expected seed mode")
	var installed := Store.load_data()
	var result := {"first_bank": int(installed["embers"]), "first_loss": _loss(installed)}
	await _dispose(first)
	var next: Node = await _open_run(false)
	result["next_held"] = _engine.held_embers(next._run_state)
	result["next_loss"] = _loss(next._run_state["progression"])
	_expect(_loss(Store.load_data()) == result["next_loss"], "next profile and descent agree on recovery")
	await _dispose(next)
	print("SEED01 R1 REPLACEMENT %s %s: %s" % [kind, variant, JSON.stringify(result)])
	return result

func _defeat(pending: bool) -> void:
	_isolate("defeat-" + str(pending))
	var profile := Opening.unlocked_profile()
	profile["run_counter"] = SOURCE_RUN
	if pending: profile = Store.record_lost_embers(profile, EARLIER_LOSS, LOSS_ROOM, SOURCE_RUN)
	_expect(Store.save_data(profile), "write profile for seeded defeat")
	var original_marker := Store.recovery_marker(Store.load_data())
	var scene: Node = await _open_run(false, true)
	var defeated: Dictionary = _engine.set_held_embers(scene._run_state, DEFEAT_LOSS)
	defeated["mode"] = "defeat"
	defeated["game_over"] = true
	defeated["current_room"] = LOSS_ROOM
	var outcome: Dictionary = scene._persist_run_state_snapshot(defeated, false, "seed01_r1_defeat")
	_expect(outcome.get("saved", false), "persist seeded defeat")
	var terminal: Dictionary = outcome["state"]
	var after := Store.load_data()
	var model := Recap.build_model(terminal, after, "defeat", DEFEAT_LOSS)
	var marker := Store.recovery_marker(after)
	var expected_text: String = "Embers lost 20." if pending else "Embers lost 20. They wait in Section I of your next run."
	_expect(model["embers_text"] == expected_text, "recap copy for pending=%s" % pending)
	var correct_marker: bool = marker == original_marker if pending else _loss(after) == DEFEAT_LOSS and Store.recovery_coord(after) == LOSS_ROOM and int(marker.get("available_run", -1)) == int(terminal["run_index"]) + 1
	_expect(correct_marker, "profile marker for pending=%s" % pending)
	print("SEED01 R1 DEFEAT pending=%s: %s marker=%s" % [pending, model["embers_text"], JSON.stringify(marker)])
	await _dispose(scene)

func _heirloom(phase: String) -> void:
	_isolate("heirloom-" + phase)
	var profile := Opening.unlocked_profile()
	profile["run_counter"] = SOURCE_RUN
	_expect(Store.save_data(profile), "write empty heirloom slot")
	var scene: Node = await _open_run(false, not _release)
	var terminal: Dictionary = Heirloom.equip(scene._run_state)
	terminal["mode"] = "victory"
	terminal["victory"] = true
	_expect(Store.save_run_state(terminal), "seed the heirloom terminal fixture")
	scene._load_run_state(terminal)
	await process_frame
	_expect(scene._dialogue_script.get("id") == PROMPT, "eligible run displays the choice")
	if phase != "choice":
		scene._opening_boon_flow.leave_heirloom(scene, Heirloom.PROOF_ITEMS[0])
		if phase == "confirmation" and scene._opening_boon_flow.active():
			scene._opening_boon_flow.overlay.ceremony.skip()
		_expect(Store.heirloom(Store.load_data()) == Heirloom.PROOF_ITEMS[0], "choice is durably recorded")
	_expect(await scene._save_for_quit(), "Save & Quit at " + phase)
	await _dispose(scene)
	var menu: Node = await _open_menu()
	var available: bool = not menu.continue_button.disabled
	var observed: String = ""
	var expected: String = PROMPT if phase == "choice" else CONFIRMATION
	if available:
		menu._on_continue_button_pressed()
		var resumed: Node = await _await_run()
		if resumed != null:
			observed = str(resumed._dialogue_script.get("id", ""))
			await _dispose(resumed)
		else:
			await _dispose(menu)
	else:
		await _dispose(menu)
	_expect(available and observed == expected, "Continue restores %s at %s" % [expected, phase])
	print("SEED01 R1 HEIRLOOM %s/%s: continue=%s dialogue=%s" % ["release" if _release else "typed", phase, available, observed])

func _seed_edit(kind: String) -> void:
	_isolate("input-" + kind)
	var profile := Opening.unlocked_profile()
	profile[Store.UMBRA_DEPTH_UNLOCKED_KEY] = 1
	_expect(Store.save_data(profile), "unlock the seed picker")
	var menu: Node = await _open_menu()
	menu._on_start_button_pressed()
	var panel: Control = menu.get("_new_descent_panel")
	var field: LineEdit = panel.get_node("DepthDialog/SeedInput")
	field.grab_focus()
	field.edit()
	for digit: String in FIXTURE_CODE:
		_key(digit.unicode_at(0))
		await process_frame
	field.select_all()
	var before: Array = _edit_state(field)
	if kind == "key":
		_key("U".unicode_at(0))
	else:
		# The headless DisplayServer has no clipboard. Feed the text insertion
		# and selection replacement performed by LineEdit's native Paste.
		var paste := InputEventAction.new()
		paste.action = &"ui_paste"
		paste.pressed = true
		field.gui_input.emit(paste)
		field.delete_text(field.get_selection_from_column(), field.get_selection_to_column())
		field.deselect()
		field.insert_text_at_caret("U12")
	await process_frame
	var after: Array = _edit_state(field)
	_expect(after == before, "invalid %s keeps text, caret and selection" % kind)
	panel.begin()
	var started: Node
	if bool(menu.get("_loading_run")): started = await _await_run()
	var code_seed: int = int(started._run_state.get("seed", -1)) if started != null else -1
	var typed: bool = bool(started._run_state.get("seeded", false)) if started != null else false
	_expect(typed and code_seed == FIXTURE_SEED, "Begin uses the displayed seed after invalid " + kind)
	print("SEED01 R1 INPUT %s: before=%s after=%s seed=%d typed=%s" % [kind, JSON.stringify(before), JSON.stringify(after), code_seed, typed])
	await _dispose(started if started != null else menu)

func _edit_state(field: LineEdit) -> Array:
	var selection: Vector2i = Vector2i(field.get_selection_from_column(), field.get_selection_to_column()) if field.has_selection() else Vector2i(-1, -1)
	return [field.text, field.caret_column, selection.x, selection.y]

func _key(unicode: int) -> void:
	var key := InputEventKey.new()
	key.unicode = unicode
	key.pressed = true
	root.push_input(key, true)

func _open_run(resume: bool, typed: bool = false) -> Node:
	if resume: root.set_meta("labyrinth_resume_saved_run", true)
	var scene: Node = RunScene.instantiate()
	if typed: scene.set("_initial_typed_seed", FIXTURE_SEED)
	root.add_child(scene)
	current_scene = scene
	await process_frame
	_expect(scene.has_installed_run(), "install run scene")
	return scene

func _open_menu() -> Node:
	var menu: Node = MenuScene.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	return menu

func _await_run() -> Node:
	var deadline: int = Time.get_ticks_msec() + LOAD_TIMEOUT_MSEC
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("has_installed_run") and current_scene.has_installed_run():
			return current_scene
	return null

func _dispose(scene: Node) -> void:
	if not is_instance_valid(scene): return
	if current_scene == scene: current_scene = null
	scene.queue_free()
	await process_frame
	await process_frame

func _loss(profile: Dictionary) -> int:
	return int(Store.recovery_marker(profile).get("amount", 0))

func _expect(condition: bool, message: String) -> void:
	if condition: return
	_failures += 1
	printerr("SEED01 R1 ASSERTION: ", message)
