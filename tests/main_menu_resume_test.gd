extends SceneTree

const Graph = preload("res://scripts/section_map_graph.gd")
const HeirloomFixture = preload("res://tests/helpers/heirloom_fixture.gd")
const OpeningBoonFixture = preload("res://tests/helpers/opening_boon_fixture.gd")
const TerminalCrash = preload("res://tests/helpers/terminal_crash_fixture.gd")
const ParallelRuntime = preload("res://scripts/parallel_runtime.gd")
const NpcLineMemory = preload("res://scripts/npc_line_memory.gd")
const ProgressionStore = preload("res://scripts/progression_store.gd")
const RunScene = preload("res://scripts/run_scene.gd")
const RunEngine = preload("res://scripts/run_engine.gd")
const AssetLoader = preload("res://scripts/asset_loader.gd")
const GraftwrightSuite = preload("res://tests/suites/graftwright_suite.gd")
const CombatEngine = preload("res://scripts/combat_engine.gd")
const DragonBossInspection = preload("res://tools/dragon_boss_inspection.gd")
const Settings = preload("res://scripts/settings_store.gd")
const SkillTree = preload("res://scripts/skill_tree_library.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const OpeningBoon = preload("res://scripts/opening_boon_rules.gd")

const SECTION_LENGTH_SEED: int = 83
const PROGRESSION_PATH: String = "user://main_menu_resume_test_progression.json"
const RUN_PATH: String = "user://main_menu_resume_test_run.save"
const SETTINGS_PATH: String = "user://main_menu_resume_test_settings.json"
const FINISHED_RUN_ID: String = "run_fixture_finished"
const OTHER_RUN_ID: String = "run_fixture_other"
const REPLACED_RUN_ID: String = "run_fixture_replacement"

const RECOVERY_ROOM := Vector2i(4, 0)
const DEFEATED_RUN := 2
const LEGACY_SKILL_SEED: int = 81
const LEGACY_HELD_EMBERS: int = 80
const LEGACY_BANKED_EMBERS: int = 20
const LEGACY_MOLTSHARDS: int = 3
const LEGACY_NOTICE: String = ProgressionStore.SKILL_MIGRATION_NOTICE_KEY
const LEGACY_RESUME_TIMEOUT_MSEC: int = 30000
const EVENT_DISMISS_TIMEOUT_MSEC: int = 3000
const LEGACY_HEARTH := Vector2i(0, 2)

class BootHost extends RunScene:
	func _ready() -> void: pass
	func _load_run_state(state: Dictionary) -> void: _run_state = state
	func _analytics_log_run_resumed() -> void: pass

var _failures: Array[String] = []

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	var args := OS.get_cmdline_user_args()
	if args.has("--terminal-crash") or args.has("--terminal-relaunch"):
		await _terminal_crash_phase(args)
		return
	ProgressionStore.set_storage_path(PROGRESSION_PATH)
	ProgressionStore.set_run_storage_path(RUN_PATH)
	Settings.set_storage_path(SETTINGS_PATH)
	_cleanup_storage()
	if args.has("--section-lengths-only"):
		await _test_descent_length_continue()
	else:
		_test_profile_patch_requires_existing_profile()
		await _test_tutorial_receipt_preserves_newer_profile()
		await _test_notice_waits_for_boon_and_departure()
		await _test_departing_room_does_not_paint_notice()
		await _test_failed_warning_retains_checkpoint_receipt()
		await _test_failed_notice_retries_without_refunding(false)
		await _test_failed_notice_retries_without_refunding(true)
		if not args.has("--skl01-round3-only"):
			await _run_resume_matrix()
	_cleanup_storage()
	await process_frame
	await process_frame
	var steam_service: Node = root.get_node_or_null("SteamService")
	if steam_service != null:
		root.remove_child(steam_service)
		steam_service.free()
	AssetLoader._audio_cache.clear()
	if _failures.is_empty():
		print("TEST RESULT: PASS — main menu resume safety")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("TEST RESULT: FAIL — %d main menu resume safety failure(s)" % _failures.size())
	quit(1)

func _run_resume_matrix() -> void:
	await _test_descent_length_continue()
	await _test_legacy_skill_continue()
	await _test_continue_records_umbra_without_banking()
	await _test_notice_preserves_failed_progression_repair()
	await _test_event_defers_skill_notice_until_visible()
	await _test_valid_save_summary_and_replacement_gate()
	await _test_graftwright_saves_resume()
	await _test_npc_memory_roundtrip()
	await _test_dragon_reward_save_resumes()
	await _test_no_save_hides_summary()
	await _test_corrupt_save_is_hidden_and_recoverable()
	await _test_completed_checkpoint_selection()
	_test_backup_resume_rotation()
	_test_interrupted_new_descent_marker()
	_test_interrupted_descent_then_defeat()
	_test_terminal_withdrawal_without_profile()

func _test_descent_length_continue() -> void:
	var engine := RunEngine.new()
	for revision: int in [8, 9]:
		_cleanup_storage()
		var profile: Dictionary = ProgressionStore.default_data()
		var graph: Dictionary = {"seed": SECTION_LENGTH_SEED, "section_map_layout_revision": revision}
		Graph.initialize(graph)
		var state: Dictionary = engine.create_new_run(SECTION_LENGTH_SEED, profile, true, -1, graph)
		var section_count: int = 6 if revision == 8 else 4
		var section_index: int = 4 if revision == 8 else 3
		var current: Vector2i = Graph.section(state, section_index)["entry"]
		state["current_room"] = current
		Graph.refresh_knowledge(state)
		state["current_room_layout"] = engine._display_layout_for_room(SECTION_LENGTH_SEED, Graph.room(state, current), Vector2i.ZERO)
		_assert(ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(state), "Descent length fixture saves")
		var scene: Node = await _continue_through_cover()
		if scene == null: continue
		var loaded: Dictionary = scene.get("_run_state")
		_assert(loaded["section_map_layout_revision"] == revision and loaded["map_sections"].size() == section_count, "Continue keeps the saved revision and section count")
		_assert(loaded["current_room"] == current and loaded["map_sections"] == state["map_sections"], "Continue keeps the saved room and section metadata")
		_assert(Graph.section(loaded, section_count - 1)["boss_id"] == "noctyrax", "Continue preserves the saved final dragon")
		print("DESCENT CONTINUE: revision=%d sections=%d section=%d" % [loaded["section_map_layout_revision"], loaded["map_sections"].size(), Graph.active_section(loaded) + 1])
		await _save_and_quit_through_menu(scene)
	_cleanup_storage()

func _test_profile_patch_requires_existing_profile() -> void:
	var marker: String = ProgressionStore.UMBRA_WARNING_AVAILABLE_RUN_KEY
	_assert(not ProgressionStore.save_profile_fields({marker: 1}) and not FileAccess.file_exists(PROGRESSION_PATH), "Missing profile and backup reject a patch without creating a profile")
	_cleanup_storage()
	const TORN_PROFILE := "{\"embers\":20,"
	_write_profile_fixture(PROGRESSION_PATH, TORN_PROFILE)
	_assert(not ProgressionStore.save_profile_fields({marker: 1}) and FileAccess.get_file_as_string(PROGRESSION_PATH) == TORN_PROFILE, "Incomplete JSON and no readable backup reject a patch without changing bytes")
	var backup: Dictionary = ProgressionStore.set_embers(OpeningBoonFixture.unlocked_profile(), LEGACY_BANKED_EMBERS)
	backup["level"] = 3
	backup["skill_ranks"] = {"reavers_edge": 2}
	backup["unrelated_fixture_field"] = "retain"
	_write_profile_fixture(PROGRESSION_PATH + ".backup", JSON.stringify(backup))
	_assert(ProgressionStore.save_profile_fields({marker: 1}), "A readable backup allows the profile patch to recover")
	var patched: Dictionary = ProgressionStore.load_data()
	_assert(patched["embers"] == LEGACY_BANKED_EMBERS and patched["skill_ranks"] == backup["skill_ranks"] and patched["unrelated_fixture_field"] == "retain" and patched[marker] == 1, "Backup patch retains bank, ranks and unrelated fields")
	print("ROUND3 PROFILE PATCH: missing, incomplete JSON, readable backup")
	_cleanup_storage()

func _test_tutorial_receipt_preserves_newer_profile() -> void:
	var profile: Dictionary = ProgressionStore.set_embers(OpeningBoonFixture.unlocked_profile(), LEGACY_BANKED_EMBERS)
	profile["level"] = 2
	var engine := RunEngine.new()
	var run: Dictionary = engine.set_held_embers(_valid_combat_run(profile), LEGACY_HELD_EMBERS)
	_assert(ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(run), "Tutorial receipt fixture saves")
	var scene: Node = await _continue_through_cover()
	if scene != null:
		var newer: Dictionary = ProgressionStore.load_data()
		newer["level"] = 3
		newer["skill_ranks"] = {"reavers_edge": 2}
		newer["progression_revision"] += 10
		_assert(ProgressionStore.save_data(newer), "A newer disk profile arrives after Continue")
		scene.set("_guided_tutorial_phase_id", Tutorial.PHASE_UMBRA)
		scene.call("_guided_tutorial_complete_milestone", Tutorial.MILESTONE_UMBRA)
		var disk: Dictionary = ProgressionStore.load_data()
		_assert(Tutorial.has_completed(disk, Tutorial.MILESTONE_UMBRA) and disk["level"] == 3 and disk["skill_ranks"] == newer["skill_ranks"] and disk["progression_revision"] == newer["progression_revision"] + 1 and disk["embers"] == LEGACY_BANKED_EMBERS, "Umbra tutorial patches only its receipt onto the newer disk profile")
		_assert(scene.get("_progression")["progression_revision"] == profile["progression_revision"], "The older room does not adopt the newer disk revision")
		print("ROUND3 TUTORIAL RECEIPT: bank=%d level=%d ranks=%s revision=%d" % [disk["embers"], disk["level"], disk["skill_ranks"], disk["progression_revision"]])
		await _save_and_quit_through_menu(scene)
	_cleanup_storage()

func _test_notice_waits_for_boon_and_departure() -> void:
	_save_legacy_migration_checkpoint(true)
	var text: String = SkillTree.notice("migration_refund")
	var scene: Node = await _continue_through_cover(func() -> void:
		var destination: Node = current_scene.get("destination")
		destination.get("_opening_boon_flow").show_offers(destination)
	)
	if scene == null:
		_cleanup_storage()
		return
	await process_frame
	_assert(scene.get("_opening_boon_flow").overlay.is_visible_in_tree(), "Opening Boon is really visible")
	_assert(not _migration_notice_visible(scene, text) and ProgressionStore.load_data().has(LEGACY_NOTICE), "Opening Boon holds the migration notice and the disk ticket")
	_assert_refund_state(true, "Covered Continue")
	scene.get("_opening_boon_flow").close(scene)
	await _save_and_quit_through_menu(scene)
	_assert_refund_state(true, "Save and Quit without a visible migration notice")
	scene = await _continue_through_cover()
	if scene != null:
		await _open_skills_for_migration_notice(scene)
		_assert(_migration_notice_visible(scene, text), "The first Skills visit after Continue paints the still-pending notice")
		_assert_refund_state(true, "Skills while the notice is visible")
		scene.call("_close_card_upgrade_overlay")
		_assert_refund_state(false, "Close after the notice paints")
		await _save_and_quit_through_menu(scene)
		_assert_refund_state(false, "Save and Quit after the notice paints")
		var checkpoint: Dictionary = ProgressionStore.load_saved_run()
		checkpoint["progression"][LEGACY_NOTICE] = true
		_write_raw_checkpoint(checkpoint)
		scene = await _continue_through_cover()
		if scene != null:
			await _open_skills_for_migration_notice(scene)
			_assert(not _migration_notice_visible(scene, text), "Acknowledged ticket stays cleared on a third Continue")
			scene.call("_close_card_upgrade_overlay")
			_assert_refund_state(false, "Third Continue", false)
			await _save_and_quit_through_menu(scene)
			_assert_refund_state(false, "Save and Quit with a previously acknowledged legacy checkpoint")
	print("ROUND3 NOTICE PAINT: Opening Boon, departure, painted Continue, second departure")
	_cleanup_storage()

func _test_departing_room_does_not_paint_notice() -> void:
	_save_legacy_migration_checkpoint(false)
	var scene: Node = await _continue_through_cover(func() -> void:
		current_scene.get("destination").call("_open_menu_overlay")
	)
	if scene != null:
		var text: String = SkillTree.notice("migration_refund")
		_assert(not _migration_notice_visible(scene, text) and ProgressionStore.load_data().has(LEGACY_NOTICE), "A real run menu holds the pending notice before departure")
		await _save_and_quit_through_menu(scene, text)
		_assert_refund_state(true, "Save and Quit while the menu holds a pending notice")
	print("ROUND3 DEPARTURE: cover closed without painting the migration notice")
	_cleanup_storage()

func _test_failed_warning_retains_checkpoint_receipt() -> void:
	var profile: Dictionary = ProgressionStore.set_embers(OpeningBoonFixture.unlocked_profile(), LEGACY_BANKED_EMBERS)
	profile["run_counter"] = 2
	profile[ProgressionStore.UMBRA_WARNING_AVAILABLE_RUN_KEY] = 1
	var engine := RunEngine.new()
	var run: Dictionary = engine.set_held_embers(engine.create_new_run(LEGACY_SKILL_SEED, profile, false), LEGACY_HELD_EMBERS)
	# State after the warning dialogue completed and its checkpoint saved,
	# while the disk profile itself was still unwritable.
	run["progression"] = ProgressionStore.mark_umbra_warning_seen(run["progression"])
	_assert(ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(run), "Failed warning receipt recovery fixture saves")
	var scene: Node = await _continue_through_cover()
	if scene != null:
		_assert(scene.get("_progression")[ProgressionStore.UMBRA_WARNING_SEEN_KEY], "Continue retains a completed warning receipt from its checkpoint after a failed profile write")
		await _save_and_quit_through_menu(scene)
		_assert(ProgressionStore.load_data()[ProgressionStore.UMBRA_WARNING_SEEN_KEY], "Save and Quit retains the completed warning receipt")
	print("ROUND3 WARNING RECEIPT: completed checkpoint survives the stale profile")
	_cleanup_storage()

func _test_failed_notice_retries_without_refunding(retry_on_departure: bool) -> void:
	_save_legacy_migration_checkpoint(false)
	var temp_path: String = ProjectSettings.globalize_path(PROGRESSION_PATH + ".tmp")
	var scene: Node = await _continue_through_cover(func() -> void:
		_assert(DirAccess.make_dir_absolute(temp_path) == OK, "Block the acknowledgement after Continue installs the migration")
	)
	if scene != null:
		await _open_skills_for_migration_notice(scene)
		_assert(_migration_notice_visible(scene, SkillTree.notice("migration_refund")), "The pending notice paints in Skills before acknowledgement")
		scene.call("_close_card_upgrade_overlay")
		_assert_refund_state(true, "Failed acknowledgement")
		_assert(DirAccess.remove_absolute(temp_path) == OK, "The profile temp path is writable again")
		if not retry_on_departure:
			scene.set("_guided_tutorial_phase_id", Tutorial.PHASE_UMBRA)
			scene.call("_guided_tutorial_complete_milestone", Tutorial.MILESTONE_UMBRA)
			_assert_refund_state(false, "Next successful profile patch retries acknowledgement")
		await _save_and_quit_through_menu(scene)
		_assert_refund_state(false, "Save and Quit retries or retains the cleared ticket")
		scene = await _continue_through_cover()
		if scene != null:
			await _open_skills_for_migration_notice(scene)
			_assert(not _migration_notice_visible(scene, SkillTree.notice("migration_refund")), "Retry prevents the notice from repeating in Skills")
			scene.call("_close_card_upgrade_overlay")
			_assert_refund_state(false, "Continue after acknowledgement retry")
			await _save_and_quit_through_menu(scene)
	if DirAccess.dir_exists_absolute(temp_path): DirAccess.remove_absolute(temp_path)
	print("ROUND3 NOTICE RETRY: next_write=%s free_points=1 moltshards=3 disk_only=true" % ["save_and_quit" if retry_on_departure else "tutorial_receipt"])
	_cleanup_storage()

func _save_legacy_migration_checkpoint(with_boon: bool) -> void:
	var profile: Dictionary = _write_old_skill_profile()
	var engine := RunEngine.new()
	var run: Dictionary = engine.create_new_run(LEGACY_SKILL_SEED, profile, false)
	run = engine.set_held_embers(run, LEGACY_HELD_EMBERS)
	if with_boon: run = OpeningBoon.offer(run)
	# Simulate a legacy checkpoint or an earlier skl-01 checkpoint, bypassing
	# current checkpoint serialization so stale tickets really reach Continue.
	run["progression"][LEGACY_NOTICE] = true
	run["progression"].erase("skill_ranks")
	run["progression"]["skill_ids"] = ["quick_wits"]
	run["progression"]["progression_revision"] -= 1
	_write_raw_checkpoint(run)

func _write_raw_checkpoint(run: Dictionary) -> void:
	var file := FileAccess.open(RUN_PATH, FileAccess.WRITE)
	file.store_var(run)
	file.close()

func _assert_refund_state(ticket_expected: bool, boundary: String, inspect_serialized: bool = true) -> void:
	var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(PROGRESSION_PATH))
	var disk: Dictionary = ProgressionStore.load_data()
	_assert(source is Dictionary and source.has("skill_ranks") and not source.has("skill_ids"), "%s keeps the refund committed on disk" % boundary)
	_assert(ProgressionStore.unspent_skill_points(disk) == 1 and disk["skill_ranks"].is_empty() and disk["moltshards"] == LEGACY_MOLTSHARDS and disk["embers"] == LEGACY_BANKED_EMBERS, "%s preserves one free point, three Moltshards and 20 banked Embers" % boundary)
	_assert(disk.has(LEGACY_NOTICE) == ticket_expected, "%s leaves the expected ticket on disk" % boundary)
	if inspect_serialized:
		var file := FileAccess.open(RUN_PATH, FileAccess.READ)
		var checkpoint: Dictionary = file.get_var() if file != null else {}
		if file != null: file.close()
		_assert(not checkpoint.is_empty() and not (checkpoint.get("progression", {}) as Dictionary).has(LEGACY_NOTICE), "%s checkpoint has no migration ticket" % boundary)
	_assert(not ProgressionStore.load_saved_run().get("progression", {}).has(LEGACY_NOTICE), "%s loaded checkpoint has no migration ticket" % boundary)
	if is_instance_valid(current_scene) and current_scene.has_method("initial_presentation_revealed"):
		var active: Dictionary = current_scene.get("_progression")
		_assert(not active.has(LEGACY_NOTICE), "%s live progression has no migration ticket" % boundary)

func _save_and_quit_through_menu(scene: Node, blocked_notice: String = "") -> void:
	scene.call("_open_menu_overlay")
	var button: Button = null
	for candidate: Node in (scene.get("_menu_dialog") as Control).find_children("*", "Button", true, false):
		if candidate.text == "Save and Quit": button = candidate
	_assert(button != null and button.is_visible_in_tree() and not button.disabled, "Save and Quit is available through the real run menu")
	if button == null: return
	button.pressed.emit()
	if not blocked_notice.is_empty():
		_assert(not _migration_notice_visible(scene, blocked_notice), "Closing the menu for departure cannot paint a pending migration notice")
	var deadline: int = Time.get_ticks_msec() + LEGACY_RESUME_TIMEOUT_MSEC
	while (current_scene == null or not current_scene.has_method("_prepare_new_game")) and Time.get_ticks_msec() < deadline:
		await process_frame
	_assert(not is_instance_valid(scene) and current_scene != null and current_scene.has_method("_prepare_new_game"), "Save and Quit returns to the production title")
	# Let the title's deferred Grimoire warmup finish before reuse or cleanup.
	for frame: int in 3: await process_frame

func _write_profile_fixture(path: String, contents: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(contents)
	file.close()

func _test_legacy_skill_continue() -> void:
	var engine := RunEngine.new()
	var profile: Dictionary = OpeningBoonFixture.unlocked_profile()
	profile["level"] = 2
	profile["embers"] = LEGACY_BANKED_EMBERS
	var run: Dictionary = engine.set_held_embers(engine.create_new_run(LEGACY_SKILL_SEED, profile, false), LEGACY_HELD_EMBERS)
	profile.erase("skill_ranks")
	profile["progression_schema"] = 7
	profile["skill_ids"] = ["quick_wits"]
	run["progression"] = profile.duplicate(true)
	run["progression"]["embers"] = LEGACY_HELD_EMBERS
	var room: Dictionary = engine.room_metadata(run, LEGACY_HEARTH)
	room["revealed"] = true
	room["visited"] = true
	room["cleared"] = true
	run["rooms"]["0,2"] = room
	run["current_room"] = LEGACY_HEARTH
	run["current_room_layout"] = engine._display_layout_for_room(LEGACY_SKILL_SEED, room, Vector2i(1, 0))
	run["mode"] = "campfire"
	var file := FileAccess.open(PROGRESSION_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(profile))
	file.close()
	_assert(ProgressionStore.save_run_state(run), "Legacy campfire checkpoint saves")
	var settings: Dictionary = Settings.load_settings()
	var original_settings: Dictionary = settings.duplicate(true)
	settings["reduced_motion"] = true
	Settings.save_settings(settings)
	var acknowledged: Dictionary = {}
	var text: String = SkillTree.notice("migration_refund")
	for attempt: int in 2:
		var menu: Node = await _instantiate_menu()
		_assert(not menu.continue_button.disabled, "Legacy campfire stays resumable")
		menu.continue_button.pressed.emit()
		var transition: Node = current_scene
		if transition == null or transition == menu or not transition.has_signal("phase_changed"):
			_assert(false, "Continue must start the production loading cover")
			menu.queue_free()
			break
		var proof: Dictionary = {"covered": false, "finished": false}
		transition.phase_changed.connect(func(phase: StringName) -> void:
			if phase != &"revealing": return
			var destination: Node = transition.get("destination")
			var covered_profile: Dictionary = ProgressionStore.load_data()
			proof["covered"] = not _migration_notice_visible(destination, text) and covered_profile["embers"] == LEGACY_BANKED_EMBERS and bool(covered_profile.get(ProgressionStore.SKILL_MIGRATION_NOTICE_KEY, false)) == (attempt == 0)
		)
		transition.finished.connect(func(_destination: Node) -> void: proof["finished"] = true)
		var deadline: int = Time.get_ticks_msec() + LEGACY_RESUME_TIMEOUT_MSEC
		while not proof["finished"] and is_instance_valid(transition) and Time.get_ticks_msec() < deadline:
			await process_frame
		_assert(proof["covered"] and proof["finished"], "Migration notice stays pending behind the Continue cover")
		if not proof["finished"]: break
		var scene: Node = current_scene
		await process_frame
		await _open_skills_for_migration_notice(scene)
		_assert(_migration_notice_visible(scene, text) == (attempt == 0), "The migration notice is available only on the first Skills visit")
		scene.call("_close_card_upgrade_overlay")
		var disk: Dictionary = ProgressionStore.load_data()
		var resumed: Dictionary = scene.get("_run_state")
		print("SKILL CONTINUE attempt=%d mode=%s held=%d banked=%d notice=%s" % [attempt + 1, resumed["mode"], engine.held_embers(resumed), disk["embers"], _migration_notice_visible(scene, text)])
		_assert(resumed["mode"] == "campfire" and engine.held_embers(resumed) == LEGACY_HELD_EMBERS and disk["embers"] == LEGACY_BANKED_EMBERS, "Continue keeps campfire mode, 80 held and 20 banked")
		_assert(ProgressionStore.unspent_skill_points(disk) == 1 and not disk.has(ProgressionStore.SKILL_MIGRATION_NOTICE_KEY), "Legacy skill refunds once and the profile acknowledges the notice")
		if attempt == 0:
			acknowledged = disk
		else:
			_assert(disk == acknowledged and not _migration_notice_visible(scene, text), "Second Continue leaves the whole profile unchanged without repeating the notice")
		scene.queue_free()
		await process_frame
	Settings.save_settings(original_settings)
	_cleanup_storage()

func _open_skills_for_migration_notice(scene: Node) -> void:
	scene.call("_close_dialogue")
	scene.call("_open_character_overlay", "skills")
	await process_frame
	await process_frame

func _migration_notice_visible(scene: Node, text: String) -> bool:
	var view: SkillTreeView = scene.get("_skill_tree_view")
	if not is_instance_valid(view) or not view.plate.migration_notice.is_visible_in_tree(): return false
	var notice := view.plate.migration_notice.find_child("*", true, false)
	for part: Node in notice.get_children():
		if part is RichTextLabel and part.get_parsed_text() == text: return true
	return false

func _test_continue_records_umbra_without_banking() -> void:
	var profile: Dictionary = ProgressionStore.set_embers(OpeningBoonFixture.unlocked_profile(), LEGACY_BANKED_EMBERS)
	var engine := RunEngine.new()
	var run: Dictionary = engine.set_held_embers(_valid_combat_run(profile), LEGACY_HELD_EMBERS)
	run["combat_state"]["umbra"]["stage"] = CombatEngine.UMBRA_STAGE_FRINGE
	var marker: String = ProgressionStore.UMBRA_WARNING_AVAILABLE_RUN_KEY
	_assert(not int(profile[marker]) and ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(run), "First Umbra checkpoint saves with no warning recorded")
	for attempt: int in 2:
		var scene: Node = await _continue_through_cover()
		if scene == null: break
		var disk: Dictionary = ProgressionStore.load_data()
		var resumed: Dictionary = scene.get("_run_state")
		print("CONTINUE UMBRA attempt=%d held=%d banked=%d warning_run=%d" % [attempt + 1, engine.held_embers(resumed), disk["embers"], disk[marker]])
		_assert(disk["embers"] == LEGACY_BANKED_EMBERS and engine.held_embers(resumed) == LEGACY_HELD_EMBERS and int(disk[marker]) == maxi(1, int(run["run_index"]) + 1), "First Umbra warning records once without banking held Embers")
		await _free_continued_scene(scene)
	_cleanup_storage()

func _test_notice_preserves_failed_progression_repair() -> void:
	var profile: Dictionary = _write_old_skill_profile()
	var newer: Dictionary = profile.duplicate(true)
	newer["level"] = 3
	newer["skill_ranks"] = {"reavers_edge": 2}
	newer["progression_revision"] = int(profile["progression_revision"]) + 1
	var run: Dictionary = RunEngine.new().set_held_embers(_valid_combat_run(newer), LEGACY_HELD_EMBERS)
	_assert(ProgressionStore.save_run_state(run), "A newer embedded skill build saves")
	var temp_path: String = ProjectSettings.globalize_path(PROGRESSION_PATH + ".tmp")
	_assert(DirAccess.make_dir_absolute(temp_path) == OK, "A directory blocks the first profile repair")
	var scene: Node = await _continue_through_cover(func() -> void:
		_assert(ProgressionStore.load_data()["level"] == profile["level"], "Profile repair failed transiently before reveal")
		_assert(DirAccess.remove_absolute(temp_path) == OK, "The profile is writable again before the notice appears")
	)
	if scene != null:
		await _open_skills_for_migration_notice(scene)
		scene.call("_close_card_upgrade_overlay")
		var disk: Dictionary = ProgressionStore.load_data()
		var active: Dictionary = scene.get("_progression")
		_assert(disk["progression_revision"] == profile["progression_revision"] and active["progression_revision"] == newer["progression_revision"], "Notice acknowledgement does not change either progression revision")
		_assert(disk["level"] == profile["level"] and not disk.has(ProgressionStore.SKILL_MIGRATION_NOTICE_KEY), "The notice acknowledges only its disk ticket")
		await _free_continued_scene(scene)
		var resumed: Node = await _continue_through_cover()
		if resumed != null:
			disk = ProgressionStore.load_data()
			_assert(disk["level"] == 3 and disk["skill_ranks"] == newer["skill_ranks"] and disk["embers"] == LEGACY_BANKED_EMBERS, "The second Continue repairs the newer build and preserves the bank")
			_assert(not disk.has(ProgressionStore.SKILL_MIGRATION_NOTICE_KEY) and not _migration_notice_visible(resumed, SkillTree.notice("migration_refund")), "Repair cannot revive an acknowledged notice")
			await _free_continued_scene(resumed)
	if DirAccess.dir_exists_absolute(temp_path): DirAccess.remove_absolute(temp_path)
	_cleanup_storage()

func _test_event_defers_skill_notice_until_visible() -> void:
	var profile: Dictionary = _write_old_skill_profile()
	var engine := RunEngine.new()
	var run: Dictionary = preload("res://tests/suites/event_rules_suite.gd")._event_state(engine)
	run["progression"] = profile
	run[RunEngine.MAP_INTRO_SECTIONS_KEY] = [0]
	_assert(ProgressionStore.save_run_state(run), "An open legacy event saves")
	var text: String = SkillTree.notice("migration_refund")
	for attempt: int in 2:
		var scene: Node = await _continue_through_cover()
		if scene == null: break
		_assert((scene.get("_run_state") as Dictionary)["mode"] == "event" and not _migration_notice_visible(scene, text), "Open event covers the migration notice")
		_assert(ProgressionStore.load_data().get(ProgressionStore.SKILL_MIGRATION_NOTICE_KEY, false), "A notice hidden by the event remains pending on disk")
		if attempt == 1:
			await scene.call("_on_section_map_event", "survey")
			await scene.call("_on_section_map_event", "continue")
			var deadline: int = Time.get_ticks_msec() + EVENT_DISMISS_TIMEOUT_MSEC
			while Time.get_ticks_msec() < deadline and scene.get("_run_state")["mode"] == "event":
				if scene.get("_large_map_scrim").visible:
					_assert(ProgressionStore.load_data().get(ProgressionStore.SKILL_MIGRATION_NOTICE_KEY, false), "The survey map leaves the notice pending")
					scene.call("_close_large_map")
				await process_frame
			_assert(not _migration_notice_visible(scene, text) and ProgressionStore.load_data().has(LEGACY_NOTICE), "Closing the event keeps the notice pending for Skills")
			await _open_skills_for_migration_notice(scene)
			_assert(_migration_notice_visible(scene, text), "Opening Skills after the event shows the pending notice")
			scene.call("_close_card_upgrade_overlay")
			_assert(not ProgressionStore.load_data().has(LEGACY_NOTICE), "Closing Skills acknowledges the notice once")
		await _free_continued_scene(scene)
	_cleanup_storage()

func _write_old_skill_profile() -> Dictionary:
	var profile: Dictionary = ProgressionStore.set_embers(OpeningBoonFixture.unlocked_profile(), LEGACY_BANKED_EMBERS)
	profile["level"] = 2
	profile["progression_schema"] = 7
	profile["skill_ids"] = ["quick_wits"]
	profile["moltshards"] = LEGACY_MOLTSHARDS
	profile.erase("skill_ranks")
	_write_profile_fixture(PROGRESSION_PATH, JSON.stringify(profile))
	return ProgressionStore.load_data()

func _continue_through_cover(on_reveal: Callable = Callable()) -> Node:
	var menu: Node = current_scene if current_scene != null and current_scene.has_method("_prepare_new_game") else await _instantiate_menu()
	menu.continue_button.pressed.emit()
	var transition: Node = current_scene
	if transition == null or transition == menu or not transition.has_signal("phase_changed"):
		_assert(false, "Continue must start the production loading cover")
		menu.queue_free()
		return null
	var proof: Dictionary = {"destination": null}
	transition.phase_changed.connect(func(phase: StringName) -> void:
		if phase == &"revealing" and on_reveal.is_valid(): on_reveal.call()
	)
	transition.finished.connect(func(destination: Node) -> void: proof["destination"] = destination)
	var deadline: int = Time.get_ticks_msec() + LEGACY_RESUME_TIMEOUT_MSEC
	while proof["destination"] == null and is_instance_valid(transition) and Time.get_ticks_msec() < deadline:
		await process_frame
	_assert(is_instance_valid(proof["destination"]), "Continue hands off a visible run")
	return proof["destination"]

func _free_continued_scene(scene: Node) -> void:
	preload("res://scripts/run_persistence.gd").flush(scene)
	scene.queue_free()
	await process_frame

func _terminal_crash_phase(args: PackedStringArray) -> void:
	var kind := ""
	var directory := ""
	for arg: String in args:
		if arg.begins_with("--path="): kind = arg.trim_prefix("--path=")
		if arg.begins_with("--output="): directory = arg.trim_prefix("--output=")
	if not TerminalCrash.configure(self, directory, kind):
		TerminalCrash._fail(self, "invalid terminal crash fixture arguments")
		return
	var abandon_profile_blocked := kind == "abandon" and args.has("--abandon-profile-blocked")
	if args.has("--terminal-crash"):
		if abandon_profile_blocked:
			TerminalCrash.abandon_while_profile_blocked(self, args.has("--abandon-analytics-blocked"))
		else:
			TerminalCrash.crash(self, kind, args.has("--after-terminal-checkpoint"))
		return
	var profile_before := ProgressionStore.load_data()
	var profile_hash: String = FileAccess.get_sha256(ProgressionStore._storage_path)
	var bank := TerminalCrash.expected_bank(kind)
	_assert(int(profile_before["embers"]) == bank, "Crash fixture profile must contain the authored terminal bank")
	var instance: Node = await _instantiate_menu()
	if instance == null:
		TerminalCrash._fail(self, "title did not load")
		return
	if kind == "defeat":
		_assert(_defeat_closing_types() == ["combat_ended", "run_ended"], "Title boot must deliver the defeat closing pair")
		var rows := TerminalCrash.Analytics.load_all_events().filter(func(event: Dictionary) -> bool:
			return event["run_id"] == TerminalCrash.RUN_ID and event["event_type"] == "combat_ended")
		if rows.size() == 1:
			var payload: Dictionary = rows[0]["payload"]
			_assert(payload["objective_completion_tile"] is Dictionary and payload["objective_completion_tile"] == {"x": -1.0, "y": -1.0}
				and payload["objective_completion_door"] is Dictionary and payload["objective_completion_door"] == {"x": -1.0, "y": -1.0}
				and payload["objective_completion_destination"] is Dictionary and payload["objective_completion_destination"] == {"x": 999.0, "y": 999.0},
				"4 — recovered defeat coordinates retain the live JSON object shape")
			print("DEFEAT REPLAY COORDINATES: ", JSON.stringify(payload["objective_completion_tile"]))
	if abandon_profile_blocked:
		var endings := _run_ended_events(TerminalCrash.RUN_ID)
		_assert(endings.is_empty(), "1 — relaunch cannot publish an uncommitted Abandon")
		_assert(not instance.continue_button.disabled and ProgressionStore.load_data() == profile_before,
			"Failed Abandon must preserve Continue and the profile on relaunch")
		print("ABANDON RELAUNCH: run_ended=", endings.size(), " continue=", not instance.continue_button.disabled)
		_stop_menu_music(instance)
		instance.free()
		for failure: String in _failures: push_error(failure)
		print("TEST RESULT: %s — blocked Abandon relaunch" % ["PASS" if _failures.is_empty() else "FAIL"])
		quit(0 if _failures.is_empty() else 1)
		return
	var continue_disabled: bool = instance.continue_button.disabled
	var profile_intact: bool = ProgressionStore.load_data() == profile_before and FileAccess.get_sha256(ProgressionStore._storage_path) == profile_hash
	_assert(continue_disabled and not instance.resume_panel.visible, "Finished %s must not offer Continue" % kind)
	_assert(profile_intact, "Discarding %s must preserve the entire profile" % kind)
	if args.has("--capture"):
		await RenderingServer.frame_post_draw
		_assert(root.size == TerminalCrash.VIEWPORT and is_equal_approx(root.content_scale_factor, 1.0), "Title capture must use 1920×1080 at 100% UI scale")
		var title: Image = root.get_texture().get_image()
		var capture_path := directory.path_join("terminal-title.png")
		_assert(title != null and not title.is_empty() and title.save_png(capture_path) == OK, "Title capture should be saved")
		print(capture_path)
	_stop_menu_music(instance)
	instance.call("_prepare_new_game")
	instance.free()
	await _complete_new_game_transition()
	if kind == "defeat":
		var types := _defeat_closing_types()
		print("DEFEAT CLOSING EVENTS: ", types)
		_assert(types == ["combat_ended", "run_ended"], "Defeat relaunch must deliver the ordered closing pair exactly once")
	else:
		var outcome: String = {"embrace": "embrace", "abandon": "abandoned", "escape": "victory", "demo": "victory"}[kind]
		var endings := _run_ended_events(TerminalCrash.RUN_ID)
		_assert(endings.size() == 1 and endings[0]["idempotency_key"] == "run_ended|" + TerminalCrash.RUN_ID and endings[0]["payload"]["outcome"] == outcome,
			"Terminal relaunch must deliver one run-ID-keyed " + outcome)
		print("RUN END RELAUNCH: outcome=", outcome, " run_ended=", endings.size())
	var next_profile := ProgressionStore.load_data()
	var new_run := ProgressionStore.load_saved_run()
	var bank_preserved: bool = int(next_profile["embers"]) == bank and int(new_run.get("held_embers", -1)) == bank
	_assert(bank_preserved, "New Descent after %s must keep the bank" % kind)
	_assert(next_profile["recovery_marker"] == profile_before["recovery_marker"], "New Descent must preserve the recovery marker")
	_assert(ProgressionStore.completed_run_results(next_profile) == ProgressionStore.completed_run_results(profile_before), "New Descent must preserve completed results")
	print("TERMINAL RELAUNCH: %s continue=%s profile_intact=%s bank=%d new_bank=%d new_held=%d" % [
		kind, not continue_disabled, profile_intact, bank, next_profile["embers"], new_run.get("held_embers", -1),
	])
	for failure: String in _failures: push_error(failure)
	print("TEST RESULT: %s — %s terminal crash recovery" % ["PASS" if _failures.is_empty() else "FAIL", kind])
	quit(0 if _failures.is_empty() else 1)

func _run_ended_events(run_id: String) -> Array:
	return TerminalCrash.Analytics.load_all_events().filter(func(event: Dictionary) -> bool:
		return event["event_type"] == "run_ended" and event["run_id"] == run_id)

func _defeat_closing_types() -> Array:
	var records := TerminalCrash.Analytics.load_all_events().filter(func(event: Dictionary) -> bool:
		return event["run_id"] == TerminalCrash.RUN_ID and event["event_type"] in ["combat_ended", "run_ended"])
	return records.map(func(event: Dictionary) -> String: return event["event_type"])

func _test_completed_checkpoint_selection() -> void:
	var profile := OpeningBoonFixture.unlocked_profile()
	var finished := _valid_combat_run(profile)
	finished["run_index"] = 0
	finished["analytics"] = {"run_id": FINISHED_RUN_ID}
	var completed := ProgressionStore.record_run_completion(profile, finished)
	_assert(ProgressionStore.record_run_completion(completed, finished) == completed, "Completing one run twice must retain exactly one receipt")
	_assert(ProgressionStore.save_data(completed), "Completion profile should save")

	var other := finished.duplicate(true)
	other["analytics"]["run_id"] = OTHER_RUN_ID
	_assert(ProgressionStore.save_run_state(other), "Cloned-counter and seed fixture should save")
	_expect_checkpoint("4 — a distinct run with the same seed and counter remains resumable", OTHER_RUN_ID)

	var legacy := finished.duplicate(true)
	legacy.erase("analytics")
	_assert(ProgressionStore.save_run_state(legacy), "Legacy checkpoint should save")
	_expect_checkpoint("4 — a legacy checkpoint without an ID remains resumable", "", "combat")
	var coarse_profile := ProgressionStore.record_run_result(profile, RunEngine.run_result_id(legacy), {"damage_dealt": 1})["data"] as Dictionary
	coarse_profile["completed_run_ids"] = [RunEngine.run_result_id(legacy)]
	_assert(ProgressionStore.save_data(coarse_profile), "Legacy completion profile should save")
	_expect_checkpoint("4 — old result and completion IDs do not establish a match", "", "combat")
	_assert(ProgressionStore.save_data(completed), "Restore the finished run's profile")

	_assert(ProgressionStore.save_run_state(finished), "Stale live checkpoint should save")
	var live_hash := FileAccess.get_sha256(RUN_PATH)
	var menu: Node = await _instantiate_menu()
	_assert(menu.continue_button.disabled and not menu.resume_panel.visible, "A matching finished checkpoint must hide Continue")
	_assert(FileAccess.get_sha256(RUN_PATH) == live_hash, "5 — matching a finished checkpoint must preserve its bytes")
	_stop_menu_music(menu)
	menu.free()

	other["run_index"] = 1
	_assert(ProgressionStore.save_run_state(finished), "Restore the stale live checkpoint")
	var backup := FileAccess.open(RUN_PATH + ".backup", FileAccess.WRITE)
	backup.store_var(other)
	backup.close()
	var backup_hash := FileAccess.get_sha256(RUN_PATH + ".backup")
	_expect_checkpoint("5 — a stale live file must allow inspection of the distinct backup", OTHER_RUN_ID)
	_assert(FileAccess.get_sha256(RUN_PATH) == live_hash and FileAccess.get_sha256(RUN_PATH + ".backup") == backup_hash, "5 — selection must preserve both checkpoint files")

	var terminal := finished.duplicate(true)
	terminal["mode"] = "defeat"
	terminal["combat_state"] = {}
	_assert(ProgressionStore.save_run_state(terminal), "A finalized terminal record should save")
	backup = FileAccess.open(RUN_PATH + ".backup", FileAccess.WRITE)
	backup.store_var(other)
	backup.close()
	terminal = ProgressionStore.load_saved_run()
	var terminal_hash := FileAccess.get_sha256(RUN_PATH)
	_expect_checkpoint("Finalized terminal live file leaves a distinct active backup selectable", OTHER_RUN_ID)
	_assert(FileAccess.get_sha256(RUN_PATH) == terminal_hash and FileAccess.get_sha256(RUN_PATH + ".backup") == backup_hash,
		"Selecting the playable backup leaves both terminal and active files intact")
	var promoted := ProgressionStore.load_checkpoint_for_replacement()
	_assert(ProgressionStore.completion_run_id(promoted.get("state", {})) == OTHER_RUN_ID
		and ProgressionStore.completion_run_id(ProgressionStore.load_saved_run()) == OTHER_RUN_ID,
		"Confirmed replacement promotes the selected backup before its transaction")

	var prompt := HeirloomFixture.equip(finished)
	prompt["mode"] = "victory"
	prompt["heirloom_end"] = {"done": false}
	_assert(ProgressionStore.save_run_state(prompt), "Unprocessed terminal fallback should save")
	_expect_checkpoint("1 — an unprocessed heirloom fallback wins over the completion receipt", FINISHED_RUN_ID, "victory")
	prompt["heirloom_terminal_wallet"] = {"victory_carry": 74}
	completed["run_counter"] = 1
	_assert(ProgressionStore.save_data(completed) and ProgressionStore.save_run_state(prompt), "Interrupted New Descent fixture should save its settled prompt and advanced profile")
	_expect_checkpoint("2 — an advanced descent counter must preserve a pending prompt", FINISHED_RUN_ID, "victory")

func _expect_checkpoint(label: String, id: String, mode: String = "combat") -> void:
	var before := FileAccess.get_sha256(RUN_PATH)
	var selected: Dictionary = ProgressionStore.read_resumable_checkpoint().get("state", {})
	print("COMPLETION REGRESSION ", label, " selected=", selected.get("mode", "none"))
	_assert(selected.get("mode", "") == mode and selected.get("analytics", {}).get("run_id", "") == id, label)
	_assert(FileAccess.get_sha256(RUN_PATH) == before, label + " (live bytes preserved)")

func _boot_host() -> BootHost:
	var instance: Node = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	instance.set_script(BootHost)
	root.add_child(instance)
	return instance as BootHost

func _test_backup_resume_rotation() -> void:
	var profile := ProgressionStore.default_data()
	var finished := _valid_combat_run(profile)
	finished["analytics"] = {"run_id": FINISHED_RUN_ID}
	var active := _valid_combat_run(profile)
	active["analytics"] = {"run_id": OTHER_RUN_ID}
	_assert(ProgressionStore.save_data(ProgressionStore.record_run_completion(profile, finished)), "Backup fixture records the finished live run")
	_assert(ProgressionStore.save_run_state(finished), "Backup fixture writes the finished live checkpoint")
	var backup := FileAccess.open(RUN_PATH + ".backup", FileAccess.WRITE)
	backup.store_var(active)
	backup.close()
	var backup_hash := FileAccess.get_sha256(RUN_PATH + ".backup")
	_expect_checkpoint("2 — title selects the distinct backup", OTHER_RUN_ID)

	var host := _boot_host()
	root.set_meta("labyrinth_resume_saved_run", true)
	host._boot_initial_run(false)
	_assert(host._run_state.get("analytics", {}).get("run_id", "") == OTHER_RUN_ID, "2 — Continue actually installs the backup run")
	_assert(FileAccess.get_sha256(RUN_PATH) == backup_hash, "2 — actual Continue promotes the exact bytes before any writer can run")
	_assert(FileAccess.get_sha256(RUN_PATH + ".backup") == backup_hash, "2 — backup remains intact at promotion")
	var stop_after_rotation := func(stage: String) -> bool: return stage != "recovery_ready"
	_assert(not ProgressionStore._save_run_state_at(RUN_PATH, active, stop_after_rotation, true), "2 — force Windows rotation and interrupt before promotion")
	_assert(not FileAccess.file_exists(RUN_PATH), "2 — interruption leaves live missing")
	_assert(FileAccess.get_sha256(RUN_PATH + ".backup") == backup_hash, "2 — the first interrupted rotation preserves run B")
	_assert(ProgressionStore.read_resumable_checkpoint().get("state", {}).get("analytics", {}).get("run_id", "") == OTHER_RUN_ID, "2 — a relaunch can still select B after interrupted rotation")
	host.free()
	ProgressionStore.clear_saved_run()

func _test_interrupted_new_descent_marker() -> void:
	var profile := ProgressionStore.default_data()
	profile["run_counter"] = DEFEATED_RUN
	profile = ProgressionStore.record_lost_embers(profile, TerminalCrash.HELD, RECOVERY_ROOM, DEFEATED_RUN)
	_assert(ProgressionStore.save_data(profile), "3 — fixture saves the dropped Embers")
	var marker: Dictionary = ProgressionStore.recovery_marker(ProgressionStore.load_data())
	var legacy := profile.duplicate(true)
	legacy["run_counter"] = DEFEATED_RUN + 1
	var predecessor := {"mode": "defeat", "run_index": DEFEATED_RUN, "current_room": RECOVERY_ROOM}
	var legacy_retry := ProgressionStore.prepare_for_new_run(legacy, predecessor)
	_assert(int(legacy_retry["run_counter"]) == DEFEATED_RUN + 1 and int(ProgressionStore.recovery_marker(legacy_retry).get("amount", 0)) == TerminalCrash.HELD, "3 — an older interrupted descent can recover from the terminal checkpoint that owns its marker")
	var blocker := ProjectSettings.globalize_path(RUN_PATH + ".tmp")
	var first := _boot_host()
	first._defer_initial_run_presentation = true
	_assert(DirAccess.make_dir_absolute(blocker) == OK, "3 — block replacement after the profile advances")
	_assert(not first._commit_new_run(first._start_run(true), {}), "3 — failed replacement is reported as failed")
	_assert(int(ProgressionStore.load_data()["run_counter"]) == DEFEATED_RUN + 1 and not ProgressionStore.has_saved_run(), "3 — reservation advanced but no run was installed")
	_assert(ProgressionStore.recovery_marker(ProgressionStore.load_data()) == marker, "3 — interrupted install keeps its recovery marker")
	_assert(DirAccess.remove_absolute(blocker) == OK, "3 — remove the checkpoint blocker")
	first.free()

	var retry := _boot_host()
	retry._defer_initial_run_presentation = true
	_assert(retry._commit_new_run(retry._start_run(true), {}), "3 — a fresh scene can retry New Descent")
	_assert(int(ProgressionStore.load_saved_run().get("run_index", -1)) == DEFEATED_RUN + 1, "3 — retry installs the reserved run counter")
	_assert(ProgressionStore.recovery_marker(ProgressionStore.load_data()) == marker, "3 — retry keeps the marker for the run the player can now play")
	_assert(DirAccess.make_dir_absolute(blocker) == OK, "3 — block the replacement that would normally expire the marker")
	_assert(not retry._commit_new_run(retry._start_run(true), {}), "3 — the expiring replacement fails to install")
	_assert(ProgressionStore.recovery_marker(ProgressionStore.load_data()) == marker, "3 — the marker remains durable until the expiring checkpoint installs")
	_assert(DirAccess.remove_absolute(blocker) == OK, "3 — remove the second blocker")
	_assert(retry._commit_new_run(retry._start_run(true), {}), "3 — the next checkpoint now installs")
	_assert(int(ProgressionStore.load_saved_run().get("run_index", -1)) == DEFEATED_RUN + 2 and ProgressionStore.recovery_marker(ProgressionStore.load_data()).is_empty(), "3 — expiry commits only once the following checkpoint installs")
	retry.free()

func _test_interrupted_descent_then_defeat() -> void:
	ProgressionStore.clear_saved_run()
	const OLD_LOSS := 100
	var profile := ProgressionStore.record_lost_embers(ProgressionStore.default_data(), OLD_LOSS, RECOVERY_ROOM, DEFEATED_RUN - 1)
	profile["run_counter"] = DEFEATED_RUN
	var active := RunEngine.new().create_debug_boss_run(profile)
	active["debug_boss_run"] = false
	active["run_index"] = DEFEATED_RUN
	active["analytics"] = {"run_id": FINISHED_RUN_ID}
	active = RunEngine.new().set_held_embers(active, TerminalCrash.HELD)
	_assert(ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(active), "5 — save the active run with its earlier marker")
	var run_blocker := ProjectSettings.globalize_path(RUN_PATH + ".tmp")
	_assert(DirAccess.make_dir_absolute(run_blocker) == OK, "5 — block the replacement checkpoint")
	var host := _boot_host()
	host._defer_initial_run_presentation = true
	_assert(not host._commit_new_run(host._start_run(true), {}), "5 — interrupt replacement after reservation")
	_assert(not str(ProgressionStore.load_data().get(ProgressionStore.PENDING_DESCENT_ID_KEY, "")).is_empty(), "5 — the interrupted descent has a reservation")
	_assert(DirAccess.remove_absolute(run_blocker) == OK, "5 — restore checkpoint writes")
	host._run_state = ProgressionStore.load_saved_run()
	host._progression = host._run_state["progression"]
	var combat: Dictionary = host._run_state["combat_state"].duplicate(true)
	combat["player"]["hp"] = 0
	var blocker := ProjectSettings.globalize_path(PROGRESSION_PATH + ".tmp")
	_assert(DirAccess.make_dir_absolute(blocker) == OK, "5 — block defeat profile settlement")
	var defeated := host._run_state_for_combat_checkpoint(host._run_state, combat)
	_assert(not bool(host._persist_run_state_snapshot(defeated, false, "enemy_round_complete")["saved"]), "5 — defeat keeps its terminal fallback")
	_assert(ProgressionStore.load_saved_run().get("mode") == "defeat", "5 — the new loss is recoverable from the checkpoint")
	_assert(DirAccess.remove_absolute(blocker) == OK, "5 — restore profile writes before New Descent")
	var request := host._start_run(true)
	var marker := ProgressionStore.recovery_marker(ProgressionStore.load_data())
	print("RECOVERY MARKER AFTER INTERRUPTED DESCENT: ", marker.get("amount", 0))
	_assert(not request.is_empty() and int(marker.get("amount", 0)) == TerminalCrash.HELD, "5 — recovering the new defeat replaces the older marker")
	host.free()

func _test_terminal_withdrawal_without_profile() -> void:
	const Recap = preload("res://scripts/run_end_recap_overlay.gd")
	_cleanup_storage()
	var profile := ProgressionStore.leave_heirloom(ProgressionStore.default_data(), HeirloomFixture.PROOF_ITEMS[0])
	profile["run_counter"] = DEFEATED_RUN
	var engine := RunEngine.new()
	var active := engine.set_held_embers(engine.create_new_run(TerminalCrash.SEED, profile), TerminalCrash.HELD)
	active["mode"] = "campfire"
	active["analytics"] = {"run_id": FINISHED_RUN_ID}
	var settled_profile := ProgressionStore.set_embers(profile, TerminalCrash.HELD)
	var withdrawal := Recap.embrace_state(active, settled_profile)
	withdrawal["embrace_settlement"] = true
	withdrawal["progression"] = ProgressionStore.record_run_completion(withdrawal["progression"], withdrawal)
	_assert(ProgressionStore.save_run_state(withdrawal), "Cloud fixture receives only the terminal checkpoint")
	var host := _boot_host()
	host._defer_initial_run_presentation = true
	var request := host._start_run(true)
	_assert(not request.is_empty() and host._commit_new_run(request, {}), "A fresh profile can recover the withdrawal and start a new descent")
	var installed := ProgressionStore.load_data()
	_assert(int(installed["embers"]) == TerminalCrash.HELD and int(installed["run_counter"]) == DEFEATED_RUN + 1
		and ProgressionStore.heirloom(installed) == HeirloomFixture.PROOF_ITEMS[0],
		"The terminal checkpoint recovers the bank, descent counter and heirloom together")
	host.free()

func _test_valid_save_summary_and_replacement_gate() -> void:
	var progression: Dictionary = ProgressionStore.default_data()
	progression["embers"] = 91
	progression["level"] = 3
	progression["skill_ranks"] = {"reavers_edge": 2}
	progression = ProgressionStore.normalized_data(progression)
	_assert(ProgressionStore.save_data(progression), "Valid-save fixture should write progression")
	var run_state: Dictionary = _valid_combat_run(progression)
	run_state["analytics"] = {"run_id": REPLACED_RUN_ID}
	run_state["progression"].erase("skill_ranks")
	run_state["progression"]["skill_ids"] = ["quick_wits", "measured_breath"]
	_assert(ProgressionStore.save_run_state(run_state), "Valid-save fixture should write the run")
	var bytes_before: PackedByteArray = _run_file_bytes()
	var instance: Node = await _instantiate_menu()
	if instance == null:
		return
	var continue_button: Button = instance.get_node("MenuColumn/ContinueButton")
	var start_button: Button = instance.get_node("MenuColumn/StartButton")
	var footer: Label = instance.get_node("ProfileBlock/Footer")
	var resume_panel: PanelContainer = instance.get_node("ResumePanel")
	var resume_location: Label = instance.get_node("ResumePanel/ResumeMargin/ResumeVBox/ResumeLocation")
	var resume_stats: Label = instance.get_node("ResumePanel/ResumeMargin/ResumeVBox/ResumeStats")
	var replacement_panel: PanelContainer = instance.get_node("ReplacementPanel")
	var replacement_location: Label = instance.get_node("ReplacementPanel/ReplacementMargin/ReplacementVBox/ReplacementLocation")
	var replacement_stats: Label = instance.get_node("ReplacementPanel/ReplacementMargin/ReplacementVBox/ReplacementStats")
	var replacement_cancel: Button = instance.get_node("ReplacementPanel/ReplacementMargin/ReplacementVBox/ReplacementActions/ReplacementCancelButton")
	var replacement_confirm: Button = instance.get_node("ReplacementPanel/ReplacementMargin/ReplacementVBox/ReplacementActions/ReplacementConfirmButton")
	_assert(resume_panel.visible, "A valid save should show the resume card")
	_assert(resume_location.text == "DEPTH 4 · IN COMBAT", "Resume card should show the saved depth and mode")
	_assert(resume_stats.text == "HEALTH 175/260 · HELD 74 EMBERS", "Resume card should show accurate saved HP and explicitly identify held embers")
	_assert(footer.text == "LV 3 · EMBERS 91 · SKILLS 2/19", "Main-menu profile summary should show learned skills instead of retired card growth")
	_assert(continue_button.text == "Continue Run" and not continue_button.disabled, "Continue should become the primary enabled action for a valid save")
	_assert(str(continue_button.get_meta("button_variant", "")) == "umbra" and str(start_button.get_meta("button_variant", "")) == "umbra", "Main-menu actions should use the generated-art Umbra Obsidian button variant")
	_assert(bool(continue_button.get_meta("umbra_selected", false)) and not bool(start_button.get_meta("umbra_selected", false)), "A valid save should make Continue the only glowing default selection")
	var continue_style: StyleBoxFlat = continue_button.get_theme_stylebox("normal") as StyleBoxFlat
	var start_style: StyleBoxFlat = start_button.get_theme_stylebox("normal") as StyleBoxFlat
	_assert(continue_style != null and start_style != null and continue_style.bg_color == Color.TRANSPARENT and start_style.bg_color == Color.TRANSPARENT, "Umbra layout styles should stay transparent so generated raster art is the sole visible button surface")
	var continue_ornament: Control = continue_button.get_node_or_null("ThemedButtonOrnament") as Control
	var start_ornament: Control = start_button.get_node_or_null("ThemedButtonOrnament") as Control
	_assert(continue_ornament != null and start_ornament != null and str(continue_ornament.call("_visual_state")) == "selected" and str(start_ornament.call("_visual_state")) == "normal", "Primary Continue should render the only focused generated-art state")
	_assert(_run_file_bytes() == bytes_before, "Rendering the valid-save summary must not rewrite the run file")

	start_button.pressed.emit()
	await process_frame
	_assert(replacement_panel.visible and not resume_panel.visible, "New Game should open replacement confirmation instead of replacing a valid save")
	_assert(continue_button.disabled and start_button.disabled, "Replacement confirmation should lock the background menu actions")
	_assert(replacement_location.text == resume_location.text and replacement_stats.text == resume_stats.text, "Replacement confirmation should repeat the exact saved-run summary")
	_assert(ProgressionStore.has_saved_run() and _run_file_bytes() == bytes_before, "Opening replacement confirmation must not mutate or clear the save")

	replacement_cancel.pressed.emit()
	await process_frame
	_assert(not replacement_panel.visible and resume_panel.visible, "Cancel should return to the resume card")
	_assert(ProgressionStore.has_saved_run() and _run_file_bytes() == bytes_before, "Cancel should leave the saved run byte-for-byte unchanged")

	start_button.pressed.emit()
	await process_frame
	_stop_menu_music(instance)
	root.remove_child(instance)
	instance.call("_prepare_new_game")
	# meta-02 defers replacement to RunScene's durable save boundary.
	_assert(_run_file_bytes() == bytes_before, "Replacement preparation must preserve the previous save")
	_assert(int(ProgressionStore.load_data().get("embers", -1)) == 91, "Replacement preparation must preserve the previous profile")
	await _complete_new_game_transition()
	_assert(ProgressionStore.has_saved_run() and _run_file_bytes() != bytes_before, "Explicit replacement should durably replace the saved run")
	_assert(int(ProgressionStore.load_data().get("embers", -1)) == 0, "Confirmed replacement should preserve the existing New Game ember-reset semantic")
	var ends := _run_ended_events(REPLACED_RUN_ID)
	_assert(ends.size() == 1 and ends[0]["idempotency_key"] == "run_ended|" + REPLACED_RUN_ID and ends[0]["payload"]["outcome"] == "abandoned",
		"Confirmed replacement should end the previous run exactly once")
	if ends.size() == 1:
		_assert(ends[0]["progression_skills"] == ["quick_wits", "measured_breath"] and ends[0]["progression_skill_ranks"] == {}, "Abandon records legacy learned IDs without inventing ranks")
	var replacement_bytes := _run_file_bytes()
	var stale := FileAccess.open(RUN_PATH, FileAccess.WRITE)
	stale.store_buffer(bytes_before)
	stale.close()
	_assert(ProgressionStore.read_resumable_checkpoint().get("state", {}).is_empty(),
		"The confirmed replacement's discarded checkpoint cannot resume after sync")
	var restored := FileAccess.open(RUN_PATH, FileAccess.WRITE)
	restored.store_buffer(replacement_bytes)
	restored.close()
	instance.free()
	await process_frame

func _test_graftwright_saves_resume() -> void:
	var state: Dictionary = GraftwrightSuite.fixture()
	_assert(ProgressionStore.save_data(state["progression"]), "Graftwright resume fixture should write progression")
	for used: bool in [false, true]:
		if used:
			state = RunEngine.new().graft_equipment(state, "undertaker_plate", "patched_cloak", 1, 1)
		_assert(ProgressionStore.save_run_state(state), "Graftwright resume fixture should write the run")
		var bytes_before: PackedByteArray = _run_file_bytes()
		var instance: Node = await _instantiate_menu()
		if instance == null: return
		var button: Button = instance.get_node("MenuColumn/ContinueButton")
		var location: Label = instance.get_node("ResumePanel/ResumeMargin/ResumeVBox/ResumeLocation")
		_assert(not button.disabled and button.text == "Continue Run", "Graftwright save should enable Continue before and after grafting (used=%s)" % used)
		_assert(location.text.contains("GRAFTWRIGHT"), "Graftwright save summary should identify the encounter")
		_assert(_run_file_bytes() == bytes_before, "Inspecting a Graftwright save must not change equipment or replay a graft")
		var invalid: Dictionary = state.duplicate(true)
		var coord: Vector2i = invalid["current_room"]
		invalid["rooms"]["%d,%d" % [coord.x, coord.y]]["type"] = "combat"
		_assert((instance.call("_build_saved_run_preview", invalid) as Dictionary).is_empty(), "A mismatched room must not masquerade as a resumable Graftwright")
		_stop_menu_music(instance)
		instance.queue_free()
		await process_frame

func _test_npc_memory_roundtrip() -> void:
	_cleanup_storage()
	var checkpoint: Dictionary = GraftwrightSuite.fixture()
	var profile: Dictionary = checkpoint["progression"].duplicate(true)
	var run_counter: int = int(checkpoint["run_index"])
	var pick: Dictionary = {"npc": "emaciated_man", "id": "em_first_meeting", "once": true}
	var fields: Dictionary = NpcLineMemory.shown_fields(profile, pick, run_counter, int(profile["level"]), "fixture_visit", false)
	profile.merge(fields, true)
	_assert(ProgressionStore.save_data(profile) and ProgressionStore.save_run_state(checkpoint), "NPC memory saves independently of an older run checkpoint")
	var expected: Dictionary = fields[NpcLineMemory.KEY]
	_assert(ProgressionStore.load_data().get(NpcLineMemory.KEY) == expected, "NPC memory round-trips through the profile")
	var scene: Node = await _continue_through_cover()
	if scene != null:
		var resumed: Dictionary = scene.get("_run_state")
		var memory: Dictionary = NpcLineMemory.for_npc(resumed["progression"], "emaciated_man")
		_assert(memory == expected["emaciated_man"], "Continue restores the seen-once and visit receipts from the profile")
		await _free_continued_scene(scene)
	_cleanup_storage()


func _test_dragon_reward_save_resumes() -> void:
	var options: Dictionary = {"dragon_id": "vyraketh", "dragon_depth": 4, "dragon_case": "reward", "dragon_build": "balanced"}
	var engine := RunEngine.new()
	var state: Dictionary = DragonBossInspection.build(engine, CombatEngine.new(), engine.create_new_run(DragonBossInspection.seed_for_options(options), ProgressionStore.default_data()), options)
	_assert(engine.is_dragon_reward(state), "Dragon reward resume fixture should be a dragon milestone reward")
	_assert(ProgressionStore.save_data(ProgressionStore.default_data()), "Dragon reward resume fixture should write progression")
	_assert(ProgressionStore.save_run_state(state), "Dragon reward resume fixture should write the run")
	var instance: Node = await _instantiate_menu()
	if instance == null: return
	var button: Button = instance.get_node("MenuColumn/ContinueButton")
	_assert(not button.disabled and button.text == "Continue Run", "A save paused on a dragon's milestone reward should enable Continue")
	var invalid: Dictionary = state.duplicate(true)
	(invalid["pending_reward"] as Dictionary)["milestone_id"] = ""
	_assert((instance.call("_build_saved_run_preview", invalid) as Dictionary).is_empty(), "A dragon reward without its milestone must not be resumable")
	_stop_menu_music(instance)
	instance.queue_free()
	await process_frame

func _test_no_save_hides_summary() -> void:
	ProgressionStore.clear_saved_run()
	var instance: Node = await _instantiate_menu()
	if instance == null:
		return
	var continue_button: Button = instance.get_node("MenuColumn/ContinueButton")
	var start_button: Button = instance.get_node("MenuColumn/StartButton")
	var settings_button: Button = instance.get_node("MenuColumn/SettingsButton")
	var resume_panel: PanelContainer = instance.get_node("ResumePanel")
	var replacement_panel: PanelContainer = instance.get_node("ReplacementPanel")
	var resume_location: Label = instance.get_node("ResumePanel/ResumeMargin/ResumeVBox/ResumeLocation")
	var resume_stats: Label = instance.get_node("ResumePanel/ResumeMargin/ResumeVBox/ResumeStats")
	_assert(continue_button.disabled and continue_button.text == "Continue", "No-save state should keep Continue secondary and disabled")
	_assert(not bool(continue_button.get_meta("umbra_selected", false)) and bool(start_button.get_meta("umbra_selected", false)), "Without a save, New Game should be the only glowing default selection")
	settings_button.mouse_entered.emit()
	_assert(bool(settings_button.get_meta("umbra_selected", false)) and not bool(start_button.get_meta("umbra_selected", false)), "Pointer hover should move the exclusive Umbra glow to the hovered action")
	settings_button.mouse_exited.emit()
	await process_frame
	_assert(bool(settings_button.get_meta("umbra_selected", false)) and not bool(start_button.get_meta("umbra_selected", false)), "Leaving a menu action should retain the last selection instead of snapping to the default primary action")
	_assert(not resume_panel.visible and not replacement_panel.visible, "No-save state should hide all saved-run context panels")
	_assert(resume_location.text.is_empty() and resume_stats.text.is_empty(), "No-save state should clear summary text instead of retaining stale data")
	_stop_menu_music(instance)
	instance.queue_free()
	await process_frame

func _test_corrupt_save_is_hidden_and_recoverable() -> void:
	var progression: Dictionary = ProgressionStore.default_data()
	progression["embers"] = 33
	_assert(ProgressionStore.save_data(progression), "Corrupt-save fixture should write progression")
	var file: FileAccess = FileAccess.open(RUN_PATH, FileAccess.WRITE)
	_assert(file != null, "Corrupt-save fixture should open the run path")
	if file == null:
		return
	file.store_var(_dictionary_shaped_corrupt_run(), false)
	file.close()
	var bytes_before: PackedByteArray = _run_file_bytes()
	var instance: Node = await _instantiate_menu()
	if instance == null:
		return
	var continue_button: Button = instance.get_node("MenuColumn/ContinueButton")
	var start_button: Button = instance.get_node("MenuColumn/StartButton")
	var resume_panel: PanelContainer = instance.get_node("ResumePanel")
	var replacement_panel: PanelContainer = instance.get_node("ReplacementPanel")
	var resume_location: Label = instance.get_node("ResumePanel/ResumeMargin/ResumeVBox/ResumeLocation")
	var resume_stats: Label = instance.get_node("ResumePanel/ResumeMargin/ResumeVBox/ResumeStats")
	_assert(continue_button.disabled and not resume_panel.visible and not replacement_panel.visible, "A dictionary-shaped corrupt save should not expose Continue or saved-run context")
	_assert(resume_location.text.is_empty() and resume_stats.text.is_empty(), "A corrupt save should not leak stale summary text")
	_assert(_run_file_bytes() == bytes_before, "Rendering a corrupt-save state must not rewrite or clear the bad file")
	_stop_menu_music(instance)
	root.remove_child(instance)
	instance.call("_prepare_new_game")
	_assert(_run_file_bytes() == bytes_before, "Corrupt-save replacement preparation must preserve the old bytes")
	_assert(int(ProgressionStore.load_data().get("embers", -1)) == 33, "Corrupt-save replacement preparation must preserve the profile")
	await _complete_new_game_transition()
	_assert(ProgressionStore.has_saved_run() and _run_file_bytes() != bytes_before and not ProgressionStore.load_saved_run().is_empty(), "New Game should recover by durably replacing the corrupt save")
	_assert(int(ProgressionStore.load_data().get("embers", -1)) == 0, "Corrupt-save recovery should use the existing New Game replacement semantic")
	instance.free()
	await process_frame

func _complete_new_game_transition() -> void:
	var scene: Node = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	# Exercise the real fresh-run bootstrap while deferring unrelated presentation.
	scene.set("_defer_initial_run_presentation", true)
	root.add_child(scene)
	await process_frame
	scene.queue_free()
	await process_frame

func _valid_combat_run(progression: Dictionary) -> Dictionary:
	var run_state: Dictionary = RunEngine.new().create_debug_boss_run(progression)
	run_state["debug_boss_run"] = false
	run_state["player_hp"] = 175
	run_state["player_max_hp"] = 260
	run_state["held_embers"] = 74
	run_state["unbanked_embers"] = 74
	var combat_state: Dictionary = (run_state.get("combat_state", {}) as Dictionary).duplicate(true)
	var player: Dictionary = (combat_state.get("player", {}) as Dictionary).duplicate(true)
	player["hp"] = 175
	player["max_hp"] = 260
	combat_state["player"] = player
	run_state["combat_state"] = combat_state
	return run_state

func _dictionary_shaped_corrupt_run() -> Dictionary:
	return {
		"seed": 9081,
		"mode": "combat",
		"current_room": Vector2i.ZERO,
		"current_room_layout": {"width": 9, "height": 9},
		"rooms": {"0,0": {"coord": Vector2i.ZERO, "depth": 0, "type": "combat"}},
		"deck_cards": ["quick_stab"],
		"player_hp": 50,
		"player_max_hp": 100,
		"held_embers": 10,
		"unbanked_embers": 10,
		"combat_state": {}
	}

func _instantiate_menu() -> Node:
	var packed: PackedScene = load("res://scenes/main_menu.tscn")
	_assert(packed != null, "Main menu scene should load")
	if packed == null:
		return null
	var instance: Node = packed.instantiate()
	root.add_child(instance)
	await process_frame
	await process_frame
	return instance

func _run_file_bytes() -> PackedByteArray:
	var file: FileAccess = FileAccess.open(RUN_PATH, FileAccess.READ)
	if file == null:
		return PackedByteArray()
	var bytes: PackedByteArray = file.get_buffer(file.get_length())
	file.close()
	return bytes

func _cleanup_storage() -> void:
	ProgressionStore.clear_saved_run()
	var progression_path: String = ProjectSettings.globalize_path(PROGRESSION_PATH)
	for path: String in [progression_path, progression_path + ".backup"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	if current_scene != null and current_scene.has_method("_prepare_new_game"):
		current_scene.queue_free()
		current_scene = null

func _stop_menu_music(instance: Node) -> void:
	var music_player: AudioStreamPlayer = instance.get_node_or_null("MusicPlayer") as AudioStreamPlayer
	if music_player == null:
		return
	music_player.stop()
	music_player.stream = null

func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
