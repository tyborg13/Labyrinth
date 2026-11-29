extends "res://tools/inspection_fixture.gd"

const Settings = preload("res://scripts/settings_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const RunScene = preload("res://scenes/run_scene.tscn")
const InputDriver = preload("res://tools/fel19/viewport_input.gd")
const Pacer = preload("res://tools/fel22/frame_pacer.gd")
const Visibility = preload("res://scripts/board_plate_visibility.gd")
const Tempo = preload("res://scripts/tempo_rules.gd")
const ReviewCases = preload("res://tools/fel41/review_cases.gd")
const FRAME_SIZE := Vector2i(1920, 1080)
const HERO_TILE := Vector2i(4, 4)
const FREE_TILE := Vector2i(4, 3)
const AOE_TILE := Vector2i(5, 5)
const LETHAL_CRAWLER_HP := 1
const OUTSIDE_BOARD := Vector2(-20, -20)
const READY_TIMEOUT_SECONDS := 15.0
const PLAY_TIMEOUT_SECONDS := 20.0
const FRAME_TOLERANCE := 1.0 / Pacer.FPS
const SAMPLE_PRECISION := 0.00001
const CAPTURE_CASES := ["brace", "whetstone", "quick_stab", "reduced_motion"]
const CASES := [
	{"id": "brace", "card": "brace", "enemies": "6:4", "target": HERO_TILE, "keys": ["player"]},
	{"id": "whetstone", "card": "whetstone", "enemies": "6:4", "target": HERO_TILE, "keys": ["player"]},
	{"id": "quick_stab", "card": "quick_stab", "enemies": "5:4", "target": Vector2i(5, 4), "keys": ["enemy_1"]},
	{"id": "pale_spark", "card": "pale_spark", "enemies": "6:4", "target": Vector2i(6, 4), "keys": ["enemy_1"]},
	{"id": "whirlwind_slash", "card": "whirlwind_slash", "enemies": "5:4,4:5", "target": HERO_TILE, "keys": []},
	{"id": "shadow_step", "card": "shadow_step", "enemies": "6:4", "target": FREE_TILE, "keys": ["player"]},
	{"id": "walk", "card": "", "enemies": "6:4", "target": FREE_TILE, "keys": []},
	{"id": "keyboard", "card": "brace", "enemies": "6:4", "target": HERO_TILE, "keys": ["player"]},
	{"id": "controller", "card": "whetstone", "enemies": "6:4", "target": HERO_TILE, "keys": ["player"]},
	{"id": "drag", "card": "quick_stab", "enemies": "5:4", "target": Vector2i(5, 4), "keys": ["enemy_1"]},
	{"id": "reduced_motion", "card": "pale_spark", "enemies": "6:4", "target": Vector2i(6, 4), "keys": ["enemy_1"]},
	{"id": "fade_in", "card": "brace", "enemies": "6:4", "target": HERO_TILE, "keys": ["player"]},
	{"id": "always", "card": "quick_stab", "enemies": "5:4", "target": Vector2i(5, 4), "keys": ["enemy_1"]},
	{"id": "aimed_aoe", "card": "nail_bomb", "enemies": "5:4,4:5", "target": AOE_TILE, "keys": ["enemy_1", "enemy_2"]},
]

var _viewport: SubViewport
var _scene: Control
var _board: Control
var _plates: RefCounted
var _input_driver := InputDriver.new()
var _pacer := Pacer.new()
var _capture_dir: String
var _result_path: String
var _release: Dictionary
var _is_baseline: bool
var _native: bool

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	_native = DisplayServer.get_name() != "headless"
	if not _native:
		process_frame.connect(_pacer.pace)
		process_frame.connect(_draw_boundary.call_deferred)
	call_deferred("_run")

func _draw_boundary() -> void:
	RenderingServer.frame_pre_draw.emit()
	RenderingServer.frame_post_draw.emit()

func _run() -> void:
	_result_path = OS.get_environment("FEL41_TRACE")
	_capture_dir = OS.get_environment("FEL41_CAPTURE_DIR")
	var release_path: String = OS.get_environment("FEL41_RELEASE_TRACE")
	_is_baseline = OS.get_environment("FEL41_BASELINE") == "1"
	if OS.get_cmdline_user_args().has("--review-only"):
		if _native or ParallelRuntime.current_namespace().is_empty():
			_fail("Review cases require an isolated headless run.")
			return
		var review: Dictionary = await ReviewCases.run(self)
		var review_ok: bool = review.values().all(func(passed: bool) -> bool: return passed)
		print("FEL41 %s cases=%d" % [_verdict(review_ok), review.size()])
		quit(0 if review_ok else 1)
		return
	if not release_path.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(release_path))
		if parsed is Dictionary: _release = parsed
	if ParallelRuntime.current_namespace().is_empty() or _result_path.is_empty() or (not _native and not _is_baseline and _release.is_empty()):
		_fail("Run with an isolated namespace, FEL41_TRACE, and (after implementation) FEL41_RELEASE_TRACE.")
		return
	if _native and (_capture_dir.is_empty() or DirAccess.make_dir_recursive_absolute(_capture_dir) != OK):
		_fail("Set FEL41_CAPTURE_DIR to a writable capture directory.")
		return
	var traces: Dictionary = {}
	var passed: bool = true
	var unchanged: bool = not _release.is_empty()
	for plan: Dictionary in CASES:
		if _native and not CAPTURE_CASES.has(plan["id"]): continue
		var row: Dictionary = await _measure(plan)
		if _failed: return
		var id: String = plan["id"]
		traces[id] = row
		passed = bool(row["pass"]) and passed
		if not _release.is_empty():
			unchanged = _compare_outside(id, row, _release.get(id, {})) and unchanged
		await _unmount()
	var file := FileAccess.open(_result_path, FileAccess.WRITE)
	if file == null:
		_fail("Could not write trace: " + _result_path)
		return
	file.store_string(JSON.stringify(traces, "\t"))
	file.close()
	print("FEL41 TRACE " + _result_path)
	var case_count: int = traces.size()
	if not _is_baseline:
		if not _release.is_empty():
			print("FEL41 NO_NEW_PLATES cases=%d %s" % [traces.size(), _verdict(unchanged)])
			passed = passed and unchanged
		if not _native:
			passed = (await _clear_checks()) and passed
			var review: Dictionary = await ReviewCases.run(self)
			passed = review.values().all(func(result: bool) -> bool: return result) and passed
			case_count += review.size()
	print("FEL41 %s cases=%d" % [_verdict(passed), case_count])
	quit(0 if passed else 1)

func _mount(plan: Dictionary) -> bool:
	var positions: String = plan["enemies"]
	var card: String = plan["card"]
	_options = {"scenario": "combat", "seed": DEFAULT_SEED, "player_position": "4:4",
		"enemy_types": ",".join(Array(positions.split(",")).map(func(_position: String) -> String: return "crawler")),
		"enemy_positions": positions, "hand": "quick_stab,brace" if card.is_empty() else card + ",quick_stab,brace"}
	_options.merge(plan.get("options", {}), true)
	var profile: Dictionary = _build_progression()
	for prompt: String in Tutorial.prompt_ids():
		profile = Tutorial.resolve_progression(profile, prompt)
	var run: Dictionary = _build_run_state(_options["scenario"], profile)
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["board_health_bars"] = Settings.BOARD_HEALTH_ALWAYS if plan["id"] == "always" else Settings.BOARD_HEALTH_CONTEXTUAL
	settings["reduced_motion"] = plan["id"] == "reduced_motion"
	if _failed or not ProgressionStore.save_data(profile) or not ProgressionStore.save_run_state(run) or not Settings.save_settings(settings):
		return false
	Settings.apply_settings(settings, root, false)
	_router().call("set_forced_state_for_test", "pointer", "desktop")
	root.set_meta("labyrinth_resume_saved_run", true)
	_viewport = SubViewport.new()
	_viewport.size = FRAME_SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_viewport.notify_mouse_entered()
	_scene = RunScene.instantiate()
	_viewport.add_child(_scene)
	_board = _scene.get("board_view")
	_plates = _board.plate_visibility
	_input_driver.viewport = _viewport
	_input_driver.scene = _scene
	var deadline: int = _deadline(READY_TIMEOUT_SECONDS)
	while Time.get_ticks_msec() < deadline:
		await RenderingServer.frame_post_draw
		var pass_chip := _scene.find_child("PassPreviewChip", true, false) as Button
		if _scene.initial_presentation_is_ready() and pass_chip != null and pass_chip.is_visible_in_tree() and not pass_chip.disabled:
			_move_pointer(OUTSIDE_BOARD)
			await RenderingServer.frame_post_draw
			return _scene.get("_combat_state")["player"]["pos"] == HERO_TILE
	return false

func _unmount() -> void:
	_viewport.queue_free()
	await RenderingServer.frame_post_draw

func _prepare(plan: Dictionary) -> bool:
	match str(plan["id"]):
		"walk":
			_board.tile_clicked.emit(HERO_TILE)
		"drag":
			var source: Rect2 = _scene.call("_hand_card_global_rect", 0)
			_scene.call("_on_card_drag_started", 0, source.get_center())
			await _scene.call("_update_card_drag", _tile_position(plan["target"]))
		"keyboard":
			_input_driver.tap(KEY_1)
		_:
			_scene.call("_on_card_pressed", 0)
	if plan["id"] == "controller":
		_router().call("set_forced_state_for_test", "controller", "desktop")
		_scene.set("_controller_region", "hand")
		_scene.call("_controller_set_hand_index", 0)
	var deadline: int = _deadline(READY_TIMEOUT_SECONDS)
	while Time.get_ticks_msec() < deadline:
		await RenderingServer.frame_post_draw
		var aim: Array = _board.presentation.get("plate_aim_actor_keys", [])
		if aim.size() != (plan["keys"] as Array).size(): continue
		if not aim.all(func(key: String) -> bool: return plan["keys"].has(key)): continue
		var ready: bool = true
		for key: String in aim:
			var alpha: float = _plates.opacity(key)
			ready = ready and (alpha > 0.0 and alpha < 1.0 if plan["id"] == "fade_in" else alpha == 1.0)
			# Settle any pre-confirm hold so a prior reveal cannot conceal a blink.
			ready = ready and (plan["id"] == "fade_in" or float(_plates._entries[key]["hold"]) == 0.0)
		if ready:
			return bool(_scene.get("_player_movement_selected")) if plan["id"] == "walk" else int(_scene.get("_selected_card_index")) == 0
	printerr("FEL41 AIM actual=%s expected=%s valid_targets=%s" % [_board.presentation.get("plate_aim_actor_keys", []), plan["keys"], _scene.call("_active_card_preview").get("target_tiles", [])])
	return false

func _confirm(plan: Dictionary) -> void:
	match str(plan["id"]):
		"keyboard":
			_input_driver.tap(KEY_1)
		"controller":
			var event := InputEventJoypadButton.new()
			event.button_index = JOY_BUTTON_A
			event.pressed = true
			_viewport.push_input(event, true)
			event = event.duplicate()
			event.pressed = false
			_viewport.push_input(event, true)
		"drag":
			await _scene.call("_commit_drag_drop", "play", _tile_position(plan["target"]))
		_:
			# Same board signal as a pointer press. Keep aim isolated from
			# pointer inspection, which otherwise masks the baseline blink.
			_board.tile_clicked.emit(plan["target"])

func _measure(plan: Dictionary) -> Dictionary:
	var id: String = plan["id"]
	if not await _mount(plan) or not await _prepare(plan):
		_fail("Could not prepare " + id)
		return {}
	var keys: Array = (_board.presentation.get("plate_aim_actor_keys", []) as Array).duplicate()
	var before: Dictionary = _snapshot()
	var state_before: Dictionary = _scene._combat_state.duplicate(true)
	var frames: Array[Dictionary]
	frames.append({"time": 0.0, "locked": false, "plates": before})
	if _native and id != "fade_in": _capture(id, "aim")
	var held_min: Dictionary = {}
	var faded_frames: int = 0
	var elapsed: float = 0.0
	var release_at: float = -1.0
	var release_hold: float = 0.0
	var hold_ok: bool = true
	var effect_landed: bool = false
	var cleared_commitment: bool = true
	var stayed_targeted: bool = true
	var saw_lock: bool = false
	var captured_locked: bool = false
	var inspected_in_playback: bool = false
	var deadline: int = _deadline(PLAY_TIMEOUT_SECONDS)
	for key: String in keys: held_min[key] = before[key]["alpha"]
	_confirm(plan)
	while Time.get_ticks_msec() < deadline:
		await RenderingServer.frame_post_draw
		elapsed += root.get_process_delta_time()
		var locked: bool = _scene.get("_animation_lock")
		var snapshot: Dictionary = _snapshot()
		var previous: Dictionary = frames.back()["plates"]
		saw_lock = saw_lock or locked
		var fading: bool = false
		for key: String in keys:
			var alpha: float = snapshot[key]["alpha"]
			if release_at < 0.0: held_min[key] = minf(held_min[key], alpha)
			if locked:
				inspected_in_playback = inspected_in_playback or bool(snapshot[key]["inspected"])
				stayed_targeted = stayed_targeted and bool(snapshot[key]["target"])
			fading = fading or alpha < float(previous[key]["alpha"]) - SAMPLE_PRECISION
		faded_frames += int(fading)
		if saw_lock and not locked and release_at < 0.0:
			release_at = elapsed
			effect_landed = _effect_landed(plan, state_before, _scene._combat_state)
			if not keys.is_empty() and not _is_baseline: cleared_commitment = _check_released(id)
			release_hold = Visibility.CHANGE_HOLD if not keys.is_empty() else 0.0
			for key: String in keys:
				var actual: float = snapshot[key]["hold"]
				release_hold = minf(release_hold, actual)
				# Damage ghosts may already own a longer duration at handoff.
				var expected: float = maxf(Visibility.CHANGE_HOLD, previous[key]["hold"])
				hold_ok = hold_ok and absf(actual - expected) <= FRAME_TOLERANCE
			if _native: _capture(id, "release")
		frames.append({"time": elapsed, "locked": locked, "plates": snapshot})
		if _native and locked and not captured_locked and elapsed >= Visibility.FADE_OUT:
			captured_locked = true
			_capture(id, "playback")
		if release_at >= 0.0 and elapsed - release_at + FRAME_TOLERANCE >= Visibility.CHANGE_HOLD: break
	if release_at < 0.0:
		_fail("No input handoff for %s (locked=%s, preview=%s)" % [id, saw_lock, _scene.call("_active_card_preview").get("target_tiles", [])])
		return {}
	var confirm_alpha: float = 1.0 if not keys.is_empty() else 0.0
	var min_alpha: float = confirm_alpha
	for key: String in keys:
		confirm_alpha = minf(confirm_alpha, before[key]["alpha"])
		min_alpha = minf(min_alpha, held_min[key])
		hold_ok = hold_ok and is_equal_approx(held_min[key], before[key]["alpha"])
	if id == "fade_in": hold_ok = hold_ok and is_equal_approx(float(frames.back()["plates"]["player"]["alpha"]), 1.0)
	var passed: bool = hold_ok and faded_frames == 0 and stayed_targeted and effect_landed and cleared_commitment and not inspected_in_playback
	if not effect_landed: printerr("FEL41 EFFECT case=%s missing committed result" % id)
	print("FEL41 PLATES case=%s keys=%d confirm_alpha=%.3f min_alpha_until_release=%.3f faded_frames=%d release_hold_s=%.3f %s" %
		[id, keys.size(), confirm_alpha, min_alpha, faded_frames, release_hold, _verdict(passed)])
	return {"keys": keys, "frames": frames, "release_at": release_at, "pass": passed}

func _check_released(id: String) -> bool:
	if _plates._committed_aim_keys.is_empty(): return true
	printerr("FEL41 LEAK case=%s committed=%s FAIL" % [id, _plates._committed_aim_keys])
	return false

func _effect_landed(plan: Dictionary, before: Dictionary, after: Dictionary) -> bool:
	match str(plan["card"]):
		"brace":
			return int(after["player"]["block"]) > int(before["player"]["block"])
		"whetstone":
			return Tempo.next_attack_buffs(after).size() > Tempo.next_attack_buffs(before).size()
		"", "shadow_step":
			return after["player"]["pos"] == plan["target"]
	var past_enemies: Array = before["enemies"]
	var live_enemies: Array = after["enemies"]
	return live_enemies.size() == past_enemies.size() and range(live_enemies.size()).all(
		func(index: int) -> bool: return int(live_enemies[index]["hp"]) < int(past_enemies[index]["hp"])
	)

func _snapshot() -> Dictionary:
	var result: Dictionary = {}
	for key: String in _plates._entries:
		var entry: Dictionary = _plates._entries[key]
		result[key] = {"alpha": _plates.opacity(key), "target": entry["target"], "hold": entry["hold"], "inspected": _plates.inspected(key)}
	return result

func _compare_outside(id: String, row: Dictionary, baseline: Dictionary) -> bool:
	if baseline.is_empty() or row["keys"] != baseline["keys"]:
		printerr("FEL41 OUTSIDE case=%s release aim differs or is missing" % id)
		return false
	var frames: Array = row["frames"]
	var release_frames: Array = baseline["frames"]
	var until: float = minf(frames.back()["time"], release_frames.back()["time"])
	var actual: Dictionary = _outside_transitions(frames, row["keys"], until)
	var expected: Dictionary = _outside_transitions(release_frames, row["keys"], until)
	if actual.size() != expected.size():
		printerr("FEL41 OUTSIDE case=%s plate roster differs" % id)
		return false
	for key: String in expected:
		if not actual.has(key) or actual[key].size() != expected[key].size():
			printerr("FEL41 OUTSIDE case=%s key=%s transition count differs" % [id, key])
			return false
		for index: int in expected[key].size():
			var left: Dictionary = actual[key][index]
			var right: Dictionary = expected[key][index]
			if left["value"] != right["value"] or absf(left["time"] - right["time"]) > FRAME_TOLERANCE + SAMPLE_PRECISION:
				printerr("FEL41 OUTSIDE case=%s key=%s transition=%d actual=%s release=%s" % [id, key, index, left, right])
				return false
	return true

func _outside_transitions(frames: Array, committed: Array, until: float) -> Dictionary:
	# Slow-motion holds can repeat the same plate state on different counts of
	# engine frames. Compare every transition on the presentation clock.
	var result: Dictionary = {}
	for frame: Dictionary in frames:
		if float(frame["time"]) > until + SAMPLE_PRECISION: break
		for key: String in frame["plates"]:
			if committed.has(key): continue
			var sample: Dictionary = frame["plates"][key]
			var value: Array = [sample["target"], snappedf(sample["alpha"], SAMPLE_PRECISION)]
			var history: Array = result.get_or_add(key, [])
			if history.is_empty() or history.back()["value"] != value:
				history.append({"time": frame["time"], "value": value})
	return result

func _clear_checks() -> bool:
	var walk: Dictionary = CASES[6]
	var melee: Dictionary = CASES[2]
	var result: Dictionary = {
		"undo": await _check_undo(walk),
		"abort": await _check_abort(melee),
		"reselect": await _check_reselect(melee),
		"combat_end": await _check_combat_end(melee),
		"room_change": await _check_room_change(melee),
		"exit": await _check_exit(melee),
	}
	print("FEL41 CLEAR undo=%s abort=%s reselect=%s combat_end=%s exit=%s" % [
		_verdict(result["undo"]), _verdict(result["abort"]), _verdict(result["reselect"]),
		_verdict(result["combat_end"]), _verdict(result["exit"])])
	print("FEL41 ROOM_CHANGE %s" % _verdict(result["room_change"]))
	return result.values().all(func(passed: bool) -> bool: return passed)

func _check_undo(plan: Dictionary) -> bool:
	var walk: Dictionary = plan.duplicate()
	walk["options"] = {"umbra_stage": "clear"}
	if not await _mount(walk): return false
	var before: Dictionary = _scene._combat_state
	var engine: RefCounted = _scene._combat_engine
	var target := Vector2i(-1, -1)
	for direction: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]:
		var tile: Vector2i = HERO_TILE + direction
		if not engine.player_movement_targets(before).has(tile): continue
		var after: Dictionary = engine.apply_player_movement(before, tile)
		if bool(after.get("last_player_movement", {}).get("undo_report", {}).get("reversible", false)):
			target = tile
			break
	if target.x < 0:
		printerr("FEL41 UNDO no reversible cardinal tile in fixture")
		await _unmount()
		return false
	walk["target"] = target
	if not await _prepare(walk):
		await _unmount()
		return false
	_confirm(walk)
	var moved: bool = await _until(func() -> bool: return not _scene._animation_lock)
	var undo: Control = _scene.get("_movement_undo_button")
	var available: bool = moved and undo.undo_available() and _scene._combat_state["player"]["pos"] == target
	if not available: printerr("FEL41 UNDO unavailable after walk: " + str(_scene._combat_state.get("last_player_movement", {})))
	_input_driver.tap(KEY_Z)
	await RenderingServer.frame_post_draw
	var restored: bool = available and _scene._combat_state["player"]["pos"] == HERO_TILE and _plates._committed_aim_keys.is_empty()
	if available and not restored: printerr("FEL41 UNDO blocked after input: " + str(_scene._combat_state["player"]["pos"]))
	await _until(func() -> bool: return not _scene._animation_lock)
	await _unmount()
	return restored

func _check_abort(plan: Dictionary) -> bool:
	if not await _start_clear_case(plan): return false
	var armed: bool = await _until(func() -> bool: return _scene._hero_playback != null)
	var had_keys: bool = not _plates._committed_aim_keys.is_empty()
	_scene.call("_abandon_hero_playback")
	var cleared: bool = _plates._committed_aim_keys.is_empty() and float(_plates._entries["enemy_1"]["hold"]) >= Visibility.CHANGE_HOLD
	await _unmount()
	return armed and had_keys and cleared

func _check_reselect(plan: Dictionary) -> bool:
	if not await _start_clear_case(plan): return false
	var handed_back: bool = await _until(func() -> bool: return not _scene._animation_lock)
	var trailing: bool = _scene._hero_playback != null
	_scene.call("_on_card_pressed", 1)
	await RenderingServer.frame_post_draw
	var selected: bool = _scene._selected_card_index == 1 and _plates._committed_aim_keys.is_empty()
	await _unmount()
	return handed_back and trailing and selected

func _check_combat_end(plan: Dictionary) -> bool:
	var lethal: Dictionary = plan.duplicate()
	lethal["options"] = {"enemy_hp": LETHAL_CRAWLER_HP}
	if not await _start_clear_case(lethal): return false
	var had_keys: bool = not _plates._committed_aim_keys.is_empty()
	var ended: bool = await _until(func() -> bool: return _scene._run_state["mode"] != "combat")
	var cleared: bool = _plates._committed_aim_keys.is_empty()
	await _unmount()
	return had_keys and ended and cleared

func _check_room_change(plan: Dictionary) -> bool:
	if not await _start_clear_case(plan): return false
	var armed: bool = await _until(func() -> bool: return _scene._hero_playback != null)
	var had_keys: bool = not _plates._committed_aim_keys.is_empty()
	var next: Dictionary = _scene._run_state.duplicate(true)
	next["combat_state"]["room_coord"] += Vector2i.RIGHT
	_scene.call("_load_run_state", next)
	var cleared: bool = _plates._committed_aim_keys.is_empty()
	await _unmount()
	return armed and had_keys and cleared

func _check_exit(plan: Dictionary) -> bool:
	if not await _start_clear_case(plan): return false
	var armed: bool = await _until(func() -> bool: return _scene._hero_playback != null)
	var had_keys: bool = not _plates._committed_aim_keys.is_empty()
	await _unmount()
	return armed and had_keys and _plates._committed_aim_keys.is_empty()

func _start_clear_case(plan: Dictionary) -> bool:
	if not await _mount(plan) or not await _prepare(plan):
		_fail("Could not prepare cleanup case using " + str(plan["id"]))
		return false
	_confirm(plan)
	return true

func _until(predicate: Callable) -> bool:
	var deadline: int = _deadline(PLAY_TIMEOUT_SECONDS)
	while not predicate.call():
		if Time.get_ticks_msec() >= deadline: return false
		await RenderingServer.frame_post_draw
	return true

func _router() -> Node:
	return root.get_node("InputRouter")

func _tile_position(tile: Vector2i) -> Vector2:
	return _board.get_global_transform_with_canvas() * (_board.call("_tile_center", tile) as Vector2)

func _move_pointer(position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	_viewport.push_input(event, true)

func _capture(id: String, stage: String) -> void:
	var path: String = _capture_dir.path_join("%s_%s.png" % [id, stage])
	var image: Image = _viewport.get_texture().get_image()
	if image == null or image.get_size() != FRAME_SIZE or image.save_png(path) != OK:
		_fail("Could not write " + path)
	else:
		print(path)

static func _deadline(seconds: float) -> int:
	return Time.get_ticks_msec() + int(seconds * 1000.0)

static func _verdict(passed: bool) -> String:
	return "PASS" if passed else "FAIL"
