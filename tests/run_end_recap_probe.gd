extends SceneTree

const CombatEngine = preload("res://scripts/combat_engine.gd")
const ParallelRuntime = preload("res://scripts/parallel_runtime.gd")
const ProgressionStore = preload("res://scripts/progression_store.gd")
const RunEngine = preload("res://scripts/run_engine.gd")
const Score = preload("res://scripts/run_score_rules.gd")
const Overlay = preload("res://scripts/run_end_recap_overlay.gd")
const RUN_SCENE = preload("res://scenes/run_scene.tscn")
const SettingsStore = preload("res://scripts/settings_store.gd")
const DemoBuild = preload("res://scripts/demo_build.gd")

const EMBER_HEARTH_PROOF_SEED: int = 8821
const RECOVERY_PROOF_SEED: int = 8822
const OUTPUT_ROOT: String = "user://run_end_recap_probe_v9"
const DEPTH_UNLOCK_OUTPUT_ROOT: String = "user://ux_13_depth_unlock"
const ESCAPE_FIXTURE_ROOM: Vector2i = Vector2i(8, 0)
const ESCAPE_FIXTURE_EMBERS: int = 1200
const ESCAPE_FIXTURE_ROOMS: int = 66
const ESCAPE_FIXTURE_BEST_SCORE: int = 1000000
const REPEAT_ESCAPE_RUN_OFFSET: int = 1
const DEATH_POSE_TIMEOUT_MS: int = 2000
const MIN_INTERIOR_DEATH_SAMPLES: int = 2
const MAX_DEATH_SAMPLE_GAP: float = 0.35

var _failed: bool = false
var _resolution: Vector2i = Vector2i(1920, 1080)
var _output_dir: String = ""
var _depth_unlock_only: bool = false
var _ui_scale: float = 1.0

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	_resolution = _requested_resolution()
	_depth_unlock_only = OS.get_cmdline_user_args().has("--depth-unlock")
	if _depth_unlock_only:
		_ui_scale = 1.15 if _resolution == Vector2i(1280, 800) else 1.0
		var settings: Dictionary = SettingsStore.default_settings()
		settings["ui_scale"] = _ui_scale
		settings["display_mode"] = SettingsStore.DISPLAY_WINDOWED
		SettingsStore.save_settings(settings)
		root.mode = Window.MODE_WINDOWED
		root.size = _resolution
	else:
		_configure_window(_resolution)
	var output_root: String = DEPTH_UNLOCK_OUTPUT_ROOT if _depth_unlock_only else OUTPUT_ROOT
	_output_dir = "%s/%dx%d" % [output_root, _resolution.x, _resolution.y]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_output_dir))
	_clear_probe_output(_output_dir)
	ProgressionStore.set_storage_path("user://run_end_recap_probe_progression.json")
	ProgressionStore.set_run_storage_path("user://run_end_recap_probe_saved_run.save")
	ProgressionStore.clear_saved_run()
	call_deferred("_capture_depth_unlock" if _depth_unlock_only else "_capture_states")

func _capture_depth_unlock() -> void:
	var profile: Dictionary = ProgressionStore.default_data()
	profile[ProgressionStore.BEST_SCORE_KEY] = ESCAPE_FIXTURE_BEST_SCORE
	ProgressionStore.save_data(profile)
	var instance: Node = RUN_SCENE.instantiate()
	root.add_child(instance)
	await process_frame
	root.size = _resolution
	await process_frame
	var engine := RunEngine.new()
	var escape: Dictionary = _terminal_state(engine, profile, ESCAPE_FIXTURE_ROOM, "victory", ESCAPE_FIXTURE_EMBERS, ESCAPE_FIXTURE_ROOMS, {
		"rooms_explored": ESCAPE_FIXTURE_ROOMS,
		"dragons_slain": ["tharokh", "vyraketh", "vaeloryx", "iskaldra", "zekarion", "noctyrax"],
	})
	await _install_state(instance, profile, escape)
	var recap: Control = instance.get("_run_end_recap")
	recap.call("skip_presentation")
	var unlock: Label = recap.find_child("DepthUnlock", true, false)
	if not unlock.is_visible_in_tree() or unlock.text != "Umbra Depth 1 unlocked.":
		_fail("First escape at Depth 0 must show Umbra Depth 1 unlocked.")
	var committed: Dictionary = ProgressionStore.load_data()
	if ProgressionStore.unlocked_umbra_depth(committed) != 1:
		_fail("First escape must record Depth 1 to disk")
	var with_line: Dictionary = _validate_unlock_geometry(recap, unlock)
	await _capture("victory_with_unlock.png")

	instance.call("_show_run_end_recap", "victory")
	if not unlock.is_visible_in_tree() or unlock.text != "Umbra Depth 1 unlocked.":
		_fail("Reshowing the recap in the same session must keep the line")

	# The profile write won the race against the checkpoint update. Feed the
	# serialized pre-result checkpoint through the same scene load as Continue.
	if not ProgressionStore.save_run_state(escape):
		_fail("Could not stage the pre-result checkpoint")
	await _install_state(instance, committed, ProgressionStore.load_saved_run())
	recap.call("skip_presentation")
	if unlock.is_visible_in_tree() or not unlock.text.is_empty():
		_fail("Loading the same completed escape must leave the unlock line hidden")

	var repeat: Dictionary = escape.duplicate(true)
	repeat["run_index"] = int(repeat["run_index"]) + REPEAT_ESCAPE_RUN_OFFSET
	repeat["progression"] = committed
	await _install_state(instance, committed, repeat)
	recap.call("skip_presentation")
	if unlock.is_visible_in_tree() or not unlock.text.is_empty():
		_fail("An escape at an already-unlocked Depth must leave the line hidden")
	var line_step: float = unlock.size.y * (unlock.get_parent() as Control).scale.y
	for node_name: String in with_line:
		var part: Control = recap.find_child(node_name, true, false)
		if not is_equal_approx(float(with_line[node_name]) - part.global_position.y, line_step):
			_fail("%s must move down by exactly one line only when the unlock shows" % node_name)
	await _capture("victory_without_unlock.png")

	for outcome: String in ["defeat", "embrace", "abandoned"]:
		if Overlay.build_model(escape, committed, outcome, 0, 1).has("depth_unlock"):
			_fail("%s must never show the unlock line" % outcome)
	OS.set_environment("LABYRINTH_DEMO", "1")
	if not DemoBuild.is_demo():
		_fail("Demo clear assertion requires Godot's editor build")
	elif Overlay.build_model(escape, committed, "victory", 0, 1).has("depth_unlock"):
		_fail("Demo clears must never show the unlock line")
	OS.unset_environment("LABYRINTH_DEMO")
	instance.queue_free()
	await process_frame
	print("UX-13 PROOF_DIR=%s" % ProjectSettings.globalize_path(_output_dir))
	print("UX-13 DEPTH UNLOCK %dx%d @ %d%%: %s" % [_resolution.x, _resolution.y, roundi(_ui_scale * 100.0), "FAIL" if _failed else "PASS"])
	quit(1 if _failed else 0)

func _validate_unlock_geometry(recap: Control, unlock: Label) -> Dictionary:
	var cause: Label = recap.find_child("OutcomeCause", true, false)
	var column: Control = unlock.get_parent()
	var rule: Control = recap.find_child("GildedRule", true, false)
	if root.size != _resolution or not is_equal_approx(root.content_scale_factor, _ui_scale):
		_fail("Recap proof expected %s at %.2f, got %s at %.2f" % [_resolution, _ui_scale, root.size, root.content_scale_factor])
	if unlock.get_theme_font("font") != cause.get_theme_font("font") or unlock.get_theme_font_size("font_size") != cause.get_theme_font_size("font_size") or unlock.get_theme_color("font_color") != cause.get_theme_color("font_color"):
		_fail("Unlock must inherit the outcome cause typography")
	if cause.text != "Noctyrax falls. The way out is open." or not is_equal_approx(unlock.position.y, cause.position.y + cause.get_line_count() * cause.get_line_height()) or unlock.position.x != cause.position.x:
		_fail("Unlock must sit one baseline below the full escape cause")
	if not column.get_global_rect().encloses(unlock.get_global_rect()) or unlock.get_global_rect().end.y > rule.global_position.y or unlock.get_line_count() != 1:
		_fail("Unlock must fit in the recap column above the separator: unlock %s, column %s, separator %s, lines %d" % [unlock.get_global_rect(), column.get_global_rect(), rule.global_position, unlock.get_line_count()])
	var lower_positions: Dictionary = {}
	for node_name: String in ["GildedRule", "ScoreLedger", "ScoreTotal", "EmberResult", "ChronicleButton", "NewRunButton", "MainMenuButton"]:
		var part: Control = recap.find_child(node_name, true, false)
		lower_positions[node_name] = part.global_position.y
		if not root.get_visible_rect().encloses(part.get_global_rect()):
			_fail("%s must stay in the viewport when the line shows" % node_name)
	return lower_positions

func _capture_states() -> void:
	await process_frame
	await process_frame
	var instance: Node = RUN_SCENE.instantiate()
	root.add_child(instance)
	await process_frame
	await process_frame
	var engine := RunEngine.new()

	var baseline_stats: Dictionary = {
		"enemies_killed": 3,
		"damage_dealt": 300,
		"damage_received": 150,
		"depth": 1,
		"rooms_cleared": 1,
		"bosses_defeated": 0
	}
	var baseline_record: Dictionary = ProgressionStore.record_run_result(ProgressionStore.default_data(), "probe:baseline", baseline_stats)
	var defeat_progression: Dictionary = baseline_record.get("data", {}) as Dictionary
	var defeat_state: Dictionary = _terminal_state(engine, defeat_progression, Vector2i(4, 0), "defeat", 214, 29, {
		"enemies_killed": 61,
		"enemies_slain": 61,
		"rooms_explored": 29,
		"guardians_slain": 2,
		"dragons_slain": ["tharokh", "vyraketh"],
		"dragons_flawless": ["vyraketh"],
		"max_single_hit": 22,
		"max_kills_one_card": 3,
		"killer": {"enemy_type": "frostglass_lancer", "intent_id": "glass_lunge", "damage": 6},
		"damage_dealt": 780,
		"damage_received": 260
	})
	await _capture_player_death_transition(instance, defeat_state)
	defeat_state.erase("_probe_terminal_combat_state")
	await _install_state(instance, defeat_progression, defeat_state)
	var recap: Control = instance.get("_run_end_recap") as Control
	instance.call("_seek_run_end_board_reframe", 1.0)
	_validate_last_light_semantics(instance, recap)
	if recap != null:
		recap.call("seek_presentation", 0.0)
	instance.call("_seek_run_end_board_reframe", 0.0)
	_validate_glow_tracks_death_site(instance, recap, "start")
	await _capture("defeat_pre_engulf.png")
	if recap != null:
		recap.call("seek_presentation", 0.95)
	instance.call("_seek_run_end_board_reframe", 0.55)
	_validate_glow_tracks_death_site(instance, recap, "mid-reframe")
	await _capture("defeat_mid_engulf.png")
	if recap != null:
		recap.call("seek_presentation", float(recap.call("presentation_duration")))
	instance.call("_seek_run_end_board_reframe", 1.0)
	await _capture("defeat_final.png")
	var main_menu_button: Button = recap.find_child("MainMenuButton", true, false) as Button if recap != null else null
	if main_menu_button != null:
		main_menu_button.grab_focus()
	await process_frame
	await _capture("defeat_secondary_focused.png")
	if recap != null:
		recap.call("reset")
		recap.call("set_motion_enabled", false)
		instance.call("_reset_run_end_board_reframe")
		instance.call("_show_run_end_recap", "defeat")
	await create_timer(0.08).timeout
	await _capture("defeat_reduced_motion_final.png")

	var victory_progression: Dictionary = ProgressionStore.load_data()
	var victory_state: Dictionary = _terminal_state(engine, victory_progression, Vector2i(8, 0), "victory", 1200, 66, {
		"rooms_explored": 66,
		"enemies_slain": 140,
		"guardians_slain": 6,
		"dragons_slain": ["tharokh", "vyraketh", "vaeloryx", "iskaldra", "zekarion", "noctyrax"],
		"run_seconds": 3600,
		"enemies_killed": 140,
		"damage_dealt": 1240,
		"damage_received": 310
	})
	await _install_state(instance, victory_progression, victory_state)
	recap = instance.get("_run_end_recap") as Control
	if recap != null:
		recap.call("set_motion_enabled", true)
		recap.call("seek_presentation", float(recap.call("presentation_duration")))
		var victory_new_run: Button = recap.find_child("NewRunButton", true, false) as Button
		var victory_main_menu: Button = recap.find_child("MainMenuButton", true, false) as Button
		if victory_new_run == null or victory_main_menu == null or str(victory_new_run.get_meta("button_variant", "")) != "large" or str(victory_main_menu.get_meta("button_variant", "")) != "large":
			_fail("Victory proof should retain the established large action treatment")
	await _capture("victory_final.png")
	if recap != null:
		var victory_model: Dictionary = recap.call("recap_model")
		if str(victory_model.get("title", "")) != "ESCAPED" or victory_model["score"]["lines"].size() != 5:
			_fail("Victory must score six dragons and the escape bonus")
	var overflow: Dictionary = victory_state.duplicate(true)
	overflow["run_index"] = int(overflow.get("run_index", 0)) + 1
	overflow["run_stats"].merge({"guardians_unscathed": ["craghide", "rimejaw"], "dragons_flawless": overflow["run_stats"]["dragons_slain"].duplicate(), "max_single_hit": 22, "max_kills_one_card": 3, "mystery_rooms_entered": 10, "events_resolved": 8, "max_held_embers": 1200, "defiance_spent": 1, "run_seconds": 2699}, true)
	await _install_state(instance, ProgressionStore.load_data(), overflow)
	recap = instance.get("_run_end_recap") as Control
	if recap != null:
		recap.call("skip_presentation")
		var ledger: Control = recap.find_child("ScoreLedger", true, false)
		var bases: Control = ledger.get_node("ScoreRows")
		var feats: Control = ledger.get_node("FeatRows")
		if ledger is ScrollContainer or ledger.size != Vector2(780, 380) or bases.get_child_count() != 5 or feats.get_child_count() != 10 or feats.position.x != 400:
			_fail("All feats must fit the approved 380/20/380 ledger without scrolling")
		var dragon_detail: Label = feats.get_child(1).get_node("ScoreDetail")
		if dragon_detail.text != "Tharokh, Vyraketh, Vaeloryx +3" or dragon_detail.tooltip_text != dragon_detail.text or dragon_detail.text_overrun_behavior != TextServer.OVERRUN_TRIM_ELLIPSIS:
			_fail("Aggregated Flawless names truncate with ellipsis and preserve the full tooltip")
	await _capture("victory_overflow_final.png")

	# The brief separately asks for two feats; keep that fixture as well as the
	# approved HTML's three-feat, 567-point state above.
	var two_feats: Dictionary = defeat_state.duplicate(true)
	two_feats["run_stats"]["max_single_hit"] = 0
	two_feats["run_index"] = int(two_feats.get("run_index", 0)) + 1
	await _install_state(instance, ProgressionStore.load_data(), two_feats)
	recap = instance.get("_run_end_recap") as Control
	instance.call("_seek_run_end_board_reframe", 1.0)
	if recap != null:
		recap.call("skip_presentation")
		if recap.call("recap_model")["score"]["feats"].size() != 2:
			_fail("Two-feat defeat fixture must have exactly two feats")
	await _capture("defeat_two_feats.png")
	var recovery_profile: Dictionary = ProgressionStore.load_data()
	recovery_profile["run_counter"] = int(ProgressionStore.recovery_marker(recovery_profile).get("available_run", 1)) - 1
	var next_run: Dictionary = engine.create_new_run(RECOVERY_PROOF_SEED, ProgressionStore.prepare_for_new_run(recovery_profile))
	var recovery_coord: Vector2i = engine.call("_recovery_coord_for_run", next_run)
	var recovery_room: Dictionary = engine.room_metadata(next_run, recovery_coord)
	if not bool(recovery_room.get("recovery_marker", false)) or int(recovery_room.get("recovery_amount", 0)) != 214:
		_fail("Next section-map run must stage all lost Embers at its mapped recovery room")

	var hearth: Dictionary = engine.create_new_run(EMBER_HEARTH_PROOF_SEED, ProgressionStore.load_data())
	var hearth_coord: Vector2i = engine.available_moves(hearth)[0]
	var hearth_key: String = _room_key(hearth_coord)
	hearth["rooms"][hearth_key]["type"] = "campfire"
	hearth = engine.move_to_room(hearth, hearth_coord)
	hearth = engine.set_held_embers(hearth, 214)
	ProgressionStore.save_data(hearth["progression"])
	instance.set("_progression", hearth["progression"].duplicate(true))
	instance.call("_load_run_state", hearth)
	instance.call("_close_dialogue")
	await instance.call("_on_campfire_embrace_pressed")
	await process_frame
	recap = instance.get("_run_end_recap") as Control
	if recap != null:
		recap.call("set_motion_enabled", false)
		var embrace_model: Dictionary = recap.call("recap_model")
		if str(embrace_model.get("title", "")) != "WITHDRAWN" or not str(embrace_model.get("cause", "")).contains("Ember Hearth"):
			_fail("Embrace must present the approved WITHDRAWN copy")
		for property: String in ["stats_label", "loadout_button", "grimoire_button", "menu_button"]:
			if (instance.get(property) as Control).is_visible_in_tree():
				_fail("WITHDRAWN must hide the top-right HUD: %s" % property)
	await _capture("embrace_final.png")

	instance.queue_free()
	await process_frame
	print(ProjectSettings.globalize_path(_output_dir))
	if DisplayServer.get_name() == "headless":
		print("RUN END RECAP PROOF: HEADLESS ASSERTIONS ONLY; NO SCREENSHOTS")
	print("RUN END RECAP: %s" % ("FAIL" if _failed else "PASS"))
	quit(1 if _failed else 0)

func _capture_player_death_transition(instance: Node, terminal_state: Dictionary) -> void:
	var after_combat: Dictionary = (terminal_state.get("_probe_terminal_combat_state", {}) as Dictionary).duplicate(true)
	if after_combat.is_empty():
		_fail("Lethal-transition proof should retain the terminal combat state")
		return
	var death_tile: Vector2i = (terminal_state.get("current_room_layout", {}) as Dictionary).get("player_start", Vector2i(-1, -1))
	var after_player: Dictionary = (after_combat.get("player", {}) as Dictionary).duplicate(true)
	after_player["hp"] = 0
	after_combat["player"] = after_player
	var before_combat: Dictionary = after_combat.duplicate(true)
	var before_player: Dictionary = after_player.duplicate(true)
	before_player["hp"] = maxi(18, int(before_player.get("max_hp", 18)))
	before_combat["player"] = before_player
	var living_run: Dictionary = terminal_state.duplicate(true)
	living_run["mode"] = "combat"
	living_run["game_over"] = false
	living_run["victory"] = false
	living_run["player_hp"] = int(before_player.get("hp", 18))
	living_run["combat_state"] = before_combat
	instance.call("_load_run_state", living_run)
	instance.call("_close_dialogue")
	await process_frame
	await process_frame
	var board: Control = instance.get_node("BoardUnderlay/CombatBoard") as Control
	var living_player_found: bool = false
	for unit_var: Variant in board.call("_visible_units") as Array:
		if typeof(unit_var) == TYPE_DICTIONARY and str((unit_var as Dictionary).get("role", "")) == "player":
			living_player_found = true
	if not living_player_found:
		_fail("Lethal-transition proof should begin with the living player rendered")
	await _capture("defeat_player_living.png")
	var death_presentation: Dictionary = instance.call("_death_hold_presentation", before_combat, after_combat, {}) as Dictionary
	var death_units: Array = death_presentation.get("death_animation_units", []) as Array
	if death_units.size() != 1:
		_fail("Lethal transition should produce exactly one player death presentation unit")
	else:
		var death_unit: Dictionary = (death_units[0] as Dictionary).duplicate(true)
		if str(death_unit.get("role", "")) != "player" or death_unit.get("pos", Vector2i(-1, -1)) != death_tile:
			_fail("Player collapse should remain on the terminal death tile")
		if not bool(board.call("_unit_uses_cutout", death_unit)):
			_fail("Player collapse proof should use the current protagonist cutout")
		var native_rect := Rect2(Vector2(120.0, 80.0), Vector2(255.0, 255.0))
		if not (board.call("_death_animation_render_rect", death_unit, native_rect) as Rect2).is_equal_approx(native_rect):
			_fail("Cutout death proof should bypass procedural squash/stretch")
		instance.call("_render_board_state", after_combat, death_presentation)
		var deadline: int = Time.get_ticks_msec() + DEATH_POSE_TIMEOUT_MS
		var headless: bool = DisplayServer.get_name() == "headless"
		if headless and OS.get_cmdline_user_args().has("--force-death-pose-jump"):
			process_frame.connect(board.present_hero_defeat_phase.bind({"clip": "death", "phase": 1.0}), CONNECT_ONE_SHOT)
		var last_draw: Dictionary = {}
		var remember_draw: Callable = func() -> void:
			last_draw["cutout"] = board.protagonist_animation_snapshot()
		if not headless: RenderingServer.frame_post_draw.connect(remember_draw)
		# The renderer receives the impact pose synchronously, before its first draw.
		var submitted: Dictionary = board.protagonist_animation_snapshot()
		if submitted.get("clip") != "death" or submitted.get("phase") != 0.0 or int(submitted.get("texture_id", 0)) == 0:
			_fail("Player cutout should submit the death pose at phase zero")
		var previous_phase: float = 0.0
		var shown_phase: float = 0.0
		var interior_samples: int = 0
		var max_gap: float = 0.0
		var fall_images: Dictionary = {}
		for frame_spec: Dictionary in [
			{"phase": 0.20, "file": "defeat_player_death_early.png"},
			{"phase": 0.60, "file": "defeat_player_death_mid.png"},
			{"phase": 1.0, "file": "defeat_player_death_final.png"},
		]:
			var target_phase: float = float(frame_spec["phase"])
			# Retain the pair across targets in case one frame crosses both.
			while shown_phase < target_phase and Time.get_ticks_msec() < deadline:
				await process_frame
				var cutout: Dictionary = board.protagonist_animation_snapshot() if headless else last_draw.get("cutout", {})
				if cutout.get("clip") != "death" or int(cutout.get("texture_id", 0)) == 0: continue
				var sampled_phase: float = float(cutout.get("phase", -1.0))
				if sampled_phase == shown_phase: continue
				if not (sampled_phase > shown_phase and sampled_phase <= 1.0):
					_fail("Player cutout death samples should advance in order")
					continue
				previous_phase = shown_phase
				shown_phase = sampled_phase
				max_gap = maxf(max_gap, shown_phase - previous_phase)
				if shown_phase < 1.0: interior_samples += 1
			var bracketed: bool = previous_phase <= target_phase and target_phase <= shown_phase
			var phase_ok: bool = shown_phase == 1.0 if target_phase == 1.0 else bracketed
			print("RECAP PLAYER DEATH target_phase=%.2f previous_phase=%.4f shown_phase=%.4f" % [target_phase, previous_phase, shown_phase])
			if not phase_ok:
				_fail("Player cutout should bracket the requested death phase and reach the exact final pose")
			var rendered_death_units: Array = board.call("_death_animation_units_from_presentation") as Array
			if rendered_death_units.size() != 1 or str((rendered_death_units[0] as Dictionary).get("role", "")) != "player":
				_fail("CombatBoard should render the lethal player through its cutout collapse path")
			elif (rendered_death_units[0] as Dictionary).get("pos", Vector2i(-1, -1)) != death_tile:
				_fail("Rendered player death frame should not drift from the eventual ember tile")
			await _capture(str(frame_spec["file"]), true, fall_images)
		if not headless: RenderingServer.frame_post_draw.disconnect(remember_draw)
		var continuous: bool = interior_samples >= MIN_INTERIOR_DEATH_SAMPLES and max_gap <= MAX_DEATH_SAMPLE_GAP
		print("RECAP PLAYER FALL %s interior_samples=%d max_gap=%.4f" % ["PASS" if continuous else "FAIL", interior_samples, max_gap])
		if not continuous:
			_fail("Player cutout fall should show at least two interior samples with no sample gap greater than 0.35")
		# Keep resize and PNG encoding off the live fall's frame clock.
		for filename: String in fall_images:
			_save_capture(filename, fall_images[filename])

func _validate_glow_tracks_death_site(instance: Node, recap: Control, stage: String) -> void:
	if recap == null:
		_fail("%s glow proof should have a recap overlay" % stage)
		return
	var glow_site: Vector2 = recap.call("glow_site_normalized") as Vector2
	var projected_death_site: Vector2 = instance.call("_run_end_death_site_normalized") as Vector2
	if glow_site.distance_to(projected_death_site) > 0.008:
		_fail("%s Last Light glow should remain anchored to the projected ember tile" % stage)

func _install_state(instance: Node, progression: Dictionary, state: Dictionary) -> void:
	ProgressionStore.save_data(progression)
	instance.set("_progression", progression.duplicate(true))
	instance.call("_load_run_state", state)
	await process_frame
	await process_frame
	var recap: Control = instance.get("_run_end_recap") as Control
	if recap == null or not recap.visible:
		_fail("Terminal state should display the recap overlay")
	var board: Control = instance.get_node("BoardUnderlay/CombatBoard") as Control
	if board == null or not board.visible:
		_fail("Terminal state should keep the final tactical room visible")

func _validate_last_light_semantics(instance: Node, recap: Control) -> void:
	if recap == null:
		return
	var model: Dictionary = recap.call("recap_model") as Dictionary
	var title: Label = recap.find_child("OutcomeTitle", true, false) as Label
	if title == null or title.text not in ["SLAIN", "FALLEN"] or title.get_theme_font("font") != load("res://fonts/LabyrinthCrumble-Display.tres") or title.get_theme_font_size("font_size") != 112:
		_fail("Defeat uses the seeded title in the approved 112px Display face")
	var column: Control = recap.find_child("OutcomeRecap", true, false) as Control
	if column == null or column.position != Vector2(1010, 82) or column.size.x != 780:
		_fail("Recap right column must use the approved 1920x1080 coordinates")
	var scored: Dictionary = model.get("score", {})
	if int(scored.get("total", 0)) != 567 or scored.get("feats", []).size() != 3:
		_fail("Approved mockup fixture must total 567 with its three depicted feats")
	var ledger: Control = recap.find_child("ScoreRows", true, false) as Control
	if ledger == null or ledger.get_child_count() != 7:
		_fail("Mockup fixture must show four base rows and three feat rows")
	var chronicle: Button = recap.find_child("ChronicleButton", true, false) as Button
	if chronicle == null or chronicle.disabled or chronicle.get_parent() != column:
		_fail("Chronicle is a live link in the recap column")
	var primary: Button = recap.find_child("NewRunButton", true, false) as Button
	if primary == null or primary.text != "Rise Again":
		_fail("Primary action retains its node id and approved label")
	if not bool(model.get("new_best_score", false)):
		_fail("Mockup fixture must prove NEW BEST")
	var board: Control = instance.get_node("BoardUnderlay/CombatBoard") as Control
	var ember_snapshot: Dictionary = board.call("death_site_embers_snapshot") as Dictionary
	var death_tile: Vector2i = (instance.get("_run_state") as Dictionary).get("current_room_layout", {}).get("player_start", Vector2i(-1, -1))
	if ember_snapshot.get("tile", Vector2i(-1, -1)) != death_tile or not ember_snapshot.get("texture", null) is Texture2D:
		_fail("Defeat proof should leave raster embers grounded on the exact death tile")
	var ember_rect: Rect2 = ember_snapshot.get("rect", Rect2()) as Rect2
	var tile_width: float = float(ember_snapshot.get("tile_width", 0.0))
	if ember_rect.size.x > tile_width * 0.40:
		_fail("Death-site embers should fit within the board tile footprint")
	for unit_var: Variant in board.call("_visible_units") as Array:
		if typeof(unit_var) == TYPE_DICTIONARY and str((unit_var as Dictionary).get("role", "")) == "player":
			_fail("Terminal defeat board should remove the dead player before leaving embers")
	var centered_site: Vector2 = instance.call("_run_end_death_site_normalized") as Vector2
	var fixed_window: Vector2 = recap.call("death_site_normalized") as Vector2
	if centered_site.distance_to(fixed_window) > 0.008:
		_fail("The translated death tile should settle beneath the fixed Umbra window (tile %s, window %s)" % [centered_site, fixed_window])
	_validate_glow_tracks_death_site(instance, recap, "settled")

func _terminal_state(engine: RunEngine, progression: Dictionary, coord: Vector2i, outcome: String, held_embers: int, cleared_rooms: int, run_stats: Dictionary) -> Dictionary:
	var state: Dictionary = engine.create_new_run(8841 + held_embers * 3 + coord.x, progression)
	var rooms: Dictionary = (state.get("rooms", {}) as Dictionary).duplicate(true)
	var marked: int = 0
	for room_key_var: Variant in rooms.keys():
		if marked >= cleared_rooms:
			break
		var room_var: Variant = rooms[room_key_var]
		if typeof(room_var) != TYPE_DICTIONARY:
			continue
		var candidate: Dictionary = (room_var as Dictionary).duplicate(true)
		if int(candidate.get("depth", 0)) <= 0 or str(room_key_var) == _room_key(coord):
			continue
		candidate["visited"] = true
		candidate["cleared"] = true
		rooms[room_key_var] = candidate
		marked += 1
	var room: Dictionary = engine.room_metadata(state, coord).duplicate(true)
	room["revealed"] = true
	room["visited"] = true
	room["cleared"] = false
	room["section_index"] = 2 if outcome == "defeat" else 5
	room["map_step"] = 7 if outcome == "defeat" else 12
	var section_index: int = int(room["section_index"])
	if section_index < state["map_sections"].size():
		state["map_sections"][section_index]["boss_id"] = "iskaldra" if outcome == "defeat" else "noctyrax"
		state["map_sections"][section_index]["room_count"] = 11 if outcome == "defeat" else 12
	if outcome == "victory":
		room["type"] = "boss"
	rooms[_room_key(coord)] = room
	state["rooms"] = rooms
	state["current_room"] = coord
	state["run_stats"] = CombatEngine.normalized_run_stats(run_stats)
	var layout: Dictionary = engine.call("_combat_layout_for_room", room, Vector2i(1, 0), state)
	var combat := CombatEngine.new()
	var combat_state: Dictionary = combat.create_combat(int(state.get("seed", 0)), layout, engine.call("_player_snapshot", state) as Dictionary)
	combat_state["run_stats"] = CombatEngine.normalized_run_stats(run_stats)
	if outcome == "defeat":
		var player: Dictionary = (combat_state.get("player", {}) as Dictionary).duplicate(true)
		player["hp"] = 0
		combat_state["player"] = player
	else:
		var enemies: Array = (combat_state.get("enemies", []) as Array).duplicate(true)
		for index: int in range(enemies.size()):
			var enemy: Dictionary = (enemies[index] as Dictionary).duplicate(true)
			enemy["hp"] = 0
			enemies[index] = enemy
		combat_state["enemies"] = enemies
	state["mode"] = "combat"
	state["combat_state"] = combat_state
	state["held_embers"] = held_embers
	state["unbanked_embers"] = held_embers
	state["_probe_terminal_combat_state"] = combat_state.duplicate(true)
	state = engine.finish_combat(state, combat_state)
	state["mode"] = outcome
	state["victory"] = outcome == "victory"
	# Keep this established recap proof after the new heirloom decision; the
	# unanswered prompt has its own opening_boon_probe.gd proof contract.
	state = preload("res://scripts/opening_boon_rules.gd").leave_heirloom(state, "")
	state["game_over"] = outcome == "defeat"
	state["held_embers"] = held_embers
	state["unbanked_embers"] = held_embers
	state["run_stats"] = CombatEngine.normalized_run_stats(run_stats)
	state["progression"] = progression.duplicate(true)
	return state

func _requested_resolution() -> Vector2i:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--resolution="):
			continue
		var value: String = argument.trim_prefix("--resolution=").to_lower()
		var parts: PackedStringArray = value.split("x", false)
		if parts.size() == 2:
			var width: int = int(parts[0])
			var height: int = int(parts[1])
			if width >= 640 and height >= 360:
				return Vector2i(width, height)
	return Vector2i(1920, 1080)

func _configure_window(resolution: Vector2i) -> void:
	root.content_scale_size = resolution
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.size = resolution
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(resolution)

func _capture(filename: String, current_frame: bool = false, deferred_images: Variant = null) -> void:
	if not current_frame:
		await process_frame
		await process_frame
	var instance: Node = root.get_node_or_null("RunScene")
	var recap: Control = instance.get("_run_end_recap") as Control if instance != null else null
	if recap != null and recap.visible and not _depth_unlock_only:
		_validate_score_geometry(recap)
	if DisplayServer.get_name() == "headless":
		return
	if _depth_unlock_only:
		await RenderingServer.frame_post_draw
	var image: Image = root.get_viewport().get_texture().get_image()
	if deferred_images is Dictionary:
		deferred_images[filename] = image
		return
	_save_capture(filename, image)

func _save_capture(filename: String, image: Image) -> void:
	if image.get_width() != _resolution.x or image.get_height() != _resolution.y:
		# macOS exposes the Retina backing texture even though content_scale_size is
		# the requested logical proof viewport. Preserve that Metal render and
		# downsample it to the exact review resolution.
		image.resize(_resolution.x, _resolution.y, Image.INTERPOLATE_LANCZOS)
	var error: Error = image.save_png("%s/%s" % [_output_dir, filename])
	if error != OK:
		_fail("Could not save %s" % filename)

func _validate_score_geometry(recap: Control) -> void:
	var column: Control = recap.find_child("OutcomeRecap", true, false)
	if column == null or not column.global_position.is_equal_approx(Vector2(1010, 82)) or not is_equal_approx(column.get_global_rect().size.x, 780):
		_fail("Every outcome must keep the recap at viewport x=1010, width=780")
	for node_name: String in ["ScoreRows", "FeatRows"]:
		var rows: Control = recap.find_child(node_name, true, false)
		for row: Control in rows.get_children():
			var label: Label = row.get_node("ScoreLabel")
			var detail: Label = row.get_node("ScoreDetail")
			var value: Label = row.get_node("ScorePoints")
			if detail.has_node("DragonName0"):
				preload("res://tests/ui10/fixture.gd").assert_dragons(recap, _assert_dragon_geometry)
				continue
			if detail.get_global_rect().position.x < label.get_global_rect().end.x or detail.get_global_rect().end.x > value.get_global_rect().position.x or value.get_global_rect().end.x > row.get_global_rect().end.x:
				_fail("Score detail overlaps a label, value or next column: %s" % label.text)
			if not detail.has_node("DragonName0") and (not detail.clip_text or detail.text_overrun_behavior != TextServer.OVERRUN_TRIM_ELLIPSIS or detail.tooltip_text != detail.text):
				_fail("Score details must truncate with ellipsis and a full tooltip: %s" % label.text)

func _assert_dragon_geometry(condition: bool, message: String) -> void:
	if not condition: _fail(message)

func _room_key(coord: Vector2i) -> String:
	return "%d,%d" % [coord.x, coord.y]

func _clear_probe_output(output_dir: String) -> void:
	_clear_probe_output_absolute(ProjectSettings.globalize_path(output_dir))

func _clear_probe_output_absolute(absolute_dir: String) -> void:
	var dir := DirAccess.open(absolute_dir)
	if dir == null:
		return
	dir.list_dir_begin()
	while true:
		var entry: String = dir.get_next()
		if entry.is_empty():
			break
		if entry in [".", ".."]:
			continue
		var child_path: String = absolute_dir.path_join(entry)
		if dir.current_is_dir():
			_clear_probe_output_absolute(child_path)
			DirAccess.remove_absolute(child_path)
		else:
			DirAccess.remove_absolute(child_path)
	dir.list_dir_end()

func _fail(message: String) -> void:
	_failed = true
	push_error(message)
	print("TEST RESULT: FAIL %s" % message)
