extends SceneTree

const Fixtures = preload("res://tools/fel19/fixtures.gd")
const Plans = preload("res://tools/fel19/plans.gd")
const InputDriver = preload("res://tools/fel19/viewport_input.gd")
const Probe = preload("res://tools/fel19/scene_probe.gd")
const Trace = preload("res://tools/fel09/timeline.gd")
const FrameWitness = preload("res://tools/fel19/frame_witness.gd")
const Capture = preload("res://tools/fel19/capture.gd")
const CelLook = preload("res://scripts/cel_look.gd")

const FEEDBACK_LIMIT_MS := 50
const TAIL_LIMIT_MS := 250
const INPUT_TIMEOUT_MS := 15000
const NATIVE_SETTLE_SECONDS := 2.0
const HEADLESS_SETTLE_SECONDS := 0.35
const HEADLESS_JSON := "res://tools/fel19/captures/headless/timeline.json"

var _native: bool
var _session := Fixtures.new()
var _input := InputDriver.new()
var _capture
var _scene: Control
var _pair_baseline: Array


func _initialize() -> void:
	_native = DisplayServer.get_name() != "headless"
	if not _native: process_frame.connect(_headless_boundary.call_deferred)
	call_deferred("_run")


func _headless_boundary() -> void:
	RenderingServer.frame_pre_draw.emit()
	RenderingServer.frame_post_draw.emit()


func _run() -> void:
	if not Fixtures.configure() or CelLook.mode != "all":
		_fail("use native.sh or set LABYRINTH_CEL_LOOK=all to establish the census settings")
		return
	var fixture_id: String = OS.get_environment("FEL19_FIXTURE")
	var capture_dir: String = OS.get_environment("FEL19_CAPTURE_DIR")
	if _native and (not Fixtures.FIXTURES.has(fixture_id) or capture_dir.is_empty()):
		_fail("use native.sh for windowed capture")
		return
	var ids: Array = [fixture_id] if _native else Fixtures.FIXTURES
	var document: Dictionary = {"mode": "native" if _native else "headless", "fixtures": [],
		"engine": Engine.get_version_info()["string"], "cel_look": "all", "ui_scale": 1.0}
	var count: int = 0
	var flagged: int = 0
	for id: String in ids:
		var fixture: Dictionary = await _fixture(id, capture_dir)
		if fixture.is_empty():
			if _capture != null: _capture.finish()
			quit(1)
			return
		document["fixtures"].append(fixture)
		print("FEL19 FIXTURE ", id)
		print("Action | Card | First feedback ms | Contact ms | Input ready ms | Last fade ms | Blocked tail ms | Flags")
		for row: Dictionary in fixture["actions"]:
			count += 1
			flagged += int(not row["flags"].is_empty())
			print("%s | %s | %s | %s | %s | %s | %s | %s" % [row["id"], row["card"], _shown(row["first_feedback_ms"]),
				_shown(row["contact_ms"]), _shown(row["input_ready_ms"]), _shown(row["last_fade_ms"]),
				_shown(row["blocked_tail_ms"]), ", ".join(row["flags"])])
	var path: String = capture_dir.path_join("timeline.json") if _native else OS.get_environment("FEL19_HEADLESS_JSON")
	if path.is_empty(): path = HEADLESS_JSON
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK:
		_fail("could not make output directory for " + path)
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("could not open " + path)
		return
	file.store_string(JSON.stringify(document, "\t", false, true) + "\n")
	file.close()
	print("FEL19 TIMELINE ", ProjectSettings.globalize_path(path))
	print("FEL19 CENSUS DONE actions=%d flagged=%d" % [count, flagged])
	quit()


func _fixture(id: String, capture_dir: String) -> Dictionary:
	var output: Dictionary = {"fixture": id, "actions": []}
	if _native:
		_capture = Capture.new()
		_capture.directory = capture_dir
		if not _capture.start(): return _fail(_capture.error)
	for group: Array in Plans.CASES[id.left(2)]:
		if not await _session.resume(self, id, Probe): return _fail(_session.error)
		print("FEL19 CONTINUE PASS %s case=%s" % [id, group[0]["id"]])
		_scene = _session.scene
		_scene.trace = Trace.new()
		_input.viewport = _session.viewport
		_input.scene = _scene
		if _native: _capture.viewport = _session.viewport
		var plan: Dictionary = group[0].duplicate()
		if _native and _capture.frames.is_empty():
			await _settle()
			if not _capture.record_continue(): return _fail(_capture.error)
		var problem: String = Plans.setup(_scene, plan)
		if not problem.is_empty(): return _fail(id + " " + problem)
		await _settle()
		var confirm: Dictionary = await _prepare(plan)
		if confirm.is_empty(): return _fail(id + " could not prepare case " + plan["id"])
		if _native:
			await _capture.start_clip(self)
			if not _capture.sample(Time.get_ticks_usec()): return _fail(_capture.error)
		for index: int in range(group.size()):
			var next: Dictionary = group[index + 1] if index + 1 < group.size() else {}
			var result: Dictionary = await _measure(plan, confirm, next)
			if result.is_empty(): return {}
			output["actions"].append(result)
			if not next.is_empty():
				# Selection was the accepted input for the previous card. Confirm
				# the already selected targetless card without another frame wait.
				plan = next.duplicate()
				confirm = {"key": result["next_key"], "rendered_baseline": _pair_baseline}
				if not _scene._pending_card_requires_confirmation():
					return _fail(id + " back-to-back follow-up is not ready to confirm")
		if _native and not await _capture.finish_clip(self, int(output["actions"].back()["ready_usec"])):
			return _fail(_capture.error)
		await _session.release()
	if _native:
		if not _capture.finish(): return _fail(_capture.error)
		output["frames"] = _capture.frames
		output["clips"] = _capture.clips
		_capture = null
	return output


func _settle() -> void:
	await create_timer(NATIVE_SETTLE_SECONDS if _native else HEADLESS_SETTLE_SECONDS).timeout
	while _scene._board_centering_tween != null and _scene._board_centering_tween.is_running():
		await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw


func _prepare(plan: Dictionary) -> Dictionary:
	var card: String = plan.get("card", "")
	if card.is_empty():
		var hero: Vector2i = _scene._combat_state["player"]["pos"]
		var hero_point: Vector2 = _input.point_at_tile(hero)
		_input.button(hero_point, true)
		_input.button(hero_point, false)
		if not _scene._player_movement_selected or not _scene._player_movement_target_tiles.has(plan["tile"]): return {}
	else:
		var index: int = _scene._combat_state["deck"]["hand"].find(card)
		if index < 0 or index >= 9: return {}
		var code: Key = _input.digit(index)
		_input.tap(code)
		if _scene._selected_card_index != index: return {}
		if not plan.has("tile"):
			await _settle()
			return {"key": code} if _scene._pending_card_requires_confirmation() else {}
		if not _scene._pending_target_tiles.has(plan["tile"]): return {}
	var point: Vector2 = _input.point_at_tile(plan["tile"])
	await _settle()
	point = _input.point_at_tile(plan["tile"])
	return {"point": point}


func _measure(plan: Dictionary, confirm: Dictionary, next: Dictionary) -> Dictionary:
	var before: Dictionary = _scene._combat_state
	var after: Dictionary
	var watch := FrameWitness.new()
	var trace = Trace.new()
	watch.trace = trace
	watch.scene = _scene
	_scene.trace = trace
	_scene.first_waypoint = Vector2.INF
	var initial_card_commits: int = _scene.card_commits
	var initial_move_commits: int = _scene.move_commits
	var next_card: String = next.get("card", plan.get("next_card", ""))
	var next_index: int = -1
	var next_code: Key
	if not next_card.is_empty():
		var hand: Array = before["deck"]["hand"].duplicate()
		if plan.has("card"): hand.erase(plan["card"])
		next_index = hand.find(next_card)
		if next_index < 0 or next_index >= 9: return _fail("cannot find the follow-up card " + next_card)
		next_code = _input.digit(next_index)
	if confirm.has("point"): _input.button(confirm["point"], true)
	watch.baseline(confirm.get("rendered_baseline", []))
	var first_frame: int = _capture.frames.size() - 1 if _native else -1
	trace.origin_usec = Time.get_ticks_usec()
	trace.mark("confirm input", "tools/fel19/viewport_input.gd", {}, 0.0)
	if confirm.has("key"): _input.tap(confirm["key"])
	else: _input.button(confirm["point"], false)
	if _scene.card_commits == initial_card_commits and _scene.move_commits == initial_move_commits:
		return _fail("confirm did not enter the production commit path for case " + plan["id"])

	var sent: int = 0
	var accept_return_usec: int = 0
	var attempts: int = 0
	var accepted: bool = false
	var last_boundary: int = 0
	var feedback_frame: int = -1
	var contact_frame: int = -1
	var origin: int = trace.origin_usec
	while not accepted:
		await RenderingServer.frame_post_draw
		last_boundary = Time.get_ticks_usec()
		watch.sample(last_boundary)
		if _native:
			if not _capture.sample(last_boundary): return _fail(_capture.error)
			if watch.first_usec == last_boundary: feedback_frame = _capture.frames.size() - 1
			if watch.contact_usec == last_boundary: contact_frame = _capture.frames.size() - 1
		if trace.now_ms() >= INPUT_TIMEOUT_MS:
			return _fail("no next input accepted for case " + plan["id"])
		after = _scene._combat_state
		if not next.is_empty() and not _scene._animation_lock:
			_pair_baseline = watch.signature()
		attempts += 1
		# The endpoint event belongs to the next interaction, including any
		# presentation it submits synchronously on the current frame.
		trace.origin_usec = 0
		if next_index >= 0:
			sent = Time.get_ticks_usec()
			_input.tap(next_code)
			accepted = _scene._selected_card_index == next_index and _scene._card_id_for_hand_index(next_index) == next_card
		else:
			var hero: Vector2i = after["player"]["pos"]
			var point: Vector2 = _input.point_at_tile(hero)
			_input.button(point, true)
			sent = Time.get_ticks_usec()
			_input.button(point, false)
			accepted = _scene._player_movement_selected
		accept_return_usec = Time.get_ticks_usec()
		trace.origin_usec = origin
	var ready: float = _ms(sent, trace.origin_usec)
	if watch.first_usec < 0 or watch.contact_usec < 0:
		return _fail("missing presentation witness for case %s first=%s contact=%s" % [plan["id"], watch.first_usec, watch.contact_usec])
	var acceptance: String = "%s entered card selection" % next_card if next_index >= 0 else "hero tile opened movement selection"
	var input_source: String = "scripts/combat_keyboard_shortcuts.gd:9" if next_index >= 0 else "scripts/run_scene.gd:21405"
	trace.mark("hero input accepted", input_source, {"witness": acceptance, "attempts": attempts}, ready)
	watch.finish(_ms(last_boundary, trace.origin_usec))
	var feedback: float = _ms(watch.first_usec, trace.origin_usec)
	var fade: Variant = _ms(watch.fade_usec, trace.origin_usec) if watch.fade_usec >= 0 else null
	var tail: Variant = ready - fade if fade != null else null
	var flags: Array[String]
	if feedback > FEEDBACK_LIMIT_MS: flags.append("first feedback")
	if plan.has("limit") and ready > int(plan["limit"]): flags.append("input ready")
	if tail != null and tail > TAIL_LIMIT_MS: flags.append("blocked tail")
	var outcome: Dictionary = Plans.outcome(_scene, plan, before, after)
	if outcome["evidence"].is_empty():
		return _fail("unexpected production outcome for case %s: %s" % [plan["id"], outcome])
	var result: Dictionary = {
		"id": plan["id"], "kind": plan["kind"], "card": plan.get("card", "—"),
		"setup": plan.get("setup", "Saved hand and state"), "outcome": outcome,
		"first_feedback_ms": feedback, "contact_ms": _ms(watch.contact_usec, trace.origin_usec),
		"last_fade_ms": fade, "input_ready_ms": ready, "blocked_tail_ms": tail, "flags": flags,
		"confirm_usec": trace.origin_usec, "ready_usec": sent, "accept_return_usec": accept_return_usec,
		"input_attempts": attempts, "number_fade_witness": watch.fade_witness(),
		"input_witness": acceptance, "next_key": next_code, "limit": plan.get("limit"),
		"first_frame": first_frame, "last_frame": _capture.frames.size() - 1 if _native else -1,
		"feedback_frame": feedback_frame, "contact_frame": contact_frame,
		"timeline": trace.events,
	}
	trace.origin_usec = 0
	return result


func _ms(usec: int, origin: int) -> float:
	return (usec - origin) / 1000.0


func _shown(value: Variant) -> String:
	return "—" if value == null else "%.1f" % value


func _fail(message: String) -> Dictionary:
	printerr("FEL19 FAIL " + message)
	quit(1)
	return {}
