extends SceneTree
## Checkpoint setup is isolated. All measured actions use the fel-20 viewport driver.

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const RecentEvents = preload("res://scripts/recent_event_store.gd")
const Persistence = preload("res://scripts/run_persistence.gd")
const Inputs = preload("../fel20/input_driver.gd")
const Screens = preload("../fel20/screens.gd")
const Media = preload("../fel20/media.gd")
const Witness = preload("observations.gd")
const Fixtures = preload("fixtures.gd")

const SIZE := Vector2i(1920, 1080)
const FPS: int = 60
const SETUP_FRAMES: int = 4
const SETUP_LIMIT_MS: int = 20000
const DIALOGUE_TAP_INTERVAL_MS: int = 250
const TAKE_LIMIT_MS: int = 15000
const NATIVE_TAIL_MS: int = 500
const DEFAULT_CASES := ["map_prebattle", "start", "event", "board", "reach_exit", "event_continue", "start_tall"]
const TEARDOWN_CASES := {
	"preview_out": "start_tall", "room_out": "board", "room_in": "board",
	"board_slide": "start", "event_close": "event_continue",
}
const TALL_BOARD_Y: float = 520.0
const DOSSIER_RETARGET_STEP: float = 0.12
const TEARDOWN_DRAIN_FRAMES: int = 36
const TRANSFORM_TOLERANCE_PX: float = 2.0
const LARGE_BAKE_FIXTURES := [Vector2i(4518, 2362), Vector2i(9036, 4722)]
const QUIT_CASES := [
	["map_prebattle", "room_out"], ["event", "room_out"], ["board", "room_out"],
	["board", "room_in"], ["reach_exit", "room_out"], ["reach_exit", "room_in"],
	["start", "preview_out"], ["start", "room_in"],
]
const RELEASE_EVIDENCE := "evidence.json"

class ProbePacing extends "res://scripts/combat_pacing.gd":
	# --fixed-fps drives scene timers and tweens. The sampled door uses this
	# clock so the same headless frames also exercise all eight images.
	func presentation_usec() -> int:
		return roundi(float(Engine.get_process_frames()) * 1000000.0 / FPS)

class TeardownLog extends Logger:
	var errors: int = 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != Logger.ERROR_TYPE_WARNING: errors += 1

var output: String
var checkpoints: String
var native: bool
var selected: String
var release_dir: String
var build: String
var count: int = 0
var failures: int = 0
var observations: Dictionary
var prior: Dictionary
var inputs
var screens
var recorder: AudioEffectRecord

func _initialize() -> void:
	Runtime.apply_from_environment()
	output = OS.get_environment("FEL27_OUTPUT")
	checkpoints = OS.get_environment("FEL27_CHECKPOINTS")
	selected = OS.get_environment("FEL27_CASE")
	release_dir = OS.get_environment("FEL27_RELEASE_EVIDENCE")
	build = OS.get_environment("FEL27_BUILD")
	native = DisplayServer.get_name() != "headless"
	root.mode = Window.MODE_WINDOWED
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = SIZE
	root.size = SIZE
	Engine.max_fps = FPS
	call_deferred("_run")

func _run() -> void:
	if output.is_empty() or checkpoints.is_empty() or (native and selected.is_empty()):
		_fail("set FEL27_OUTPUT and FEL27_CHECKPOINTS (and FEL27_CASE for native)")
		return
	if not release_dir.is_empty():
		var evidence: Variant = JSON.parse_string(FileAccess.get_file_as_string(release_dir.path_join(RELEASE_EVIDENCE)))
		if not evidence is Dictionary:
			_fail("missing release evidence in " + release_dir)
			return
		prior = evidence
	if native:
		recorder = AudioEffectRecord.new()
		recorder.format = AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(AudioServer.get_bus_index("Master"), recorder)
	inputs = Inputs.new(root)
	screens = Screens.new(self, inputs)
	var cases: Array = DEFAULT_CASES if selected.is_empty() else [selected]
	if selected in ["reward_exit", "continue"]: cases = []
	for label: String in cases:
		for reduced: bool in ([false] if native else [false, true]):
			if not await _take(label, reduced): return
	if not native and selected in ["", "continue"]:
		if not await _title_continue(): return
	if not native and selected == "reward_exit":
		if not await _take("reward_exit", false, "", "reward_exit"): return
	elif not native and selected.is_empty():
		for check: Array in QUIT_CASES:
			if not await _take(check[0], false, check[1]): return
		if build != "release":
			for phase: String in TEARDOWN_CASES:
				if not await _take(TEARDOWN_CASES[phase], false, "", phase): return
			if not await _take("reward_exit", false, "", "reward_exit"): return
	var file := FileAccess.open(output.path_join(RELEASE_EVIDENCE), FileAccess.WRITE)
	if file == null:
		_fail("cannot write evidence")
		return
	file.store_string(JSON.stringify(observations, "\t") + "\n")
	file.close()
	print("FEL27 %s cases=%d" % ["PASS" if failures == 0 else "FAIL", count])
	quit(0 if failures == 0 else 1)

func _take(test_case: String, reduced: bool, quit_at: String = "", teardown_at: String = "") -> bool:
	var label: String = "start" if test_case == "start_tall" else test_case
	var key: String = test_case + ("_reduced" if reduced else "")
	if not quit_at.is_empty(): key += "_quit_" + quit_at
	if not teardown_at.is_empty(): key += "_teardown_" + teardown_at
	var profile: String = output.path_join(key)
	if not await _load_profile(profile, label, reduced): return false
	var scene: Node = current_scene
	var input: Dictionary = await _find_input(scene, label)
	if input.is_empty():
		_fail("source input for %s missing on %s" % [key, screens.screen()])
		return false
	if root.get_visible_rect().size != Vector2(SIZE):
		_fail("unexpected viewport " + str(root.get_visible_rect().size))
		return false
	inputs.prepare(input)
	for frame: int in SETUP_FRAMES: await _frame()
	if test_case == "start_tall":
		_stage_tall_dossier(scene, reduced)
	var take := Witness.new(label, native)
	var media
	if native:
		media = Media.new()
		if not media.begin(profile, 1, root, recorder):
			media.discard()
			_fail(media.problem)
			return false
	take.begin(scene)
	var origin: int = Time.get_ticks_usec()
	var input_frame: int = Engine.get_process_frames()
	if teardown_at == "room_in":
		# The route normally slides. Isolate the fade-in fallback with a real
		# room surface so teardown covers that tween independently.
		scene._room_entry.cover(scene)
		scene._room_entry.fade_in(scene)
	else:
		inputs.send(input)
	var dispatch_ms: float = (Time.get_ticks_usec() - origin) / 1000.0
	var ready_ms: float = -1.0
	var quit_hit: bool = false
	var quit_phase_elapsed: float = 0.0
	while true:
		await _frame()
		var wall_ms: float = (Time.get_ticks_usec() - origin) / 1000.0
		var at: float = wall_ms if native else float(Engine.get_process_frames() - input_frame) * 1000.0 / FPS
		var started: int = Time.get_ticks_usec()
		var changed: bool = media.frame(root) if native else false
		var readback_ms: float = (Time.get_ticks_usec() - started) / 1000.0 if native else 0.0
		take.sample(scene, at, wall_ms, changed, readback_ms)
		var teardown_phase: String = "room_out" if teardown_at == "reward_exit" else teardown_at
		if not teardown_at.is_empty() and take.active_phase.split("+").has(teardown_phase):
			if teardown_phase in ["preview_out", "room_out", "room_in"] and not take.quit_trigger(scene, teardown_phase, at):
				continue
			take._slide = null
			await _teardown(scene, teardown_at)
			count += 1
			return true
		if not quit_at.is_empty() and take.quit_trigger(scene, quit_at, at):
			quit_phase_elapsed = take.phase_elapsed(quit_at, at)
			await scene.prepare_application_quit("window_close")
			var saved: Dictionary = Store.load_saved_run()
			if saved.is_empty():
				_fail("quit did not write a checkpoint for " + key)
				return false
			var state_file := FileAccess.open(profile.path_join("departure.var"), FileAccess.WRITE)
			if state_file == null:
				_fail("cannot write departure witness")
				return false
			state_file.store_var(Fixtures.stable_checkpoint(saved))
			state_file.close()
			var baseline := FileAccess.open(release_dir.path_join(key).path_join("departure.var"), FileAccess.READ) if not release_dir.is_empty() else null
			var same: bool = baseline != null and Fixtures.stable_checkpoint(saved) == baseline.get_var()
			var summary: String = "%s@%s" % [saved.get("mode"), saved.get("current_room")]
			_row(key, "save_matches_release", prior.get(key, {}).get("save", "capture"), summary, same or build == "release")
			observations[key] = {"save": summary, "quit_ms": at, "fade_elapsed_ms": quit_phase_elapsed}
			quit_hit = true
			break
		if quit_at.is_empty() and ready_ms < 0.0 and _ready_for_input(scene, label):
			ready_ms = at
		if native and not media.problem.is_empty():
			media.discard()
			_fail(media.problem)
			return false
		if ready_ms >= 0.0 and teardown_at.is_empty():
			if native and at - ready_ms >= NATIVE_TAIL_MS and not take.frames.back()["moving"]: break
			if not native and not take.active_phase.contains("event_") and not take.active_phase.contains("board_slide"): break
		if wall_ms >= TAKE_LIMIT_MS:
			if native: media.discard()
			var timeout_file := FileAccess.open(profile.path_join("timeout.json"), FileAccess.WRITE)
			if timeout_file != null: timeout_file.store_string(JSON.stringify(take.result(ready_ms, dispatch_ms)))
			_fail("transition timed out for %s at %s (%s)" % [key, screens.screen(), take.active_phase])
			return false
	if not quit_hit:
		var result: Dictionary = take.result(ready_ms, dispatch_ms)
		if not native and test_case == "start" and not reduced:
			# Watch the same input-ready tail as the native take without
			# extending the round-4 timing and floor checks.
			for frame: int in range(1, roundi(NATIVE_TAIL_MS * FPS / 1000.0) + 1):
				await process_frame
				take.observe_notice(scene, ready_ms + float(frame) * 1000.0 / FPS)
			result["notice_ms"] = take.notice_ms
		observations[key] = result
		if native:
			if not media.finish(result):
				_fail(media.problem)
				return false
			print("FEL27 NATIVE %s %s ready_ms=%d hud_without_board_frames=%d max_moving_frame_ms=%d" %
				[label, build, roundi(ready_ms), result["hud_without_board_frames"], ceili(result["max_moving_frame_ms"])])
		else:
			print("FEL27 FLOOR %s %s frames=%d missing=%d" %
				[key, build, result["floor_frames"], result["floor_missing"]])
			if result["floor_missing"] > 0 or result["floor_frames"] == 0:
				failures += 1
				for miss: Dictionary in result["floor_misses"].slice(0, 5):
					print("FEL27 FLOOR_MISS %s at=%.1f drawn=%d expected=%d cache_revision=%d bake_y=%.1f" %
						[key, miss["ms"], miss["drawn"], miss["expected"], miss["cache_revision"], miss["bake_y"]])
			_checks(key, label, reduced, result)
			if test_case in ["start", "board", "reach_exit", "event_continue"] and not reduced:
				_compare_transform(test_case, result)
			if test_case in ["start", "event_continue"] and not reduced:
				_check_native_probe(take, scene, test_case)
			if test_case == "start" and not reduced and build != "release":
				await _check_bake_limit(scene.board_view)
	count += 1
	await Persistence.flush_in_tree(self, scene)
	current_scene = null
	scene.queue_free()
	await process_frame
	return true

func _check_native_probe(take: RefCounted, scene: Node, label: String) -> void:
	var geometry: Dictionary = take.settled_probe if not take.settled_probe.is_empty() else take._native_floor(scene, scene.board_view)
	var tiles: Array = geometry.get("tiles", [])
	var sampled: int = 0
	for tile: Array in tiles:
		if not tile[2] and Rect2(Vector2.ZERO, Vector2(SIZE)).has_point(Vector2(tile[0], tile[1])):
			sampled += 1
	var vertices: int = geometry.get("vertex_probes", []).size()
	var passed: bool = tiles.size() > 0 and sampled * 2 >= tiles.size() and vertices > 0
	if not passed: failures += 1
	print("FEL27 NATIVE_PROBE %s sampled_tiles=%d of=%d vertex_probes=%d %s" %
		[label, sampled, tiles.size(), vertices, "PASS" if passed else "FAIL"])

func _compare_transform(label: String, result: Dictionary) -> void:
	var baseline: Dictionary = prior.get(label, result)
	var distance: float = result["transform_travel"]
	var expected: float = baseline["transform_travel"]
	var from: Array = result["transform_start"]
	var to: Array = result["transform_end"]
	var release_from: Array = baseline["transform_start"]
	var release_to: Array = baseline["transform_end"]
	var passed: bool = absf(distance - expected) <= TRANSFORM_TOLERANCE_PX \
		and Vector2(from[0], from[1]).distance_to(Vector2(release_from[0], release_from[1])) <= TRANSFORM_TOLERANCE_PX \
		and Vector2(to[0], to[1]).distance_to(Vector2(release_to[0], release_to[1])) <= TRANSFORM_TOLERANCE_PX
	if not passed: failures += 1
	print("FEL27 SLIDE_TRAVEL %s release=%.2f branch=%.2f %s" %
		[label, expected, distance, "PASS" if passed else "FAIL"])

func _title_continue() -> bool:
	if not await _load_profile(output.path_join("continue"), "continue", false): return false
	var menu: Node = current_scene
	var input: Dictionary = inputs.control(menu.continue_button)
	if input.is_empty():
		_fail("Continue button unavailable on the staged title")
		return false
	process_frame.connect(_headless_draw.call_deferred)
	inputs.prepare(input)
	inputs.send(input)
	var first := Vector2(INF, INF)
	var last := Vector2(INF, INF)
	var end: int = Time.get_ticks_msec() + SETUP_LIMIT_MS
	var scene: Node
	while Time.get_ticks_msec() < end:
		await process_frame
		scene = screens.run_scene()
		if scene == null or not scene.has_installed_run() or scene.board_view.combat_state.is_empty(): continue
		last = Witness.board_origin(scene.board_view)
		if not first.is_finite(): first = last
		if root.get_node_or_null("MenuRunTransition") == null and not screens.probe("combat").is_empty(): break
	process_frame.disconnect(_headless_draw.call_deferred)
	if not first.is_finite() or Time.get_ticks_msec() >= end:
		_fail("title Continue did not reach a settled combat board")
		return false
	var row := {"transform_travel": first.distance_to(last),
		"transform_start": [first.x, first.y], "transform_end": [last.x, last.y]}
	observations["continue"] = row
	_compare_transform("continue", row)
	count += 1
	await Persistence.flush_in_tree(self, scene)
	current_scene = null
	scene.queue_free()
	await process_frame
	return true

func _headless_draw() -> void:
	RenderingServer.frame_pre_draw.emit()
	RenderingServer.frame_post_draw.emit()

func _check_bake_limit(board: Control) -> void:
	var sprite: Sprite2D = board._static_render_cache_texture
	var viewport: SubViewport = board._static_render_cache_viewport
	_bake_line(viewport.size, sprite.visible, sprite.visible and root.get_visible_rect().size == Vector2(SIZE))
	var texture: Texture2D = sprite.texture
	var draw_before: int = board._static_draw_count
	sprite.texture = null
	board._publish_static_floor()
	var direct_on_publish: bool = not sprite.visible
	await process_frame
	await process_frame
	_row("floor", "invalid_bake_direct_draw", true, board._static_draw_count > draw_before,
		direct_on_publish and not sprite.visible and board._static_draw_count > draw_before)
	sprite.texture = texture
	viewport.msaa_2d = Viewport.MSAA_4X
	var logical: Rect2 = board._static_floor_pixel_rect(Transform2D.IDENTITY)
	for request: Vector2i in LARGE_BAKE_FIXTURES:
		var updates: int = board._static_render_cache_update_count
		draw_before = board._static_draw_count
		# Simulate the physical stretched crop without allocating a 4K/8K
		# window or asking the driver to allocate the rejected texture.
		board.scale = (Vector2(request) - Vector2.ONE) / logical.size
		var physical: Rect2 = board._static_floor_pixel_rect(Transform2D(0.0, board.scale, 0.0, Vector2.ZERO))
		var requested_size := Vector2i(physical.end.ceil() - physical.position.floor())
		board._sync_static_render_cache()
		await process_frame
		await process_frame
		var baked: bool = board._static_render_cache_update_count != updates or sprite.visible
		_bake_line(requested_size, baked, not baked and board._static_draw_count > draw_before)

func _bake_line(requested_size: Vector2i, baked: bool, passed: bool) -> void:
	if not passed: failures += 1
	print("FEL27 BAKE_LIMIT size=%dx%d baked=%s %s" % [requested_size.x, requested_size.y, str(baked), "PASS" if passed else "FAIL"])

func _stage_tall_dossier(scene: Node, reduced: bool) -> void:
	scene.board_view.position.y = TALL_BOARD_Y
	if reduced: return
	var tween: Tween = scene._board_centering_tween
	if tween != null and tween.is_valid(): tween.kill()
	tween = scene.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(scene.board_view, "position", scene._board_centering_target, Witness.RELEASE_SLIDE_SECONDS)
	scene._board_centering_tween = tween
	# Let a source-centering sample land before its deferred retarget, as it
	# can on the renderer. Freezing that source tween at the button loses it.
	_advance_source_tween.call_deferred(tween)

func _advance_source_tween(tween: Tween) -> void:
	if tween.is_running(): tween.custom_step(DOSSIER_RETARGET_STEP)

func _teardown(scene: Node, phase: String) -> void:
	var owned: Array[WeakRef]
	owned.append(weakref(scene._room_entry))
	if scene._board_centering_tween != null: owned.append(weakref(scene._board_centering_tween))
	var fade: Variant = scene._room_entry.get("_tween")
	if fade != null:
		owned.append(weakref(fade))
		fade = null
	if phase == "event_close": owned.append(weakref(scene._event_view._transition))
	var error_log := TeardownLog.new()
	var save_path: String = output.path_join("reward_exit_teardown_reward_exit").path_join("run.save")
	var checksum: String = ""
	if phase == "reward_exit":
		Persistence.flush(scene)
		checksum = FileAccess.get_sha256(save_path)
		OS.add_logger(error_log)
	current_scene = null
	scene.queue_free()
	for frame: int in TEARDOWN_DRAIN_FRAMES: await process_frame
	if phase == "reward_exit":
		OS.remove_logger(error_log)
		var passed: bool = error_log.errors == 0 and not checksum.is_empty() and checksum == FileAccess.get_sha256(save_path)
		if not passed: failures += 1
		print("FEL27 TEARDOWN reward_exit errors=%d %s" % [error_log.errors, "PASS" if passed else "FAIL"])
	var leaks: int = 0
	for reference: WeakRef in owned:
		if reference.get_ref() != null: leaks += 1
	if leaks > 0: failures += 1
	print("FEL27 teardown %s leaked_objects=%d %s" % [phase, leaks, "PASS" if leaks == 0 else "FAIL"])

func _load_profile(profile: String, label: String, reduced: bool) -> bool:
	if DirAccess.make_dir_recursive_absolute(profile) != OK or FileAccess.file_exists(profile.path_join("run.save")):
		_fail("use a fresh output directory: " + profile)
		return false
	if not Fixtures.stage(checkpoints, profile, label):
		_fail("cannot stage the fel-20 checkpoint for " + label)
		return false
	Store.set_run_storage_path(profile.path_join("run.save"))
	Store.set_storage_path(profile.path_join("progression.json"))
	Settings.set_storage_path(profile.path_join("settings.json"))
	Analytics.set_storage_dir(profile.path_join("analytics"))
	RecentEvents.set_storage_path(profile.path_join("recent_events.json"))
	var preferences: Dictionary = Settings.default_settings()
	preferences["ui_scale"] = 1.0
	preferences["combat_speed"] = Settings.COMBAT_NORMAL
	preferences["reduced_motion"] = reduced
	if not Settings.save_settings(preferences):
		_fail("cannot stage preferences")
		return false
	if label in ["reach_exit", "reward_exit"] and not Fixtures.stage_escape():
		_fail("cannot stage Reach the Exit reward")
		return false
	if label != "continue": root.set_meta("labyrinth_resume_saved_run", true)
	var scene_path: String = "res://scenes/main_menu.tscn" if label == "continue" else "res://scenes/run_scene.tscn"
	if change_scene_to_file(scene_path) != OK:
		_fail("cannot launch the loaded run")
		return false
	await scene_changed
	if not native and label != "continue":
		current_scene._combat_pacing.free()
		var pacing := ProbePacing.new()
		current_scene._combat_pacing = pacing
		pacing.install(current_scene)
	for frame: int in SETUP_FRAMES: await _frame()
	return true

func _find_input(scene: Node, label: String) -> Dictionary:
	var end: int = Time.get_ticks_msec() + SETUP_LIMIT_MS
	var requested_map: bool = false
	var selected_event_choice: bool = false
	var last_dialogue_tap: int = 0
	while Time.get_ticks_msec() < end:
		await _frame()
		if not scene.has_installed_run() or scene._animation_lock: continue
		var input: Dictionary = {}
		match label:
			"start":
				if scene._pre_battle_panel.focus_behavior_recursive != Control.FOCUS_BEHAVIOR_DISABLED:
					input = inputs.control(inputs.named(scene._pre_battle_scrim, "PreBattleStartButton"))
			"reach_exit", "reward_exit":
				if not scene._reward_intro_in_progress and not scene._reward_reveal_pending:
					if label == "reach_exit":
						input = inputs.control(inputs.named(scene._relic_choice_bar, "RewardRecoverButton"))
					else:
						var slot: Control = inputs.named(scene._relic_choice_bar, "RewardCardChoiceSlot")
						if slot != null: input = inputs.control(slot)
			_:
				if label == "event_continue" and is_instance_valid(scene._event_view) and scene._event_view.visible:
					var event: Control = scene._event_view
					if event._busy or event._request_pending: continue
					if event.page == "result":
						input = inputs.control(event.continue_button)
					elif not selected_event_choice:
						for choice: Button in event.choices:
							if not choice.available: continue
							var choice_input: Dictionary = inputs.control(choice)
							inputs.prepare(choice_input)
							inputs.send(choice_input)
							selected_event_choice = true
							break
				elif scene._large_map_scrim.visible:
					input = inputs.map_room(scene, Fixtures.destination("event" if label == "event_continue" else label))
					if label == "event_continue" and not input.is_empty():
						inputs.prepare(input)
						inputs.send(input)
						input = {}
				elif scene._dialogue_active and not scene._has_current_dialogue_options():
					if Time.get_ticks_msec() - last_dialogue_tap >= DIALOGUE_TAP_INTERVAL_MS:
						inputs.send(inputs.key(KEY_ENTER))
						last_dialogue_tap = Time.get_ticks_msec()
				elif not requested_map and not scene._dialogue_active:
					inputs.send(inputs.key(KEY_M))
					requested_map = true
		if not input.is_empty(): return input
	return {}

func _ready_for_input(scene: Node, label: String) -> bool:
	var mode: String = str(scene._run_state.get("mode", ""))
	if scene._animation_lock: return false
	match label:
		"start": return not screens.probe("combat").is_empty()
		"map_prebattle": return not screens.probe("prebattle").is_empty()
		"event": return not screens.probe("event_choices").is_empty()
		"event_continue": return mode != "event" and not scene._event_view.visible
		"board", "reach_exit":
			if mode == "campfire":
				for panel: Control in scene._relic_choice_bar.get_children():
					if bool(panel.get_meta("choice_revealed", false)) and bool(panel.get_meta("choice_enabled", false)):
						return not screens._hover(panel).is_empty()
			return mode == "room" and scene._run_state.get("current_room") == Fixtures.destination(label)
	return false

func _checks(key: String, label: String, reduced: bool, result: Dictionary) -> void:
	var baseline: Dictionary = prior.get(key, {})
	if label == "start" and not reduced:
		var notice: float = result["notice_ms"]
		var release_notice: float = baseline.get("notice_ms", notice)
		_row(key, "grimoire_notice_ms", release_notice, snappedf(notice, 0.1),
			(notice < 0.0 and release_notice < 0.0) or (notice >= 0.0 and release_notice >= 0.0 and absf(notice - release_notice) <= Witness.PHASE_TOLERANCE_MS))
	if label == "event_continue":
		var jump: float = result["board_alpha_jump"]
		var limit: float = baseline.get("board_alpha_jump", jump)
		var passed: bool = jump <= limit
		if not passed: failures += 1
		print("FEL27 %s board_alpha_jump=%.4f release=%.4f %s" % [key, jump, limit, "PASS" if passed else "FAIL"])
		var distance: float = result["slide_px"]
		var duration: float = result["slide_ms"]
		var release_distance: float = baseline.get("slide_px", distance)
		var release_duration: float = baseline.get("slide_ms", duration)
		_row(key, "slide_px_ms", "%.1f,%.1f" % [release_distance, release_duration],
			"%.1f,%.1f" % [distance, duration],
			absf(distance - release_distance) <= Witness.SLIDE_DISTANCE_TOLERANCE_PX
				and absf(duration - release_duration) <= Witness.PHASE_TOLERANCE_MS)
		return
	var board_entry: bool = label in ["start", "board", "reach_exit"]
	var expected_slide: bool = not reduced and float(baseline.get("slide_px", result["slide_px"])) > 0.0
	if board_entry:
		var distance: float = result["slide_px"]
		var duration: float = result["slide_ms"]
		var same_distance: bool = absf(distance - float(baseline.get("slide_px", distance))) <= Witness.SLIDE_DISTANCE_TOLERANCE_PX
		var expected_duration: float = Witness.RELEASE_SLIDE_SECONDS * 1000.0 if expected_slide else 0.0
		var same_duration: bool = absf(duration - expected_duration) <= Witness.PHASE_TOLERANCE_MS
		_row(key, "slide_px_ms", "%.1f,%.1f" % [baseline.get("slide_px", 0.0), baseline.get("slide_ms", 0.0)],
			"%.1f,%.1f" % [distance, duration], same_distance and same_duration)
	var expected: Dictionary = {
		"door": 0.0 if label == "start" else 640.0,
		"room_out": 0.0 if reduced or label == "start" else 120.0,
		"preview_out": 120.0 if not reduced and label == "start" else 0.0,
		"room_in": 160.0 if not reduced and board_entry and not expected_slide else 0.0,
	}
	if label == "start":
		expected.merge({"appearing": 0.0 if reduced else 200.0, "holding": 0.0 if reduced else 400.0,
			"traveling": 0.0 if reduced else 440.0, "reduced_hold": 650.0 if reduced else 0.0})
		for check: String in ["hud_without_board_frames", "early_icon_frames", "banner_before_room_frames", "deal_before_banner_frames"]:
			var value: int = result[check]
			_row(key, check, prior.get(key, {}).get(check, "unmeasured"), value, value == 0)
		for check: String in ["dip_ms", "max_frame_ms_after_press"]:
			print("FEL27 %s %s before=%s after=%.1f" % [key, check, prior.get(key, {}).get(check, "unmeasured"), result[check]])
	if label in ["map_prebattle", "event"] and not reduced:
		var max_frame: float = result["prebattle_entry_max_frame_ms"]
		_row(key, "prebattle_entry_max_frame_ms", prior.get(key, {}).get("prebattle_entry_max_frame_ms", "unmeasured"),
			snappedf(max_frame, 0.1), max_frame > 0.0 and max_frame <= 33.0)
	if label != "start":
		var frame_target: int = 1 if reduced else 8
		_row(key, "door_frames", prior.get(key, {}).get("door_frames", "unmeasured"), result["door_frames"], result["door_frames"] == frame_target)
	for phase: String in expected:
		var value: float = result["durations"].get(phase, 0.0)
		var before: Variant = prior.get(key, {}).get("durations", {}).get(phase, "unmeasured")
		# Allow for the frame quantization of the sampled start and end.
		var tolerance: float = Witness.PHASE_TOLERANCE_MS if expected[phase] > 0.0 else 0.0
		_row(key, phase + "_ms", before, snappedf(value, 0.1), absf(value - expected[phase]) <= tolerance)

func _row(key: String, check: String, before: Variant, after: Variant, passed: bool) -> void:
	if not passed: failures += 1
	print("FEL27 %s %s before=%s after=%s %s" % [key, check, str(before), str(after), "PASS" if passed else "FAIL"])

func _frame() -> void:
	if native: await RenderingServer.frame_post_draw
	else: await process_frame

func _fail(message: String) -> void:
	push_error("FEL27 " + message)
	quit(2)
