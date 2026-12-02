extends SceneTree

const Cases = preload("res://tools/fel71/cases.gd")
const Round2 = preload("res://tools/fel71/round2_cases.gd")
const Round3 = preload("res://tools/fel71/round3_cases.gd")
const Motion = preload("res://scripts/protagonist_cutout/motion.gd")
const ParallelRuntime = preload("res://scripts/parallel_runtime.gd")
const Progression = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const SIZE := Vector2i(1920, 1080)
const CASE_TIMEOUT_SECONDS: float = 15.0
const HOLD_SECONDS: float = 0.35
const FRAME_TOLERANCE: float = 0.05
const POINTER_HOLD_SAMPLE_USEC: int = 150000

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	root.content_scale_size = SIZE
	root.size = SIZE
	Progression.set_storage_path("user://fel71_progression.json")
	Progression.set_run_storage_path("user://fel71_run.save")
	Settings.set_storage_path("user://fel71_settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["display_mode"] = "windowed"
	Settings.save_settings(settings)
	if DisplayServer.get_name() == "headless":
		process_frame.connect(_headless_draw_boundary)
	_run.call_deferred()

func _headless_draw_boundary() -> void:
	RenderingServer.frame_post_draw.emit()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var selected: PackedStringArray = PackedStringArray(Cases.CASES)
	selected.append_array(PackedStringArray(Round2.LABELS))
	selected.append_array(PackedStringArray(Round3.LABELS))
	var index: int = args.find("--case")
	if index >= 0: selected = args[index + 1].split(",")
	var ok: bool = true
	for label: String in selected:
		var passed: bool
		if label in Round3.LABELS:
			passed = await Round3.run(self, label)
		else:
			passed = await Round2.run(self, label) if label in Round2.LABELS else await _exercise(label)
		ok = ok and passed
	quit(0 if ok else 1)

func _exercise(label: String) -> bool:
	Progression.clear_saved_run()
	Progression.save_data(Progression.default_data())
	var instance: Node = load("res://scenes/run_scene.tscn").instantiate()
	root.add_child(instance)
	current_scene = instance
	await process_frame
	var fixture: Dictionary = Cases.build(label)
	var reduced: bool = label == "reduced_motion"
	var lethal: bool = label != "nonlethal"
	var resolved: Dictionary = Cases.resolve(fixture)
	if not resolved.is_empty():
		var after: Dictionary = resolved["state"]
		print("FIXTURE %s hp=%d shock=%d killer=%s steps=%s" % [
			label, after["player"]["hp"], after["player"].get("shock", 0), str(after["run_stats"].get("killer", {})),
			(resolved.get("steps", []) as Array).map(func(step: Dictionary) -> Variant: return step.get("kind"))])
		if (int(after["player"]["hp"]) == 0) != lethal:
			print("FEL71 %s FAIL resolver fixture did not reach the expected Health" % label)
			await _release(instance)
			return false
	Cases.install(instance, fixture, reduced)
	await process_frame
	await process_frame
	var router: Node = root.get_node("InputRouter")
	if label == "pointer_refresh":
		router.call("set_forced_state_for_test", "controller", "steam_deck")
		await process_frame
		await process_frame
	Cases.start(instance, fixture)
	var started: int = Time.get_ticks_usec()
	var death_started: int = -1
	var last_pose: int = -1
	var previous_sample: int = -1
	var impact_gap: float = 0.0
	var final_gap: float = 0.0
	var last_phase: float = -1.0
	var first_phase: float = -1.0
	var frames: int = 0
	var first_tile := Vector2i(-1, -1)
	var last_hp: int = int(fixture["hp"])
	var hit: bool = false
	var continuous: bool = true
	var bar_monotonic: bool = true
	var lethal_number_seen: bool = false
	var bar_started_fade: bool = false
	var last_bar: float = -1.0
	var pointer_refresh_triggered: bool = false
	var last_caption: String = ""
	var last_visible_body_frame: int = -1
	var caption_at_body: String = ""
	var recap: Control = instance.get("_run_end_recap")
	var board: Control = instance.get("board_view")
	while not recap.visible and Time.get_ticks_usec() - started < CASE_TIMEOUT_SECONDS * 1000000.0:
		await process_frame
		if recap.visible or (label == "last_door" and (instance.get("_run_state") as Dictionary).get("mode") == "room"): break
		var player: Dictionary = (board.get("combat_state") as Dictionary).get("player", {})
		var shown: Dictionary = board.call("protagonist_animation_snapshot")
		last_hp = int(player.get("hp", 1))
		if not lethal:
			hit = hit or (shown.get("clip") == "hit" and last_hp < int(fixture["hp"]))
			if not bool(instance.get("_animation_lock")): break
			continue
		if last_hp > 0 and death_started < 0: continue
		var stranded_quick_wits: bool = label == "quick_wits" and last_hp == 0 and not bool(instance.get("_animation_lock"))
		var now: int = Time.get_ticks_usec()
		if death_started < 0: death_started = now
		var drawn: bool = false
		var alpha: float = 0.0
		var bar_alpha: float = 0.0
		var tile := Vector2i(-1, -1)
		for unit: Dictionary in board.call("_visible_units"):
			if unit.get("key") == "player":
				tile = unit["pos"]
				alpha = (board.call("_death_animation_render_tint", unit) as Color).a if unit.get("death_animation", false) else 1.0
				drawn = alpha > 0.0 and bool(board.call("_dying_unit_is_visible", unit))
				if drawn:
					bar_alpha = float(board.call("_health_bar_owner_alpha", unit)) * float(board.call("_plate_opacity", unit))
		var shown_presentation: Dictionary = board.get("presentation")
		for popup: Dictionary in shown_presentation.get("floating_texts", []):
			if popup.get("reaction_actor_key") == "player" and popup.get("kind") == "damage":
				lethal_number_seen = true
		var clip: String = str(shown.get("clip", "none"))
		var phase: float = float(shown.get("phase", -1.0))
		last_caption = (instance.get("action_banner") as Label).text
		if drawn:
			last_visible_body_frame = frames
			caption_at_body = last_caption
		if frames > 0:
			if bar_alpha < last_bar and not is_equal_approx(bar_alpha, last_bar): bar_started_fade = true
			if bar_started_fade and bar_alpha > last_bar and not is_equal_approx(bar_alpha, last_bar): bar_monotonic = false
		last_bar = bar_alpha
		if label == "pointer_refresh" and last_pose >= 0 and now - last_pose >= POINTER_HOLD_SAMPLE_USEC and not pointer_refresh_triggered:
			pointer_refresh_triggered = true
			router.call("set_forced_state_for_test", "pointer", "steam_deck")
		if label in ["capacitor_arc", "fire_entry", "quick_wits", "pointer_refresh", "continued_checkpoint", "continued_legacy_checkpoint"] or not OS.get_cmdline_user_args().has("--quiet"):
			print("TRACE %s frame=%03d t=%.4f clip=%s phase=%.5f drawn=%s alpha=%.3f bar_alpha=%.5f tile=%s hp=%d caption=%s" % [
				label, frames, (now - death_started) / 1000000.0, clip, phase, drawn, alpha, bar_alpha, tile, last_hp, last_caption])
		if frames == 0:
			first_phase = phase
			first_tile = player.get("pos", Vector2i(-1, -1))
		continuous = continuous and clip == "death" and drawn and is_equal_approx(alpha, 1.0) and phase >= last_phase and tile == first_tile
		if frames == 1: impact_gap = (now - previous_sample) / 1000000.0
		if clip == "death" and is_equal_approx(phase, 1.0) and last_pose < 0:
			last_pose = now
			if previous_sample >= 0: final_gap = (now - previous_sample) / 1000000.0
		previous_sample = now
		last_phase = phase
		frames += 1
		if stranded_quick_wits: break
	var hold: float = (Time.get_ticks_usec() - last_pose) / 1000000.0 if last_pose >= 0 else -1.0
	var fall: float = (last_pose - death_started) / 1000000.0 if last_pose >= 0 else -1.0
	var terminal: Dictionary = instance.get("_run_state")
	var stats: Dictionary = terminal.get("run_stats", {})
	if label in ["quick_wits", "continued_checkpoint", "continued_legacy_checkpoint", "fire_entry", "pointer_refresh"]:
		print("ROUTE %s mode=%s combat_hp=%s last_body_frame=%d body_caption=%s final_caption=%s refresh=%s" % [
			label, terminal.get("mode"), terminal.get("combat_state", {}).get("player", {}).get("hp", terminal.get("player_hp")),
			last_visible_body_frame, caption_at_body, last_caption, pointer_refresh_triggered])
	var killer: Dictionary = stats.get("killer", {})
	var simultaneous_kill: bool = label in ["last_enemy_burst", "enemy_death_burst"]
	var victims: int = int(stats.get("enemies_killed", 0))
	var expected_killer: String = fixture["expected_killer"]
	var correct_source: bool = expected_killer.is_empty() or killer.get("source_kind") == expected_killer or killer.get("cause") == expected_killer
	var start_ok: bool = is_equal_approx(first_phase, 1.0) if reduced else first_phase >= 0.0 and first_phase <= FRAME_TOLERANCE
	var duration: float = float(Motion.CLIP_SPECS["death"]["duration"])
	# The first visible sample and the first sampled phase 1 are bounded by
	# their adjacent frame gaps. A missed frame may delay the observation.
	var timing_ok: bool = fall >= duration - FRAME_TOLERANCE and fall <= duration + maxf(FRAME_TOLERANCE, impact_gap + final_gap)
	if reduced: timing_ok = is_zero_approx(fall)
	var ok: bool
	if lethal:
		var reached_end: bool = terminal.get("mode") == "defeat" and recap.visible
		if label == "last_door":
			var controller: Variant = instance.get("_hero_defeat")
			var retired: bool = controller == null or not controller.active()
			reached_end = terminal.get("mode") == "room" and terminal.get("current_room") == Cases.RETREAT_ROOM and int(terminal.get("player_hp", 0)) == 1 and not recap.visible and retired
			print("ROUTE last_door mode=%s hp=%d controller_retired=%s recap=%s" % [terminal.get("mode"), terminal.get("player_hp"), retired, recap.visible])
		var impact_ok: bool = label not in ["quick_wits", "continued_checkpoint", "continued_legacy_checkpoint"] or lethal_number_seen
		ok = reached_end and continuous and start_ok and timing_ok and hold >= HOLD_SECONDS and impact_ok and bar_monotonic and bar_started_fade and is_zero_approx(last_bar) and correct_source and (label != "pointer_refresh" or pointer_refresh_triggered) and (not simultaneous_kill or victims == 1)
		print("FEL71 %s %s frames=%d first_phase=%.5f fall=%.4f hold=%.4f recap=%s killer=%s cause=%s enemies_killed=%d bar_monotonic=%s bar_faded=%s final_bar=%.5f lethal_number=%s" % [
			label, "PASS" if ok else "FAIL", frames, first_phase, fall, hold, recap.visible, killer.get("source_kind", ""), killer.get("cause", ""), victims, bar_monotonic, bar_started_fade, last_bar, lethal_number_seen])
	else:
		ok = hit and last_hp > 0 and not recap.visible
		print("FEL71 %s %s hit=%s hp=%d recap=%s" % [label, "PASS" if ok else "FAIL", hit, last_hp, recap.visible])
	if label == "pointer_refresh": router.call("clear_forced_state_for_test")
	await _release(instance)
	return ok

func _release(instance: Node) -> void:
	current_scene = null
	instance.queue_free()
	await process_frame
