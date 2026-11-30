extends "res://tools/fel53/measure.gd"
## Round-2 motion and dock proof. The same gestures run on release and branch.

const SNAPBACK_LIMIT_FRAMES: int = 120

func _run() -> void:
	_configure_window(DESKTOP)
	var gestures: Dictionary = {}
	var homes: Dictionary = {}
	var focus: Dictionary = {}
	for room: String in ROOMS:
		var fixture: Dictionary = _fixture(room)
		if fixture.is_empty():
			continue
		var scene: Control = _open_scene()
		await process_frame
		for dealt: int in range(1, 9):
			var rects: Array = await _deal_home(scene, fixture, dealt)
			var anchor: Rect2 = scene._combat_objective_resource_anchor_rect()
			var envelope: Rect2 = scene._combat_dock_hand_bounds()
			homes["%s/%d" % [room, dealt]] = {
				"hud": room, "dealt": dealt, "meter_x": rects[1][4], "pass_x": rects[0][4],
				"anchor_x": anchor.position.x, "envelope_width": envelope.size.x,
			}
			if dealt >= 6:
				await _shrink_dealt_hand(scene, rects, dealt)
				print("FEL53 DOCK hand %d->0 still=%s hud=%s" % [dealt, "PASS" if not _failed else "FAIL", room])
		if room == "normal":
			gestures = await _drag_cases(scene, fixture)
			if scene.hand_box.has_method("controller_focus_for_fit"):
				await _check_target_handoffs(scene, fixture)
				focus = await _focus_sync(scene, fixture)
		scene.queue_free()
		await process_frame

	var result: Dictionary = {"gestures": gestures, "homes": homes, "focus": focus}
	var file: FileAccess = FileAccess.open(_arg("--report"), FileAccess.WRITE)
	_check(file != null, "write handoff report")
	if file != null:
		file.store_string(JSON.stringify(result, "\t") + "\n")
		file.close()
	var reference: String = _arg("--compare")
	if not reference.is_empty():
		var baseline: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(reference))
		_compare_handoff(baseline, result)
	print("FEL53 HANDOFF cases=%d dock_homes=%d %s" % [gestures.size(), homes.size(), "FAIL" if _failed else "PASS"])
	quit(1 if _failed else 0)

func _drag_cases(scene: Control, fixture: Dictionary) -> Dictionary:
	var router: Node = root.get_node("InputRouter")
	var results: Dictionary = {}
	for count: int in [7, 8]:
		var indices: Dictionary = {"first": 0, "middle": count >> 1, "last": count - 1}
		for input: String in ["mouse", "controller"]:
			for label: String in indices:
				var index: int = indices[label]
				var controller: bool = input == "controller"
				router.set_forced_state_for_test("controller" if controller else "pointer", "xbox")
				await _load_hand(scene, fixture, count)
				if controller:
					scene.set("_controller_region", "hand")
					scene.set("_controller_hand_index", -1)
					scene._controller_set_hand_focused(true)
					await _settle(scene)
					scene._controller_set_hand_index(index, true)
				else:
					scene._on_card_hover_started(index, true, false)
				await _settle(scene)
				_check(scene.hand_box.emphasized_index() == index and is_equal_approx(scene.hand_box.emphasis_strength(), 1.0), "drag fixture raised %s %s %d" % [input, label, count])
				var samples: Dictionary = {"previous": _neighbour_centers(scene, index), "peak": 0.0}
				var card: CardWidget = scene._hand_card_control(index)
				scene._on_card_drag_started(index, card.get_global_transform_with_canvas() * (card.size * 0.5))
				var first: float = _sample_step(scene, index, samples)
				_check(int(scene.get("_drag_card_index")) == index, "live drag starts for %s %s %d" % [input, label, count])
				await _settle(scene, _sample_step.bind(scene, index, samples))
				var key: String = _gesture_key("DRAG_START", count, label, input)
				results[key] = {"first": first, "peak": samples["peak"]}
				if count == 7 and input == "mouse" and label == "first":
					results[_gesture_key("DRAG_CANCEL", count, label, input)] = await _sample_cancel(scene, index)
				else:
					scene._cancel_drag_play()
				if controller:
					scene._controller_enter_board(false)
				else:
					_move_pointer(Vector2.ZERO)
				await _settle(scene)
	router.set_forced_state_for_test("pointer", "xbox")
	return results

func _sample_cancel(scene: Control, index: int) -> Dictionary:
	var samples: Dictionary = {"previous": _neighbour_centers(scene, index), "peak": 0.0}
	scene._animate_drag_cancel_to_source()
	var first: float = _sample_step(scene, index, samples)
	for frame: int in range(SNAPBACK_LIMIT_FRAMES):
		if int(scene.get("_drag_card_index")) < 0:
			break
		await process_frame
		_sample_step(scene, index, samples)
	_check(int(scene.get("_drag_card_index")) < 0, "drag snapback finished")
	var card: CardWidget = scene._hand_card_control(index)
	_move_pointer(card.get_global_transform_with_canvas() * (card.size * 0.5))
	first = maxf(first, _sample_step(scene, index, samples))
	await _settle(scene, _sample_step.bind(scene, index, samples))
	_check(scene.hand_box.emphasized_index() == index, "cancelled drag restored routed mouse hover")
	return {"first": first, "peak": samples["peak"]}

func _neighbour_centers(scene: Control, excluded: int) -> Array[Vector2]:
	var centers: Array[Vector2]
	for index: int in range(scene.hand_box.get_child_count()):
		if index != excluded:
			centers.append(_center(scene._hand_card_control(index)))
	return centers

func _sample_step(scene: Control, index: int, samples: Dictionary) -> float:
	var previous: Array = samples["previous"]
	var next: Array[Vector2] = _neighbour_centers(scene, index)
	var step: float = 0.0
	for card: int in range(next.size()):
		step = maxf(step, next[card].distance_to(previous[card]))
	samples["previous"] = next
	samples["peak"] = maxf(samples["peak"], step)
	return step

func _gesture_key(kind: String, count: int, label: String, input: String) -> String:
	return "%s count=%d index=%s input=%s" % [kind, count, label, input]

func _check_target_handoffs(scene: Control, fixture: Dictionary) -> void:
	for kind: String in ["card_aim", "movement_aim"]:
		await _load_hand(scene, fixture, 7)
		scene._on_card_hover_started(0, true, false)
		await _settle(scene)
		var before: Array[Vector2] = _neighbour_centers(scene, 0)
		if kind == "card_aim":
			await scene._on_card_pressed(0)
		else:
			scene._begin_player_movement_selection()
		_check(scene._board_targeting_active(), "test entered " + kind)
		scene.hand_box.apply_layout_immediately()
		var after: Array[Vector2] = _neighbour_centers(scene, 0)
		var step: float = 0.0
		for index: int in range(before.size()):
			step = maxf(step, absf(after[index].x - before[index].x))
		print("FEL53 TARGET_HANDOFF kind=%s first_horizontal_step=%.2f" % [kind, step])
		_check(step <= 1.0, kind + " retains the spread on the handoff frame")
		scene._cancel_card_selection()
		scene._cancel_player_movement_selection()
		await _settle(scene)

func _focus_sync(scene: Control, fixture: Dictionary) -> Dictionary:
	var router: Node = root.get_node("InputRouter")
	var samples: Dictionary = {}
	router.set_forced_state_for_test("controller", "xbox")
	await _load_hand(scene, fixture, 7)
	scene._controller_toggle_hand_focus()
	await _settle(scene)
	_check(scene.hand_box.controller_focus_for_fit(), "focus sync started with the controller hand focused")

	router.set_forced_state_for_test("pointer", "xbox")
	scene._refresh_controller_interface()
	_record_focus(scene, samples, "switch_to_pointer")
	router.set_forced_state_for_test("controller", "xbox")
	scene._refresh_controller_interface()
	_record_focus(scene, samples, "switch_to_controller")

	var state: Dictionary = scene.get("_combat_state")
	state["deck"]["hand"].clear()
	scene._mark_combat_preview_state_changed()
	scene._refresh_ui()
	scene._controller_return_to_hand_or_board()
	await _settle(scene)
	_check(scene.hand_box.get_child_count() == 0, "empty-hand focus test has zero slots")
	_record_focus(scene, samples, "empty_hand")

	await _load_hand(scene, fixture, 7)
	scene._controller_return_to_hand_or_board()
	await _settle(scene)
	_check(scene.hand_box.controller_focus_for_fit(), "Pass started with controller hand focus")
	scene._on_pass_turn_pressed(false)
	_check(bool(scene.get("_animation_lock")), "Pass sample is on the first locked frame")
	_record_focus(scene, samples, "pass_first_locked_frame")
	print("FEL53 FOCUS_SYNC switch_to_pointer=%s switch_to_controller=%s empty_hand=%s pass_first_locked_frame=%s" % [
		samples["switch_to_pointer"], samples["switch_to_controller"], samples["empty_hand"], samples["pass_first_locked_frame"],
	])
	router.set_forced_state_for_test("pointer", "xbox")
	return samples

func _record_focus(scene: Control, samples: Dictionary, stage: String) -> void:
	var live: bool = scene._controller_combat_layout_active() and bool(scene.get("_controller_hand_focused"))
	var fan: bool = scene.hand_box.controller_focus_for_fit()
	_check(fan == live, "fan tracks live scene focus at " + stage)
	samples[stage] = fan

func _compare_handoff(baseline: Dictionary, after: Dictionary) -> void:
	_check(after["gestures"].size() == 13 and baseline["gestures"].size() == 13, "12 starts and one cancellation in both builds")
	for label: String in after["gestures"]:
		var row: Dictionary = after["gestures"][label]
		var old: Dictionary = baseline["gestures"][label]
		print("FEL53 %s max_first_frame_jump=%.2f->%.2f max_any_frame_step=%.2f->%.2f" % [
			label, old["first"], row["first"], old["peak"], row["peak"],
		])
		_check(float(row["first"]) <= 1.0, label + " starts within 1 px")
		_check(float(row["peak"]) <= float(old["peak"]), label + " peak step stays within release")
	_check(after["homes"].size() == 32 and baseline["homes"].size() == 32, "all dealt counts in all HUDs")
	for key: String in after["homes"]:
		var row: Dictionary = after["homes"][key]
		var old: Dictionary = baseline["homes"][key]
		print("FEL53 DOCK_HOME hud=%s dealt=%d meter_x=%.2f->%.2f pass_x=%.2f->%.2f anchor_x=%.2f->%.2f envelope_width=%.2f->%.2f" % [
			row["hud"], row["dealt"], old["meter_x"], row["meter_x"], old["pass_x"], row["pass_x"],
			old["anchor_x"], row["anchor_x"], old["envelope_width"], row["envelope_width"],
		])
	_check(after["focus"].size() == 4, "all focus transition samples were taken")
