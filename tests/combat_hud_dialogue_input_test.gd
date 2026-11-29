extends "res://tests/combat_hud_badges_test.gd"

const DialogueEngine = preload("res://scripts/dialogue_engine.gd")
const FIRST_MEETING_ID: String = "emaciated_first_meeting"
const RETURNING_DIALOGUE_ID: String = "room_0_0_emaciated_man"

func _run() -> void:
	Settings.set_storage_path("user://combat_hud_dialogue_input_settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["dialogue_speed"] = Settings.DIALOGUE_STANDARD
	Settings.save_settings(settings)
	Settings.apply_settings(settings, root, false)
	Store.set_storage_path("user://combat_hud_dialogue_input_profile.json")
	Store.set_run_storage_path("user://combat_hud_dialogue_input_run.save")
	Store.clear_saved_run()
	var profile: Dictionary = Store.default_data()
	profile[Tutorial.PROGRESSION_KEY] = {"version": Tutorial.VERSION, "status": "dismissed", "completed_steps": []}
	Store.save_data(profile)
	_viewport = SubViewport.new()
	_viewport.size = SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	var instance: Node = load("res://scenes/run_scene.tscn").instantiate()
	_viewport.add_child(instance)
	await _settle()
	var router: Node = root.get_node("InputRouter")
	router.call("set_forced_state_for_test", "pointer", "xbox")
	var engine := Run.new()
	var state: Dictionary = engine.create_new_run(123, profile)
	state["relics"] = ["iron_lung"]
	await _load(instance, state)
	instance.call("_close_large_map")
	await _settle()
	var relic := instance.call("_relic_frame_for_id", "iron_lung") as Control
	_expect(relic is PanelContainer and not relic is BaseButton, "Fixture must use a live tooltip relic frame")
	if relic == null:
		_finish()
		return
	await _assert_dialogue_input(instance, relic, router)
	await _assert_first_meeting(instance, profile)
	router.call("clear_forced_state_for_test")
	instance.queue_free()
	await process_frame
	_viewport.queue_free()
	await process_frame
	_finish()

func _assert_first_meeting(instance: Node, profile: Dictionary) -> void:
	var key: String = Store.EMACIATED_FIRST_MEETING_SEEN_KEY
	_expect(Store.load_data().get(key) == false, "Fresh profile has not met the Emaciated Man")
	var npc_room := {"coord": Vector2i.ZERO, "npcs": [{"id": "emaciated_man"}]}
	var engine := DialogueEngine.new()
	var older_profile := profile.duplicate(true)
	older_profile.erase(key)
	var older_dialogue: Dictionary
	for counter: int in [0, 3]:
		older_profile["run_counter"] = counter
		var disk := FileAccess.open("user://combat_hud_dialogue_input_profile.json", FileAccess.WRITE)
		_expect(disk != null, "Open legacy save fixture")
		if disk == null: return
		disk.store_string(JSON.stringify(older_profile))
		disk.close()
		var migrated := Store.load_data()
		_expect(migrated.get(key) == (counter > 0), "Migrate missing first-meeting key for run_counter=%d" % counter)
		older_dialogue = engine.build_room_dialogue(npc_room, {}, migrated)
		_expect(older_dialogue.get("id") == (FIRST_MEETING_ID if counter == 0 else RETURNING_DIALOGUE_ID), "Select dialogue from migrated profile")

	# A new descent has already incremented its counter while the explicit
	# unread flag remains false.
	profile = Store.prepare_for_new_run(profile)
	_expect(Store.save_data(profile), "Write first descent profile")
	instance.set("_progression", profile)
	var first := engine.build_room_dialogue(npc_room, {}, Store.load_data())
	_expect(first.get("id") == FIRST_MEETING_ID, "New descent hears the first meeting")
	instance.call("_start_dialogue", first)
	await _key(KEY_SPACE)
	instance.call("_close_dialogue")
	_expect(Store.load_data().get(key) == false, "Closing after the first line leaves the first meeting unread")
	var retry := engine.build_room_dialogue(npc_room, {}, Store.load_data())
	_expect(retry.get("id") == FIRST_MEETING_ID, "Interrupted first meeting can play again")
	instance.call("_start_dialogue", retry)
	for index: int in range((first.get("lines", []) as Array).size() - 1):
		instance.call("_show_dialogue_line", index + 1)
	_expect(not bool(instance.get("_dialogue_text_complete")), "Final line starts unrevealed")
	instance.call("_close_dialogue")
	_expect(Store.load_data().get(key) == false, "Closing during the final line leaves the first meeting unread")
	instance.call("_start_dialogue", retry)
	instance.call("_show_dialogue_line", (first.get("lines", []) as Array).size() - 1)
	await _key(KEY_SPACE)
	_expect(bool(instance.get("_dialogue_text_complete")), "Input reveals the full final line")
	await _key(KEY_SPACE)
	_expect(not bool(instance.get("_dialogue_active")), "Input closes the fully read dialogue")
	_expect(Store.load_data().get(key) == true, "Read first meeting persists across save/load")
	_expect(instance.get("_run_state").get("progression", {}).get(key) == true, "Checkpoint progression sees the acknowledgement")
	var later := engine.build_room_dialogue(npc_room, {}, Store.prepare_for_new_run(Store.load_data()))
	_expect(later.get("id") == RETURNING_DIALOGUE_ID, "Later descent hears the returning dialogue")
	if not _failed:
		print("FIM01 DIALOGUE first_run=%s later_run=%s old_profile_run_counter3=%s PASS" % [first["id"], later["id"], older_dialogue["id"]])

func _finish() -> void:
	print("COMBAT HUD DIALOGUE INPUT TEST: %s" % ("FAIL" if _failed else "PASS"))
	quit(1 if _failed else 0)
