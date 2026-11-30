extends "res://tools/fel53/capture.gd"
## Fixed-frame comparison on the review's real combat fixture.
const DragFixture = preload("res://tests/suites/card_drag_play_suite.gd")
const Fan = preload("res://scripts/hand_fan_container.gd")
const REVIEW_HAND: Array[String] = Array(["bone_dart", "quick_stab", "sidestep_slash", "thunderline",
	"patch_up", "bone_dart", "quick_stab", "guarded_step", "waning_pulse"], TYPE_STRING, "", null)
const REVIEW_SEED: int = 93291
const REVIEW_ENEMY := Vector2i(3, 4)
const HUD_EDGE_CHANGE: float = 80.0
const WIDER_VIEWPORT := Vector2i(2000, 1080)
const STEP_SECONDS: float = 1.0 / 60.0
const TRACE_FRAMES: int = 22
const PIXEL_LIMIT: float = 0.5

func _run() -> void:
	_configure_window(DESKTOP)
	var source_only: bool = OS.get_cmdline_user_args().has("--source-only")
	var chains: Dictionary = {}
	if not source_only:
		for cards: int in [6, 7, 8]:
			for sequence: String in ["fit", "target_cancel", "resize", "add", "remove"]:
				if not _arg("--sequence").is_empty() and sequence != _arg("--sequence"):
					continue
				for k: int in [1, 2, 3, 5, 8]:
					var label: String = "cards=%d seq=%s k=%d" % [cards, sequence, k]
					chains[label] = await _chain(cards, sequence, k)
	var sources: Dictionary = {}
	for k: int in [1, 2, 3]:
		sources[str(k)] = await _source(k)
	var reduced: Dictionary = {} if source_only else await _reduced()
	var result: Dictionary = {"chains": chains, "sources": sources, "reduced": reduced}
	var file: FileAccess = FileAccess.open(_arg("--report"), FileAccess.WRITE)
	_check(file != null, "write chained handoff report")
	if file != null:
		file.store_string(JSON.stringify(result, "\t") + "\n")
		file.close()
	if not _arg("--compare").is_empty():
		_compare(result, _read_report("--compare"), _read_report("--source-reference"))
	print("FEL53 CHAIN CHECK cases=%d %s" % [chains.size(), "FAIL" if _failed else "PASS"])
	quit(1 if _failed else 0)

func _drag(cards: int, index: int = 0) -> Node:
	root.size = DESKTOP
	var scene: Node = await DragFixture._live_instance(self, _check, REVIEW_HAND.front(), REVIEW_ENEMY, REVIEW_SEED)
	_replace_hand(scene, REVIEW_HAND.slice(0, cards))
	await _settle(scene)
	scene._set_hand_emphasized_index(index, false)
	scene.hand_box.apply_layout_immediately()
	await _settle(scene)
	var card: CardWidget = scene._hand_card_control(index)
	scene._on_card_drag_started(index, card.get_global_transform_with_canvas() * (card.size * 0.5))
	_check(scene.get("_drag_card_index") == index, "review fixture started the drag at slot %d" % index)
	return scene

func _replace_hand(scene: Node, hand: Array[String]) -> void:
	var state: Dictionary = scene.get("_combat_state")
	state["deck"]["hand"] = hand
	scene._mark_combat_preview_state_changed()
	scene._refresh_ui()

func _chain(cards: int, sequence: String, k: int) -> Dictionary:
	var scene: Node = await _drag(cards)
	var fan: HandFanContainer = scene.hand_box
	for tick: int in range(k):
		await process_frame
	var trace: Array[Dictionary]
	trace.append(_observe(fan))
	match sequence:
		"fit":
			var key: Vector3 = scene.get("_hand_hud_fit_key")
			key.x += HUD_EDGE_CHANGE
			scene._configure_combat_hand_layout(cards, fan.get_child(0).custom_minimum_size, key)
		"target_cancel":
			await scene._enter_drag_targeting()
			_check(bool(scene.get("_drag_targeting_active")), "chain entered board targeting")
		"resize":
			root.size = WIDER_VIEWPORT
		"add", "remove":
			var deck: Dictionary = scene.get("_combat_state")["deck"]
			if sequence == "add":
				HandInstances.append(deck, REVIEW_HAND[cards])
			else:
				HandInstances.remove_at(deck, cards - 1)
			scene._mark_combat_preview_state_changed()
			scene._refresh_ui()
	fan.apply_layout_immediately()
	trace.append(_observe(fan))
	for tick: int in range(TRACE_FRAMES):
		if sequence == "target_cancel" and tick == k:
			scene._animate_drag_cancel_to_source()
			fan.apply_layout_immediately()
			var sample: Dictionary = _observe(fan)
			sample["same_frame"] = true
			trace.append(sample)
		await process_frame
		trace.append(_observe(fan))
		if sequence == "resize" and tick == 0:
			_check(not fan.is_processing() and not fan.is_sliding(), "viewport snap ends the active hand motion")
	_check(not fan.is_processing(), "fan idle after %s/%d/%d" % [sequence, cards, k])
	scene.queue_free()
	await process_frame
	return _score_resize(trace) if sequence == "resize" else _score(trace)

func _observe(fan: HandFanContainer) -> Dictionary:
	var records: Dictionary = {}
	var active: int = fan.emphasized_index()
	for index: int in range(1, fan.get_child_count()):
		var slot: Control = fan.get_child(index)
		var target: float = fan.resting_slot_rect(slot).get_center().x
		if active >= 0 and active != index:
			var shift: float = Fan.emphasis_side_shift_for_layout(slot.custom_minimum_size, fan.resting_gap(), 1.0, float(fan.get("_spread_scale")))
			target += -shift if index < active else shift
		records[slot.get_instance_id()] = {"x": _center(slot).x, "target": target}
	return {"cards": records, "same_frame": false}

func _center(control: Control) -> Vector2:
	return control.get_global_transform() * (control.size * 0.5)

func _score(trace: Array[Dictionary]) -> Dictionary:
	var first: float = 0.0
	var peak_over: float = 0.0
	var peak_sample: Dictionary = {}
	var paths: Dictionary = {}
	var original_cards: Dictionary = trace[0]["cards"]
	for frame: int in range(1, trace.size()):
		var previous: Dictionary = trace[frame - 1]["cards"]
		var same_frame: bool = frame == 1 or trace[frame]["same_frame"]
		for id: int in trace[frame]["cards"]:
			# A newly added card has no previously drawn handoff origin.
			if not original_cards.has(id) or not previous.has(id):
				continue
			var before: Dictionary = previous[id]
			var after: Dictionary = trace[frame]["cards"][id]
			var step: float = absf(after["x"] - before["x"])
			if frame == 1:
				first = maxf(first, step)
			var old_path: Dictionary = paths.get(id, {"origin": before["x"], "target": before["target"], "ticks": 0})
			var changed: bool = absf(after["target"] - old_path["target"]) > 0.01
			var allowance: float = 0.0 if same_frame else _expected_step(old_path)
			if changed or frame == 1 or same_frame:
				var origin: float = before["x"] if same_frame else after["x"]
				var ticks: int = 0
				if changed and not same_frame:
					# A deferred reflow may happen before or after this frame's
					# motion tick. Adopt the new clock if the frame moved toward
					# the new target by more than the outgoing ease allows.
					var travel: float = after["x"] - before["x"]
					var distance: float = after["target"] - before["x"]
					if step > allowance + 0.01 and travel * distance > 0.0:
						origin = before["x"]
						ticks = 1
						allowance = absf(distance) * (1.0 - _ease_left(1))
				paths[id] = {"origin": origin, "target": after["target"], "ticks": ticks}
			else:
				old_path["ticks"] += 1
				paths[id] = old_path
			if step - allowance > peak_over:
				peak_over = step - allowance
				peak_sample = {"frame": frame, "step": step, "allowance": allowance, "before": before, "after": after}
	return {"first": first, "over": peak_over, "peak_sample": peak_sample}

func _expected_step(path: Dictionary) -> float:
	var tick: int = path["ticks"]
	return absf(path["target"] - path["origin"]) * (_ease_left(tick) - _ease_left(tick + 1))

func _score_resize(trace: Array[Dictionary]) -> Dictionary:
	# The viewport move itself is a snap. Every sample starting on the next
	# frame must already match the new settled hand.
	var final_cards: Dictionary = trace.back()["cards"]
	var peak: float = 0.0
	for frame: int in range(2, trace.size()):
		for id: int in trace[frame]["cards"]:
			peak = maxf(peak, absf(trace[frame]["cards"][id]["x"] - final_cards[id]["x"]))
	return {"first": peak, "over": peak, "peak_sample": {}, "viewport_snap": true}

func _ease_left(tick: int) -> float:
	return pow(maxf(0.0, 1.0 - float(tick) * STEP_SECONDS / Fan.SPREAD_EASE_SECONDS), 3.0)

func _source(k: int) -> Array:
	var scene: Node = await _drag(7)
	var slot: Control = scene.hand_box.get_child(0)
	var trace: Array = []
	for tick: int in range(k):
		trace.append(_quad(scene.get("_drag_card_proxy")))
		await process_frame
	await scene._enter_drag_targeting()
	scene.hand_box.apply_layout_immediately()
	_check(slot.is_visible_in_tree(), "aim restored the source slot")
	for tick: int in range(TRACE_FRAMES):
		trace.append(_quad(slot))
		await process_frame
	scene.queue_free()
	await process_frame
	return trace

func _quad(control: Control) -> Array:
	var pose: Transform2D = control.get_global_transform()
	var points: Array = []
	for local: Vector2 in [Vector2.ZERO, Vector2(control.size.x, 0), control.size, Vector2(0, control.size.y)]:
		var point: Vector2 = pose * local
		points.append([point.x, point.y])
	return points

func _reduced() -> Dictionary:
	var scene: Node = await _drag(7)
	var fan: HandFanContainer = scene.hand_box
	await process_frame
	fan.spread_ease_enabled = false
	fan.set_emphasized_index(-1, false)
	fan.apply_layout_immediately()
	var maximum: float = 0.0
	for slot: Control in fan.get_children():
		maximum = maxf(maximum, absf(_center(slot).x - fan.resting_slot_rect(slot).get_center().x))
	var result: Dictionary = {"offset": maximum, "process_after": fan.is_processing()}
	scene.queue_free()
	await process_frame
	return result

func _read_report(option: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(_arg(option)))

func _compare(after: Dictionary, before: Dictionary, source_reference: Dictionary) -> void:
	_check(after["chains"].size() == (75 if _arg("--sequence").is_empty() else 15), "all requested chained cases were measured")
	for label: String in after["chains"]:
		var row: Dictionary = after["chains"][label]
		var old: Dictionary = before["chains"][label]
		if row.get("viewport_snap", false):
			print("FEL53 CHAIN %s viewport_snap_off_target_px=%.2f" % [label, row["over"]])
			_check(float(row["over"]) <= 0.005, label + " snaps to the viewport target")
		else:
			print("FEL53 CHAIN %s first_frame_jump=%.2f->%.2f max_step_over_ease=%.2f->%.2f" % [
				label, old["first"], row["first"], old["over"], row["over"],
			])
			_check(float(row["over"]) <= PIXEL_LIMIT, label + " stays within the ease budget: " + str(row["peak_sample"]))
	for k: String in after["sources"]:
		var peak: float = _quad_diff(after["sources"][k], source_reference["sources"][k])
		print("FEL53 SOURCE_SLOT k=%s max_diff_vs_r1=%.2f" % [k, peak])
		_check(peak <= PIXEL_LIMIT, "source slot and proxy match round 1 for k=" + k)
	var reduced: Dictionary = after["reduced"]
	print("FEL53 REDUCED mid_handoff_offset=%.2f process_after=%s" % [reduced["offset"], reduced["process_after"]])
	_check(float(reduced["offset"]) <= 0.001 and not reduced["process_after"], "Reduced Motion snaps and stops the handoff")

func _quad_diff(after: Array, before: Array) -> float:
	var peak: float = 0.0
	for frame: int in range(after.size()):
		for corner: int in range(4):
			var a: Array = after[frame][corner]
			var b: Array = before[frame][corner]
			peak = maxf(peak, Vector2(a[0], a[1]).distance_to(Vector2(b[0], b[1])))
	return peak
