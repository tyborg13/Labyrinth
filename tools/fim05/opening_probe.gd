extends "res://tools/qa159/opening_probe.gd"
## Assert Save & Quit and title Continue against the production opening route.

const MeetingID := "emaciated_first_meeting"
const PresentationKey := "departure_room_presentation"
const MapCuts := {"map-0.50": 0.50, "map-2.10": 2.10, "map-4.00": 4.00}
const MeetingCuts := {"meeting-1": 0, "meeting-3": 2, "meeting-5": 4, "old-save": 2}

var _cut := OS.get_environment("FIM05_CUT")
var _saved: Dictionary
var _saw_resumed_dialogue := false
var _saw_resumed_typewriter := false
var _saw_resumed_intro := false

func _meeting_to_line() -> bool:
	var last_line: int = MeetingCuts[_cut]
	for index: int in range(last_line + 1):
		if not await until(func() -> bool:
			return scene._dialogue_line_index == index and scene._dialogue_text_complete,
			"Reach meeting page %d" % (index + 1)): return false
		if index < last_line: await _click_dialogue()
	return true

func _click_dialogue() -> void:
	await driver.click(scene._dialogue_overlay.get_global_transform_with_canvas() * Vector2(16, 16))

func _map_intro() -> bool:
	if _cut == "choose-path": return await super._map_intro()
	if not await until(func() -> bool: return is_instance_valid(_intro()) and _intro().active, "Map intro starts"): return false
	var intro: Node = _intro()
	if MapCuts.has(_cut):
		if not await until(func() -> bool:
			return is_instance_valid(intro) and intro.active and intro.elapsed >= MapCuts[_cut],
			"Reach map cut " + _cut): return false
	else:
		if not await until(func() -> bool: return not is_instance_valid(intro) or not intro.active, "Map intro ends"): return false
	if not require(scene._large_map_scrim.visible and not scene._dialogue_active
		and scene._large_map_view.intro_input_locked() == MapCuts.has(_cut), "Cut on the requested map screen"): return false
	await _quit_continue()
	return not failed

func _equip() -> bool:
	if not await super._equip(): return false
	if not await until(func() -> bool:
		return scene._large_map_scrim.visible and _choose_path_live(Tutorial.PHASE_CHOOSE_PATH),
		"Guided Choose Path map is live"): return false
	await _quit_continue()
	_done()
	return false

func _quit_continue() -> void:
	var before: Dictionary = _snapshot()
	_emit("before_quit", before)
	# Record the observed cut before waiting for another drawn frame.
	if not _dry_run: _record_still("before-quit")
	scene._on_save_and_quit_pressed()
	if not await until(func() -> bool: return _usable_named(current_scene, "ContinueButton"),
		"Title Continue", CONTINUE_BUDGET): return
	if _cut == "old-save":
		var old_save: String = OS.get_environment("FIM05_OLD_SAVE")
		if not require(not old_save.is_empty() and DirAccess.copy_absolute(old_save, _output.path_join("run.save")) == OK,
			"Install production checkpoint from the baseline run"): return
	_saved = Store.load_saved_run()
	_emit("checkpoint", {"presentation": _saved.get(PresentationKey), "intro_seen": _saved.get("map_intro_sections")})
	process_frame.connect(_observe_continue)
	await click_named(current_scene, "ContinueButton")
	var ready: bool = await until(func() -> bool:
		return (is_instance_valid(current_scene) and current_scene.has_method("initial_presentation_is_ready")
			and current_scene.initial_presentation_is_ready()), "Continued run", CONTINUE_BUDGET)
	process_frame.disconnect(_observe_continue)
	if not ready: return
	scene = current_scene
	await frames(LAYOUT_FRAMES * 3)
	_emit("continued", _snapshot())
	await _still("continued")
	if MeetingCuts.has(_cut):
		await _check_meeting(int(before["dialogue_line"]))
	else:
		await _check_map(str(before["phase"]))

func _observe_continue() -> void:
	if not is_instance_valid(current_scene) or not current_scene.has_method("initial_presentation_is_ready"): return
	if current_scene._dialogue_active:
		_saw_resumed_dialogue = true
		if current_scene._dialogue_script.get("id") == MeetingID and not current_scene._dialogue_text_complete:
			_saw_resumed_typewriter = true
	var intro: Node = current_scene._start_room_map.get("_intro")
	_saw_resumed_intro = _saw_resumed_intro or is_instance_valid(intro)

func _check_meeting(saved_line: int) -> void:
	var current: Dictionary = _snapshot()
	var seen: bool = current["meeting_seen"]
	var resumed_line: int = current["dialogue_line"]
	var reopens_meeting: bool = current["dialogue"] == MeetingID and not seen and _saw_resumed_typewriter
	if _cut == "old-save":
		var old_ok: bool = reopens_meeting and not _saved.is_empty() and not _saved.has(PresentationKey) and resumed_line == 0
		print("FIM05 OLD_SAVE " + _outcome(old_ok))
		require(old_ok, "Baseline checkpoint resumes at the first page")
		return
	var saved_bookmark: bool = _saved.get(PresentationKey) == {"dialogue_id": MeetingID, "line_index": saved_line}
	var resume_ok: bool = reopens_meeting and saved_bookmark and resumed_line == saved_line and not scene._run_state.has(PresentationKey)
	print("FIM05 MEETING_RESUME saved_line=%d resumed_line=%d seen=%s %s" % [
		saved_line, resumed_line, str(seen), _outcome(resume_ok)])
	if not require(resume_ok, "Resume the saved page with the typewriter and the meeting still unseen"): return
	var line_count: int = (scene._dialogue_script["lines"] as Array).size()
	for index: int in range(resumed_line, line_count):
		if not await until(func() -> bool:
			return scene._dialogue_line_index == index and scene._dialogue_text_complete,
			"Reveal resumed meeting page %d" % (index + 1)): return
		if not require(not Store.load_data().get(Store.EMACIATED_FIRST_MEETING_SEEN_KEY), "Meeting remains unseen until the final page closes"): return
		await _click_dialogue()
	if not await until(func() -> bool: return scene._large_map_scrim.visible, "Meeting hands off to the map"): return
	seen = bool(Store.load_data().get(Store.EMACIATED_FIRST_MEETING_SEEN_KEY))
	var finished: bool = seen and not scene._dialogue_active and is_instance_valid(_intro()) and _intro().active
	print("FIM05 MEETING_FINISH seen=%s %s" % [str(seen), _outcome(finished)])
	require(finished, "Final-page dismissal marks the meeting seen and opens the normal intro")

func _check_map(expected_phase: String) -> void:
	var map_open: bool = scene._large_map_scrim.visible
	var dialogue_active: bool = scene._dialogue_active
	var intro_replayed: bool = _saw_resumed_intro or is_instance_valid(_intro())
	var choose_path: bool = _choose_path_live(expected_phase)
	var intro_sections: Array = scene._run_state.get("map_intro_sections", [])
	var restored: bool = (map_open and not _saw_resumed_dialogue and not dialogue_active and not intro_replayed and choose_path
		and _saved.get(PresentationKey) == {"map_open": true} and not scene._run_state.has(PresentationKey)
		and intro_sections.has(Graph.active_section(scene._run_state)))
	print("FIM05 MAP_RESUME at=%s map_open=%s intro_replayed=%s dialogue_active=%s choose_path=%s %s" % [
		_cut.trim_prefix("map-"), str(map_open), str(intro_replayed), str(dialogue_active), str(choose_path), _outcome(restored)])
	if not require(restored, "Continue restores the live map and its path choice"): return
	if _cut == "choose-path": return
	_key(KEY_M)
	if not await until(func() -> bool: return not scene._large_map_scrim.visible, "Map shortcut closes the resumed map"): return
	scene._refresh_ui()
	await frames(LAYOUT_FRAMES * 3)
	var dialogue_started: bool = scene._dialogue_active
	var hint: Control = scene._start_room_map.get("_hint")
	var closed: bool = not dialogue_started and not scene._large_map_scrim.visible and is_instance_valid(hint) and hint.is_visible_in_tree()
	print("FIM05 MAP_CLOSE dialogue_started=%s %s" % [str(dialogue_started), _outcome(closed)])
	if not require(closed, "Map dismissal leaves Waypoint narration done and exposes the path hint"): return
	await _still("map-closed")
	scene._speak_to_emaciated_man()
	require(scene._dialogue_active and scene._dialogue_script.get("id") == "room_0_0_emaciated_man",
		"Deliberate conversation remains available after closing the map")

func _choose_path_live(expected_phase: String) -> bool:
	var view: Control = scene._large_map_view
	var phase: String = scene._guided_tutorial_phase_id
	if phase != expected_phase or view.intro_input_locked(): return false
	if phase == Tutorial.PHASE_CHOOSE_PATH and not scene._contextual_combat_prompt.is_visible_in_tree(): return false
	for coord: Vector2i in view.selectable_room_global_rects(view.available_destinations()):
		if view.can_activate_room(coord): return true
	return false

func _outcome(passed: bool) -> String:
	return "PASS" if passed else "FAIL"
