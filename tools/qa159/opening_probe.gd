extends "res://tools/fim01/native_route.gd"
## Repeatable Waypoint, map, guided lesson, equipment and title Continue probes.

const Analytics = preload("res://scripts/analytics_store.gd")
const Recent = preload("res://scripts/recent_event_store.gd")
const Intro = preload("res://scripts/section_map_intro.gd")
const PROBE_SEED := 1 # An existing authored tutorial route and legal click sequence.
const SKIP_POINT := {"skip_start": 0.10, "skip_gate": 0.45, "skip_middle": 2.10, "skip_end": 3.95}
const CONTINUE_BUDGET := 1800
const LESSON_CUT := Tutorial.PHASE_CARD_PLAYS
const MAP_DEPARTURE_AT := 2.10
const TITLE_SAMPLE_AT := 0.9

var _case: String
var _journal: FileAccess
var _last_phase: String
var _seen_phases: Dictionary
var _streams: Dictionary
var _reward_button_point := Vector2.INF

func _run() -> void:
	Runtime.apply_from_environment()
	_output = OS.get_environment("QA159_OUTPUT")
	_case = OS.get_environment("QA159_OPENING_CASE")
	_dry_run = DisplayServer.get_name() == "headless"
	if not require(not _output.is_empty() and DirAccess.make_dir_recursive_absolute(_output) == OK, "Open isolated QA159 output"): return
	_journal = FileAccess.open(_output.path_join("opening.jsonl"), FileAccess.WRITE)
	Store.set_storage_path(_output.path_join("progression.json"))
	Store.set_run_storage_path(_output.path_join("run.save"))
	Settings.set_storage_path(_output.path_join("settings.json"))
	Analytics.set_storage_dir(_output.path_join("analytics"))
	Recent.set_storage_path(_output.path_join("recent_events.json"))
	root.mode = Window.MODE_WINDOWED
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.size = SIZE
	root.content_scale_size = SIZE
	root.set_meta("labyrinth_performance_probe_seed", PROBE_SEED)
	root.notify_mouse_entered()
	driver = RouteInput.new(self, false)
	_combat = RouteCombat.new(self)
	if _dry_run: process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	RenderingServer.frame_post_draw.connect(_observe_phase)
	RenderingServer.frame_post_draw.connect(_witness_rendered_commit)
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["reduced_motion"] = _case == "reduced"
	if not require(Settings.save_settings(settings), "Write isolated settings"): return
	if not require(change_scene_to_file("res://scenes/main_menu.tscn") == OK, "Load title"): return
	if not await until(func() -> bool: return _usable_named(current_scene, "StartButton"), "Title Start"): return
	await click_named(current_scene, "StartButton")
	if not await _await_run(): return
	if _case == "meeting_resume":
		if not await _meeting_to_line(): return
		await _quit_continue()
		_done()
		return
	if not await _read_dialogue("emaciated_first_meeting", 5, "dialogue"): return
	_emit("meeting_acknowledged", _snapshot())
	if not await _map_intro(): return
	if _case in ["map_resume", "reduced"] or SKIP_POINT.has(_case):
		_done()
		return
	if not await _enter_map_room(true): return
	if not await until(func() -> bool:
		return _usable_named(scene, "PreBattleStartButton") and scene.get("_pre_battle_entry_tween") == null, "Pre-battle ready"): return
	await click_named(scene, "PreBattleStartButton")
	if not await _guided_combat(): return
	await _combat.finish_fight()
	if not require(not failed and mode() == "reward", "Win guided encounter"): return
	if not await _phase(Tutorial.PHASE_CHOOSE_REWARD): return
	var reward_button: Control = scene.find_child("RewardRecoverButton", true, false)
	if driver.usable(reward_button): _reward_button_point = driver.point(reward_button)
	await _reward()
	if not await _equip(): return
	if _case != "guided":
		_done()
		return
	if not await _phase(Tutorial.PHASE_CHOOSE_PATH) or not await _enter_map_room(false): return
	if not await _phase(Tutorial.PHASE_COMPLETE): return
	await _continue()
	if not await until(func() -> bool: return Tutorial.is_completed(Store.load_data()), "Tutorial saved"): return
	scene._save_run_progress()
	_done()

func _meeting_to_line() -> bool:
	for index: int in range(3):
		if not await until(func() -> bool: return scene._dialogue_line_index == index and scene._dialogue_text_complete, "Meeting line %d" % index): return false
		await _still("dialogue-%d" % (index + 1))
		if index < 2: await driver.click(scene._dialogue_overlay.get_global_transform_with_canvas() * Vector2(16, 16))
	return true

func _map_intro() -> bool:
	if not await until(func() -> bool: return is_instance_valid(_intro()) and _intro().active, "Map introduction"): return false
	var intro: Variant = _intro()
	var initial: float = scene._large_map_view.scroll_offset()
	var min_scroll: float = initial
	var max_scroll: float = initial
	var shown: bool = false
	var boss_reached: bool = false
	var sent: bool = false
	while is_instance_valid(intro) and intro.active:
		await process_frame
		if not is_instance_valid(intro): break
		var scroll: float = scene._large_map_view.scroll_offset()
		min_scroll = minf(min_scroll, scroll)
		max_scroll = maxf(max_scroll, scroll)
		if intro.elapsed >= TITLE_SAMPLE_AT and not shown:
			shown = true
			var title: Label = intro.get("_title")
			_emit("section_title", {"text": title.text if is_instance_valid(title) else "", "elapsed": intro.elapsed})
			await _still("map-title")
		if not boss_reached and Intro.scroll_progress_at(intro.elapsed, _case == "reduced", false) == 1.0:
			boss_reached = true
			_emit("map_dragon", {"scroll": scroll, "elapsed": intro.elapsed})
			await _still("map-dragon")
		if _case == "map_resume" and intro.elapsed >= MAP_DEPARTURE_AT:
			await _quit_continue()
			return not failed
		if not sent and SKIP_POINT.has(_case) and intro.elapsed >= float(SKIP_POINT[_case]):
			sent = true
			_emit("map_press", {"elapsed": intro.elapsed, "scroll": scroll, "key": "space"})
			_key(KEY_SPACE)
			await frames(2)
			_emit("map_press_result", {"still_active": is_instance_valid(intro) and intro.active, "mode": mode()})
	await frames(LAYOUT_FRAMES)
	_emit("map_end", {"opening": initial, "min": min_scroll, "max": max_scroll,
		"return": scene._large_map_view.scroll_offset(), "intro_consumed": scene._run_state.get("map_intro_sections"),
		"boss_reached": boss_reached, "locked": scene._large_map_view.intro_input_locked()})
	await _still("map-return")
	return true

func _intro() -> Variant:
	return scene._start_room_map.get("_intro")

func _phase(id: String) -> bool:
	if not await super._phase(id): return false
	if _case == "lesson_resume" and id == LESSON_CUT:
		await _quit_continue()
		_done()
		return false
	return true

func _equip() -> bool:
	if not await until(func() -> bool: return is_instance_valid(scene._equip_prompt) and scene._equip_prompt.input_live(), "Live equipment panel"): return false
	var prompt: Control = scene._equip_prompt
	var compare: Dictionary = scene._equip_prompt_queue.peek(scene._run_state)
	var item: String = str(compare["equipment_id"])
	var slot: String = str(compare["slot"])
	_emit("equip_before", _item_state(item, slot))
	await _still("equip-prompt")
	var old_reward_click: bool = _reward_button_point.is_finite() and not prompt.equip_button.get_global_rect().has_point(_reward_button_point) and not prompt.keep_button.get_global_rect().has_point(_reward_button_point)
	if old_reward_click: await driver.click(_reward_button_point)
	_key(KEY_M)
	await frames(2)
	_emit("equip_background_input", {"old_reward_click": old_reward_click, "map_open": scene._large_map_scrim.visible,
		"current": _item_state(item, slot)})
	if _case == "equip_resume":
		# The panel owns Pause while open. Invoke the real Save & Quit operation
		# directly to exercise the durable checkpoint for this otherwise modal cut.
		await _quit_continue()
	elif _case == "equip_controller":
		await driver.joy(JOY_BUTTON_DPAD_RIGHT)
		_emit("equip_focus", {"keep": prompt.keep_button.has_focus(), "equip": prompt.equip_button.has_focus()})
		await driver.joy(JOY_BUTTON_A)
	elif _case == "equip_keyboard":
		_key(KEY_ESCAPE)
	else:
		var button: Button = prompt.equip_button if _case == "equip_pointer" else prompt.keep_button
		await driver.click(driver.point(button))
	if not await until(func() -> bool: return not is_instance_valid(scene._equip_prompt), "Equipment panel closes"): return false
	await frames(LAYOUT_FRAMES * 3)
	_emit("equip_after", _item_state(item, slot))
	return not failed

func _item_state(item: String, slot: String) -> Dictionary:
	var state: Dictionary = scene._run_state
	var disk: Dictionary = Store.load_saved_run()
	return {"item": item, "slot": slot, "pack_count": (state.get("equipment_inventory", []) as Array).count(item),
		"collection_count": (state.get("collected_equipment", []) as Array).count(item), "equipped": state.get("equipped_equipment", {}).get(slot),
		"disk_pack_count": (disk.get("equipment_inventory", []) as Array).count(item),
		"disk_equipped": disk.get("equipped_equipment", {}).get(slot),
		"panel": is_instance_valid(scene._equip_prompt), "reward": scene._relic_choice_overlay.visible,
		"room": str(state.get("current_room")), "mode": mode(), "phase": scene._guided_tutorial_phase_id}

func _quit_continue() -> void:
	_emit("before_quit", _snapshot())
	scene._on_save_and_quit_pressed()
	if not await until(func() -> bool: return _usable_named(current_scene, "ContinueButton"), "Title Continue", CONTINUE_BUDGET): return
	await click_named(current_scene, "ContinueButton")
	if not await until(func() -> bool:
		return (is_instance_valid(current_scene) and current_scene.has_method("initial_presentation_is_ready")
			and current_scene.initial_presentation_is_ready()), "Continued run", CONTINUE_BUDGET): return
	scene = current_scene
	await frames(LAYOUT_FRAMES * 3)
	_emit("continued", _snapshot())
	await _still("continued")

func _snapshot() -> Dictionary:
	return {"mode": mode(), "room": str(scene._run_state.get("current_room")), "section": Graph.active_section(scene._run_state),
		"dialogue": scene._dialogue_script.get("id") if scene._dialogue_active else "", "dialogue_line": scene._dialogue_line_index,
		"meeting_seen": Store.load_data().get(Store.EMACIATED_FIRST_MEETING_SEEN_KEY),
		"intro": is_instance_valid(_intro()) and _intro().active, "intro_seen": scene._run_state.get("map_intro_sections"),
		"map": scene._large_map_scrim.visible, "scroll": scene._large_map_view.scroll_offset(),
		"phase": scene._guided_tutorial_phase_id, "prompt": scene._contextual_combat_prompt.visible,
		"hand": scene._combat_state.get("deck", {}).get("hand", []), "equip": is_instance_valid(scene._equip_prompt)}

func _observe_phase() -> void:
	if not is_instance_valid(scene): return
	var phase: String = str(scene._guided_tutorial_phase_id) if scene._contextual_combat_prompt.visible else ""
	if phase != _last_phase:
		_last_phase = phase
		if not phase.is_empty():
			var definition: Dictionary = scene._contextual_combat_prompt.get("_definition")
			_seen_phases[phase] = str(definition.get("voice", ""))
			_emit("lesson", {"phase": phase, "line": _seen_phases[phase], "lesson": definition.get("lesson")})
	var current: Dictionary = {}
	_collect_audio(scene, current)
	for id: int in current:
		if _streams.get(id) != current[id]:
			_emit("audio_started", {"phase": phase, "stream": current[id]})
	for id: int in _streams:
		if _streams[id] != current.get(id):
			_emit("audio_ended", {"phase": phase, "stream": _streams[id]})
	_streams = current

func _collect_audio(node: Node, result: Dictionary) -> void:
	if (node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D) and node.playing and node.stream != null:
		result[node.get_instance_id()] = {"path": node.stream.resource_path, "identity": node.stream.get_instance_id(),
			"bus": node.bus, "node": str(node.get_path()), "length_s": node.stream.get_length()}
	for child: Node in node.get_children(): _collect_audio(child, result)

func _key(code: Key, pressed: bool = true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	root.push_input(event)
	if pressed:
		event.pressed = false
		root.push_input(event)

func require_click_target(condition: bool, target: Control, detail: String) -> bool:
	if not condition:
		var point: Variant = driver.point(target) if is_instance_valid(target) else null
		driver.diagnostics.remember(point, target, detail)
	return require(condition, detail)

func _emit(event: String, data: Dictionary) -> void:
	var row: Dictionary = {"event": event, "case": _case, "seed": PROBE_SEED, "frame": _frame_number(), "data": data}
	_journal.store_line(JSON.stringify(row))
	_journal.flush()

func _done() -> void:
	if failed: return
	Store.flush_pending_run_saves()
	Analytics.flush_pending_events(true)
	_emit("done", {"phases": _seen_phases, "snapshot": _snapshot()})
	print("QA159 OPENING COMPLETE case=%s phases=%d" % [_case, _seen_phases.size()])
	_combat = null
	quit()
