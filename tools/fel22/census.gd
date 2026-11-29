extends "res://tools/fel19/census.gd"
## Run each cut from a fresh Continue. Both the acceptance input and the next
## confirm go through the same viewport routing as the fel-19 census.

const Pacer = preload("res://tools/fel22/frame_pacer.gd")
const SceneProbe = preload("res://tools/fel22/scene_probe.gd")
const TimedTrace = preload("res://tools/fel22/timeline.gd")
const KeyBindings = preload("res://scripts/key_bindings.gd")
const DragRules = preload("res://scripts/card_drag_play_rules.gd")
const Settings = preload("res://scripts/settings_store.gd")
const MODE_CENSUS := "census"
const MODE_MATRIX := "matrix"
const MODE_AIM := "aim"
const MODE_EAGER := "eager"
const MODE_PATIENT := "patient"
const INTERRUPTS_MS := [0, 150, 400]
const AIM_HOLD_FRAMES := 36
const PATIENT_FRAMES := 120
const FRAMES_PER_SECOND := 60
const SETTLE_LIMIT_FRAMES := 900
const PUBLISHED_TAIL_MS := {"4": 1456, "8a": 571, "8b": 1045, "2": 591, "6": 566, "5": 581, "7a": 227, "7b": 200, "1": 598, "3": 297}

var _pacer := Pacer.new()
var _mode: String
var _baseline: bool
var _problems: int
var _movie: bool

func _initialize() -> void:
	_native = DisplayServer.get_name() != "headless"
	_movie = not Engine.get_write_movie_path().is_empty()
	if not _native:
		process_frame.connect(_pacer.pace)
		process_frame.connect(_headless_boundary.call_deferred)
	call_deferred("_run")

func _run() -> void:
	_mode = OS.get_environment("FEL22_MODE")
	if _mode.is_empty(): _mode = MODE_CENSUS
	_baseline = OS.get_environment("FEL22_BASELINE") == "1"
	if not Fixtures.configure() or CelLook.mode != "all":
		_fail("LABYRINTH_CEL_LOOK=all and isolated fixture settings are required")
		return
	print("FEL22 START mode=%s baseline=%s" % [_mode, _baseline])
	var filter: String = OS.get_environment("FEL22_ACTION")
	var output: String = OS.get_environment("FEL22_OUTPUT")
	var actions: Array[Dictionary]
	var movie_frames: Array[int]
	if _movie and filter.is_empty():
		_fail("movie takes require FEL22_ACTION")
		return
	for fixture: String in Fixtures.FIXTURES:
		for group: Array in Plans.CASES[fixture.left(2)]:
			for index: int in range(group.size()):
				var id: String = group[index]["id"]
				if not filter.is_empty() and id != filter: continue
				if _mode == MODE_AIM and id not in ["4", "1"]: continue
				if _mode == MODE_MATRIX:
					var control: Dictionary = await _take(fixture, group, index, -1)
					for delay: int in INTERRUPTS_MS:
						var sample: Dictionary = await _take(fixture, group, index, delay)
						var reason: String = _compare_interrupt(control, sample)
						_problems += int(not reason.is_empty())
						print("FEL22 INTERRUPT %s at_ms=%d %s %s" % [id, delay, "PASS" if reason.is_empty() else "FAIL", "state rail death popups" if reason.is_empty() else reason])
						sample["reason"] = reason
						actions.append(sample)
				else:
					var row: Dictionary = await _take(fixture, group, index, 0 if _mode == MODE_EAGER else -1)
					if row.is_empty(): return
					actions.append(row)
					if _movie: movie_frames.assign([row["confirm_frame"], row["end_frame"]])
					if _mode == MODE_CENSUS:
						var tail: int = roundi(float(row["blocked_tail_ms"]))
						_problems += int(not _baseline and (int(row["tail_frames"]) < 0 or int(row["tail_frames"]) > 1))
						print("FEL22 ACTION %s tail_ms=%d release_tail_ms=%d" % [id, tail, PUBLISHED_TAIL_MS[id]])
	if actions.is_empty():
		_fail("no matching takes")
		return
	var path: String = output.path_join("timeline.json")
	DirAccess.make_dir_recursive_absolute(output)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("cannot write " + path)
		return
	file.store_string(JSON.stringify({"mode": _mode, "baseline": _baseline, "actions": actions,
		"fixtures": [{"movie_frames": movie_frames}]}, "\t", false, true) + "\n")
	file.close()
	print("FEL22 %s DONE takes=%d failures=%d output=%s" % [_mode.to_upper(), actions.size(), _problems, path])
	quit(int(_problems > 0))

func _take(fixture: String, group: Array, index: int, delay_ms: int) -> Dictionary:
	print("FEL22 TAKE %s case=%s at_ms=%d" % [fixture, group[index]["id"], delay_ms])
	if not await _session.resume(self, fixture, SceneProbe): return _fail(_session.error)
	print("FEL22 CONTINUE PASS %s case=%s" % [fixture, group[index]["id"]])
	_scene = _session.scene
	_input.viewport = _session.viewport
	_input.scene = _scene
	_scene.trace = TimedTrace.new()
	if OS.get_environment("FEL22_REDUCED") == "1":
		_scene._settings["reduced_motion"] = true
		Settings.apply_settings(_scene._settings, root, false)
	var plan: Dictionary = group[index].duplicate()
	var setup: String = Plans.setup(_scene, group[0].duplicate())
	if not setup.is_empty(): return _fail(setup)
	if _mode == MODE_AIM and plan["id"] == "1":
		# Fixture 12's remaining stock hand has no legal aimed follow-up.
		# Use a second copy of the melee card against its surviving target.
		var hand: Array = _scene._combat_state["deck"]["hand"]
		var replacement: int = hand.find(plan["next_card"])
		if replacement < 0: return _fail("melee aim fixture is missing its replacement slot")
		hand[replacement] = plan["card"]
		_scene._mark_combat_preview_state_changed()
		_scene._refresh_ui()
	await _settle()
	for prior: int in range(index):
		var preceding: Dictionary = await _prepare(group[prior])
		if not _send(preceding): return _fail("could not confirm prerequisite " + str(group[prior]))
		if not await _wait_for_quiet(): return _fail("prerequisite did not finish")
	var confirm: Dictionary = await _prepare(plan)
	if confirm.is_empty(): return _fail("could not prepare " + str(plan))
	var before: Dictionary = _scene._combat_state
	var trace = _scene.trace
	var watch := FrameWitness.new()
	watch.scene = _scene
	watch.trace = trace
	watch.baseline([])
	_scene.first_waypoint = Vector2.INF
	if _movie:
		var image: Image = _session.viewport.get_texture().get_image()
		var witness_path: String = OS.get_environment("FEL22_OUTPUT").path_join("continue.png")
		if image.save_png(witness_path) != OK:
			return _fail("could not save the native witness image")
		print(witness_path)  # The visual probe runner collects emitted images from bare path lines.
	var start: int = Engine.get_process_frames()
	var movie_start: int = Engine.get_frames_drawn()
	trace.first_frame = start
	trace.origin_usec = Time.get_ticks_usec()
	if not _send(confirm): return _fail("confirm failed for " + str(plan))
	var ready_at: int = -1
	var ready_usec: int = -1
	var fade_frame: int = -1
	var checkpoint: String
	var next_action: Dictionary = group[index + 1] if index + 1 < group.size() else {}
	var before_interrupt: Dictionary = {}
	var board_settled: bool = false
	var commit_frame: int = -1
	var scheduled: int = -1
	var problem: String
	var frame: int = start
	var aim_started: bool = false
	var aim_check: Dictionary = {}
	while frame - start < SETTLE_LIMIT_FRAMES:
		await RenderingServer.frame_post_draw
		frame = Engine.get_process_frames()
		if commit_frame < 0:
			watch.sample(Time.get_ticks_usec())
			for event: Dictionary in trace.events:
				if event["type"] == "number fade starts" and not event["details"].has("sample_frame"):
					event["details"]["sample_frame"] = frame
					fade_frame = frame
		if ready_at < 0 and not _scene._animation_lock and _scene._combat_engine.is_player_turn(_scene._combat_state):
			ready_at = frame
			ready_usec = Time.get_ticks_usec()
			before_interrupt = _scene._combat_state
			checkpoint = _checkpoint_sha()
			if _mode == MODE_AIM:
				aim_started = true
				aim_check = await _aim(plan)
				problem = aim_check.get("reason", "")
				_problems += int(not problem.is_empty())
				print("FEL22 AIM %s %s %s" % [plan["id"], "PASS" if problem.is_empty() else "FAIL", problem])
				break
			if delay_ms >= 0:
				scheduled = frame + roundi(float(delay_ms * FRAMES_PER_SECOND) / 1000.0)
		if ready_at < 0: continue
		board_settled = _quiet()
		if _mode == MODE_CENSUS and board_settled: break
		if _mode == MODE_PATIENT and scheduled < 0: scheduled = ready_at + PATIENT_FRAMES
		if _mode == MODE_MATRIX and delay_ms < 0 and board_settled and scheduled < 0: scheduled = frame
		if scheduled >= 0 and frame >= scheduled and commit_frame < 0:
			var rail_before: String = _scene._turn_order_render_signature
			if not _confirm_next(plan, next_action):
				problem = "next action was rejected"
				break
			commit_frame = Engine.get_process_frames()
			var leftover: Array = _scene.board_view.presentation.get("death_animation_units", [])
			if not leftover.is_empty() or _scene._player_popup_timeline_active:
				problem = "old aftermath remained on next confirm"
			trace.mark("next confirm", "tools/fel22/census.gd", {"previous_rail": rail_before})
		elif commit_frame >= 0 and board_settled:
			if not _movie or frame >= commit_frame + PATIENT_FRAMES: break
	if ready_at < 0 or (_mode == MODE_AIM and not aim_started):
		return _fail("no input-ready boundary for " + str(plan))
	if _mode == MODE_MATRIX and commit_frame < 0 and problem.is_empty(): problem = "next confirm was never issued"
	watch.finish(_ms(Time.get_ticks_usec(), trace.origin_usec))
	var rail_ok: bool = _scene._turn_order_render_signature.get_slice("|overflow:", 0) == _scene._turn_order_signature(_scene._turn_order_rendered_entries)
	var action_outcome: Dictionary = Plans.outcome(_scene, plan, before, before_interrupt)
	if action_outcome.get("evidence", "").is_empty() or watch.first_usec < 0 or watch.contact_usec < 0:
		problem = "missing production action outcome or presentation witness"
		_problems += 1
	var correct_order: Array[Dictionary] = _scene._project_turn_order_entries(_scene._combat_state)
	var actual_order: Array = _scene._turn_order_all_entries
	var no_deaths: bool = _scene.board_view.presentation.get("death_animation_units", []).is_empty()
	var no_popups: bool = _scene.board_view.presentation.get("floating_texts", []).is_empty()
	var row: Dictionary = {
		"id": plan["id"], "mode": _mode, "at_ms": delay_ms, "reason": problem,
		"checkpoint_sha": checkpoint, "state_sha": _state_sha(), "rail_ok": rail_ok and actual_order == correct_order,
		"no_deaths": no_deaths, "no_popups": no_popups, "outcome": action_outcome,
		"first_feedback_ms": _ms(watch.first_usec, trace.origin_usec), "contact_ms": _ms(watch.contact_usec, trace.origin_usec),
		"blocked_tail_ms": _ms(ready_usec, watch.fade_usec) if watch.fade_usec >= 0 else 0.0,
		"tail_frames": ready_at - fade_frame if fade_frame >= 0 else 0,
		"first_feedback_frame": _first_event_frame(trace.events, "first feedback"),
		"ready_frame": ready_at - start, "confirm_frame": movie_start if _movie else start,
		"end_frame": Engine.get_frames_drawn() if _movie else frame, "timeline": trace.events,
		"aim": aim_check,
	}
	trace.origin_usec = 0
	await _session.release()
	return row

func _first_event_frame(events: Array, kind: String) -> int:
	for event: Dictionary in events:
		if event["type"] == kind: return event["frame"]
	return -1

func _send(confirm: Dictionary) -> bool:
	if confirm.is_empty(): return false
	var commits: int = _scene.card_commits + _scene.move_commits
	if confirm.has("key"):
		_input.tap(confirm["key"])
	else:
		_input.button(confirm["point"], true)
		_input.button(confirm["point"], false)
	return commits < _scene.card_commits + _scene.move_commits

func _select(card: String) -> bool:
	var index: int = _scene._combat_state["deck"]["hand"].find(card)
	if index < 0 or index >= 9: return false
	_input.tap(_input.digit(index))
	return _scene._selected_card_index == index

func _confirm_next(plan: Dictionary, next: Dictionary) -> bool:
	var next_card: String = next.get("card", plan.get("next_card", ""))
	if next_card.is_empty():
		var started: int = _scene.round_starts
		_input.tap(KeyBindings.physical_key(KeyBindings.PASS))
		return _scene.round_starts > started
	if not _select(next_card): return false
	for step: int in range(_scene._pending_actions.size() + 1):
		if _scene._pending_card_requires_confirmation():
			return _send({"key": _input.digit(_scene._selected_card_index)})
		var tiles: Array = _scene._pending_target_tiles
		if tiles.is_empty(): return false
		var tile: Vector2i = next.get("tile", tiles.front())
		if not tiles.has(tile): return false
		if _send({"point": _input.point_at_tile(tile)}): return true
	return false

func _quiet() -> bool:
	return not _scene._animation_lock and _scene.get("_hero_playback") == null and not _scene._turn_order_animating and not _scene._player_popup_timeline_active

func _wait_for_quiet() -> bool:
	for frame: int in range(SETTLE_LIMIT_FRAMES):
		await RenderingServer.frame_post_draw
		if _quiet(): return true
	return false

func _checkpoint_sha() -> String:
	return FileAccess.get_sha256(ProgressionStore._run_storage_path)

func _state_sha() -> String:
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(var_to_bytes(_scene._combat_state))
	return digest.finish().hex_encode()

func _compare_interrupt(control: Dictionary, sample: Dictionary) -> String:
	if control.is_empty() or sample.is_empty(): return "missing take"
	if not sample["reason"].is_empty(): return sample["reason"]
	if control["state_sha"] != sample["state_sha"]: return "serialized combat state differed"
	if control["checkpoint_sha"] != sample["checkpoint_sha"]: return "checkpoint bytes differed"
	if not sample["rail_ok"]: return "committed rail order differed"
	if not sample["no_deaths"]: return "death still visible"
	if not sample["no_popups"]: return "popup still visible"
	return ""

func _aim(plan: Dictionary) -> Dictionary:
	var death_before: Array = _scene.death_frames.duplicate()
	var popup_before: Array = _scene.board_view.presentation.get("floating_texts", []).duplicate()
	var playback: Variant = _scene.get("_hero_playback")
	var rail_cut_before_aim: bool = playback != null and playback.rail_finished
	var candidate: String = ""
	var hand: Array = _scene._combat_state["deck"]["hand"]
	for index: int in range(hand.size()):
		var options: Dictionary = _scene._card_play_options_for_index(index)
		if bool(options.get("any_playable", false)) and DragRules.preview_requires_target(options.get("play", {})):
			candidate = hand[index]
			break
	if candidate.is_empty():
		await _wait_for_quiet()
		return {"reason": "fixture has no playable aimed follow-up"}
	if not _select(candidate): return {"reason": "card selection rejected"}
	var tiles: Array = _scene._pending_target_tiles
	if tiles.is_empty(): return {"reason": "follow-up has no aim tiles"}
	var aim_frame: int = Engine.get_process_frames()
	_input.point_at_tile(tiles.front())
	var after_select: Array = _scene.death_frames.duplicate()
	var popup_after: Array = _scene.board_view.presentation.get("floating_texts", [])
	var rail_cut: bool = playback != null and playback.rail_finished
	var killed_target_is_gone: bool = true
	if plan["id"] == "4":
		var state: Dictionary = _scene._combat_state
		var tile: Vector2i = plan["tile"]
		killed_target_is_gone = not _scene._state_has_visible_enemy_at_tile(state, tile) and _scene._enemy_threat_at_tile(state, tile).is_empty()
	for frame: int in range(AIM_HOLD_FRAMES): await RenderingServer.frame_post_draw
	_input.tap(KEY_ESCAPE)
	var settled: bool = await _wait_for_quiet()
	var death_after: Array = _scene.death_frames.duplicate()
	var reason: String = ""
	if rail_cut_before_aim: reason = "rail settled before the aim forecast"
	elif not rail_cut: reason = "aim did not take ownership of the rail"
	elif death_before != after_select: reason = "aim advanced a death frame"
	elif popup_before != popup_after: reason = "aim changed existing popup playback"
	elif not settled: reason = "aftermath did not finish after cancelling aim"
	elif not killed_target_is_gone: reason = "the defeated unit remained interactive during aim"
	elif plan["id"] == "4" and (_scene.last_death_frames.is_empty() or _scene.last_death_frames != _scene.expected_death_frames):
		reason = "death did not naturally reach its final frame"
	return {"reason": reason, "card": candidate, "aim_frame": aim_frame,
		"before": death_before, "after": death_after, "rail_cut": rail_cut, "killed_target_is_gone": killed_target_is_gone}
