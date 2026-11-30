extends "res://tools/fel53/capture.gd"
## Run before and after the patch with the same verified inspection saves.

const Geometry = preload("res://tools/fel53/card_geometry.gd")
const Specials = preload("res://scripts/special_encounter_library.gd")
const Objective = preload("res://scripts/combat_objective_rules.gd")
const Budget = preload("res://scripts/combat_hand_budget.gd")
const ROOMS: Array[String] = Array(["normal", "objective", "guardian", "dragon"], TYPE_STRING, "", null)
const LEFT_FIELDS: Array[String] = Array(["_combat_objective_hud", "_battlefield_rule_hud", "_play_meter", "_movement_meter", "_movement_undo_button"], TYPE_STRING, "", null)
const RIGHT_FIELDS: Array[String] = Array(["_pass_preview_overlay", "draw_pile", "discard_pile"], TYPE_STRING, "", null)
const DOCK_FIELDS: Array[String] = Array(["_pass_preview_overlay", "_play_meter", "_movement_meter", "_combat_objective_hud"], TYPE_STRING, "", null)
const METRIC_KEYS: Array[String] = Array(["stride", "frame_overlap_px", "covered_title", "covered_icons"], TYPE_STRING, "", null)
const INTERACTION_INDEX: int = 0
const READY_WAVE_SAMPLE_FRAMES: int = 25

var _geometry := Geometry.new()

func _run() -> void:
	var deck: bool = OS.get_cmdline_user_args().has("--deck")
	_configure_window(DECK if deck else DESKTOP)
	var results: Dictionary = {"rest": [], "small": {}, "hover_small": {}, "hover": [], "dock": []}
	var rooms: Array[String] = ROOMS.slice(0, 1) if deck else ROOMS
	for room: String in rooms:
		var fixture: Dictionary = _fixture(room)
		if fixture.is_empty():
			continue
		var scene: Control = _open_scene()
		await process_frame
		for count: int in range(5, 9 if deck else 11):
			await _load_hand(scene, fixture, count)
			results["rest"].append(_rest(scene, room, count))
		if not deck:
			_check_variant(scene, room)
			if room == "normal":
				results["small"] = await _small(scene, fixture)
				for count: int in range(1, 5):
					results["hover_small"][str(count)] = await _hover_inputs(scene, fixture, room, count, results["hover"])
				results["dock"] = await _dock(scene, fixture)
			for count: int in range(5, 9):
				var poses: Dictionary = await _hover_inputs(scene, fixture, room, count, results["hover"])
				if room == "normal" and count == 5:
					results["hover_small"]["5"] = poses
			if room == "normal" and not _arg("--compare").is_empty():
				await _check_ready_wave(scene, fixture)
		scene.queue_free()
		await process_frame

	var path: String = _arg("--report")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "write report " + path)
	if file != null:
		file.store_string(JSON.stringify(results, "\t") + "\n")
		file.close()
	var baseline: String = _arg("--compare")
	if not baseline.is_empty():
		var reference: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(baseline))
		var round_zero: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_arg("--round-zero")))
		_compare(reference, round_zero, JSON.parse_string(FileAccess.get_file_as_string(path)), deck)
	print("FEL53 MEASURE %dx%d rest=%d %s" % [root.size.x, root.size.y, results["rest"].size(), "FAIL" if _failed else "PASS"])
	quit(1 if _failed else 0)

func _check_variant(scene: Control, room: String) -> void:
	var state: Dictionary = scene.get("_combat_state")
	var objective: Dictionary = state.get("objective", {})
	var title: String = Objective.hud_title_for_objective(objective)
	if room == "objective":
		var label: Label = scene.get("_combat_objective_hud").get("_title")
		var font: Font = label.get_theme_font("font")
		var width: float = font.get_string_size(title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		for variant: Dictionary in Specials.definition("warband")["variants"].values():
			var candidate: String = Objective.hud_title_for_objective({
				"type": Objective.KILL_LEADER, "special_type": "warband", "leader_display_name": variant["title"],
			})
			var candidate_width: float = font.get_string_size(candidate.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			_check(width >= candidate_width, "Objective fixture title width %.2f < %.2f for %s" % [width, candidate_width, candidate])
	if room == "guardian":
		_check(scene.get("_battlefield_rule_hud").is_visible_in_tree(), "Guardian battlefield rule is visible")
	if room == "dragon":
		_check(scene.get("_boss_health_overlay").is_visible_in_tree(), "dragon boss bar is visible")
	print("FEL53 FIXTURE %s title=%s" % [room, title])

func _rest(scene: Control, room: String, count: int) -> Dictionary:
	var hand: Array[CardWidget] = _hand(scene)
	_check(hand.size() == count and scene.hand_box.emphasized_index() == -1, "%s %d reached rest" % [room, count])
	var frames: Array[Geometry.Frame]
	var bounds := Rect2()
	for card: CardWidget in hand:
		var frame: Geometry.Frame = _geometry.frame_for(card)
		frames.append(frame)
		var outer: Rect2 = _geometry.outer_bounds(card, frame)
		bounds = bounds.merge(outer) if bounds.has_area() else outer
	var covered_titles: int = 0
	var covered_rules: int = 0
	var max_overlap: int = 0
	for index: int in range(hand.size() - 1):
		var next: Geometry.Frame = frames[index + 1]
		covered_titles += int(Geometry.covered_title(hand[index], next))
		covered_rules += int(Geometry.covered_rules(hand[index], next))
		max_overlap = maxi(max_overlap, Geometry.midline_overlap(frames[index], next))
	var edges: Vector2 = _rest_column_edges(scene)
	var stride: float = (_center(hand.back()).x - _center(hand.front()).x) / float(count - 1)
	return {
		"count": count, "hud": room, "stride": stride, "frame_overlap_px": max_overlap,
		"covered_title": covered_titles, "covered_icons": covered_rules,
		"left_clear": bounds.position.x - edges.x, "right_clear": edges.y - bounds.end.x,
	}

func _small(scene: Control, fixture: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for count: int in range(1, 6):
		await _load_hand(scene, fixture, count)
		var states: Dictionary = {"rest": _poses(scene)}
		scene._on_card_hover_started(INTERACTION_INDEX, true, false)
		await _settle(scene)
		_check(scene.hand_box.emphasized_index() == INTERACTION_INDEX, "small hand reached hover")
		states["hover"] = _poses(scene)
		scene._on_card_hover_ended(INTERACTION_INDEX)
		await _settle(scene)
		await scene._on_card_pressed(INTERACTION_INDEX)
		await _settle(scene)
		_check(scene._targeted_card_aiming_active(), "small hand reached targeted aim")
		var targets: Array = scene.get("_pending_target_tiles")
		if not targets.is_empty():
			scene._on_board_tile_hovered(targets.front())
			await _settle(scene)
		states["aim"] = _poses(scene)
		scene._cancel_card_selection()
		await _settle(scene)
		var card: CardWidget = scene._hand_card_control(INTERACTION_INDEX)
		scene._on_card_drag_started(INTERACTION_INDEX, card.get_global_transform_with_canvas() * (card.size * 0.5))
		await _settle(scene)
		var proxy: Control = scene.get("_drag_card_proxy")
		_check(int(scene.get("_drag_card_index")) == INTERACTION_INDEX and proxy != null, "small hand reached real drag")
		states["drag"] = [_poses(scene), _pose(proxy) if proxy != null else []]
		result[str(count)] = states
		scene._cancel_drag_play()
		await _settle(scene)
	return result

func _hover_inputs(scene: Control, fixture: Dictionary, room: String, count: int, rows: Array) -> Dictionary:
	var router: Node = root.get_node("InputRouter")
	var poses: Dictionary = {}
	for input: String in ["mouse", "controller"]:
		var controller: bool = input == "controller"
		router.set_forced_state_for_test("controller" if controller else "pointer", "xbox")
		await _load_hand(scene, fixture, count)
		if controller:
			scene.set("_controller_region", "hand")
			scene.set("_controller_hand_index", -1)
			scene._controller_set_hand_focused(true)
			await _settle(scene)
		var hand: Array[CardWidget] = _hand(scene)
		var centers: Array[float]
		for card: CardWidget in hand:
			centers.append(_center(card).x)
		var samples: Array = []
		for index: int in range(count):
			var metrics: Dictionary = {"left_clear": INF, "right_clear": INF, "overlaps_hud": 0}
			if controller:
				scene._controller_set_hand_index(index, true)
			else:
				scene._on_card_hover_started(index, true, false)
			await _settle(scene, _sample_hover.bind(scene, metrics))
			_check(scene.hand_box.emphasized_index() == index and is_equal_approx(scene.hand_box.emphasis_strength(), 1.0), "%s %s %d/%d reached full emphasis" % [room, input, index, count])
			var shifts := Vector2.ZERO
			if index > 0:
				shifts.x = centers.front() - _center(hand.front()).x
			if index + 1 < hand.size():
				shifts.y = _center(hand.back()).x - centers.back()
			if count >= 5:
				metrics.merge({"input": input, "count": count, "hud": room, "index": index, "shift_left": shifts.x, "shift_right": shifts.y})
				rows.append(metrics)
			if count <= 5:
				samples.append(_poses(scene))
		if controller:
			scene._controller_enter_board(false)
			router.set_forced_state_for_test("pointer", "xbox")
			scene._refresh_controller_interface()
			await _settle(scene)
		else:
			scene._on_card_hover_ended(count - 1)
			var exit: Callable = _sample_hover.bind(scene, rows.back()) if count >= 5 else Callable()
			await _settle(scene, exit)
		poses[input] = samples
	return poses

func _sample_hover(scene: Control, metrics: Dictionary) -> void:
	var edges: Vector2 = _column_edges(scene)
	var bounds := Rect2()
	for card: CardWidget in _hand(scene):
		var frame: Geometry.Frame = _geometry.frame_for(card)
		var outer: Rect2 = _geometry.outer_bounds(card, frame)
		bounds = bounds.merge(outer) if bounds.has_area() else outer
	var left: float = bounds.position.x - edges.x
	var right: float = edges.y - bounds.end.x
	metrics["left_clear"] = minf(float(metrics["left_clear"]), left)
	metrics["right_clear"] = minf(float(metrics["right_clear"]), right)
	metrics["overlaps_hud"] = maxi(int(metrics["overlaps_hud"]), int(left < 0.0) + int(right < 0.0))

func _check_ready_wave(scene: Control, fixture: Dictionary) -> void:
	await _load_hand(scene, fixture, 7)
	scene._on_card_hover_started(0, true, false)
	await _settle(scene)
	var card: CardWidget = scene._hand_card_control(0)
	card.play_ready_wave()
	_check(bool(card.get_meta("ready_wave_active", false)), "ready wave started while the first card was raised")
	var metrics: Dictionary = {"left_clear": INF, "right_clear": INF, "overlaps_hud": 0}
	for frame: int in range(READY_WAVE_SAMPLE_FRAMES):
		_sample_hover(scene, metrics)
		await process_frame
	var clear: bool = minf(metrics["left_clear"], metrics["right_clear"]) >= Budget.COLUMN_GAP_PX
	print("FEL53 READY_WAVE count=7 index=0 left_clear=%.2f right_clear=%.2f %s" % [
		metrics["left_clear"], metrics["right_clear"], "PASS" if clear else "FAIL",
	])
	_check(clear, "parked hover remains inside the HUD while the independent ready wave scales its face")

func _deal_home(scene: Control, fixture: Dictionary, dealt: int) -> Array:
	await _load_hand(scene, fixture, dealt)
	scene.get("_combat_hud_layout").begin_deal(scene)
	await _settle(scene)
	return _dock_rects(scene)

func _dock(scene: Control, fixture: Dictionary, dealt: int = 7) -> Array:
	var home: Array = await _deal_home(scene, fixture, dealt)
	return await _shrink_dealt_hand(scene, home, dealt)

func _shrink_dealt_hand(scene: Control, home: Array, dealt: int) -> Array:
	var result: Array = [home]
	var verify: Callable = func() -> void:
		_check(_dock_rects(scene) == home, "dock held all four rects this frame")
	for count: int in range(dealt - 1, -1, -1):
		var state: Dictionary = scene.get("_combat_state")
		var before: Array = state["deck"]["hand"]
		var origins: Dictionary = scene._hand_close_slide_origins(before, count)
		state["deck"]["hand"] = before.slice(0, count)
		scene._mark_combat_preview_state_changed()
		scene._refresh_ui()
		scene._begin_hand_close_slide(origins)
		await _settle(scene, verify)
		_check(scene.hand_box.get_child_count() == count, "dock shrink presented %d cards" % count)
		result.append(_dock_rects(scene))
	return result

func _dock_rects(scene: Control) -> Array:
	var rects: Array = []
	for field: String in DOCK_FIELDS:
		rects.append(_pose(scene.get(field)))
	return rects

func _column_edges(scene: Control) -> Vector2:
	var key: Vector3 = Budget.fit_key(scene, scene.hand_box.get_child_count())
	var canvas: Transform2D = root.get_stretch_transform()
	return Vector2((canvas * Vector2(key.x, 0.0)).x, (canvas * Vector2(key.y, 0.0)).x)

# Use the same live HUD rects as round 0 for the retained REST comparison.
func _rest_column_edges(scene: Control) -> Vector2:
	var edges := Vector2(-INF, INF)
	for field: String in LEFT_FIELDS:
		var column: Control = scene.get(field)
		if column != null and column.is_visible_in_tree() and column.size.x > 0.0:
			var rect: Rect2 = Geometry.Frame.screen_transform(column) * Rect2(Vector2.ZERO, column.size)
			edges.x = maxf(edges.x, rect.end.x)
	for field: String in RIGHT_FIELDS:
		var column: Control = scene.get(field)
		if column != null and column.is_visible_in_tree() and column.size.x > 0.0:
			var rect: Rect2 = Geometry.Frame.screen_transform(column) * Rect2(Vector2.ZERO, column.size)
			edges.y = minf(edges.y, rect.position.x)
	return edges

func _hand(scene: Control) -> Array[CardWidget]:
	var cards: Array[CardWidget]
	for index: int in range(scene.hand_box.get_child_count()):
		var card: CardWidget = scene._hand_card_control(index)
		_check(card.is_visible_in_tree(), "resting CardWidget is visible")
		cards.append(card)
	return cards

func _center(card: CardWidget) -> Vector2:
	return Geometry.Frame.screen_transform(card) * (card.size * 0.5)

func _poses(scene: Control) -> Array:
	var poses: Array = []
	for index: int in range(scene.hand_box.get_child_count()):
		var card: CardWidget = scene._hand_card_control(index)
		var font_size: int = card.title_label.get_theme_font_size("font_size")
		poses.append([_pose(card), _pose(card.title_label), font_size, card.is_visible_in_tree()])
	return poses

func _pose(control: Control) -> Array:
	var t: Transform2D = Geometry.Frame.screen_transform(control)
	return [t.x.x, t.x.y, t.y.x, t.y.y, t.origin.x, t.origin.y, control.size.x, control.size.y]

func _compare(before: Dictionary, round_zero: Dictionary, after: Dictionary, deck: bool) -> void:
	_check(before["rest"].size() == after["rest"].size(), "release and branch cover the same REST cases")
	for index: int in range(after["rest"].size()):
		var row: Dictionary = after["rest"][index]
		var baseline: Dictionary = before["rest"][index]
		_check(row == round_zero["rest"][index], "REST matches round 0 at %s/%d" % [row["hud"], row["count"]])
		_check(row["count"] == baseline["count"] and row["hud"] == baseline["hud"], "REST labels match release")
		var metrics: Array[String]
		for key: String in METRIC_KEYS:
			var format: String = "%.2f" if key == "stride" else "%d"
			metrics.append(key + "=" + (format % baseline[key]) + "->" + (format % row[key]))
		print("FEL53 REST count=%d hud=%s %s left_clear=%.2f right_clear=%.2f" % [
			row["count"], row["hud"], " ".join(metrics), row["left_clear"], row["right_clear"],
		])
		if not deck:
			_check(minf(row["left_clear"], row["right_clear"]) >= Budget.COLUMN_GAP_PX, "REST keeps 16 px at %s/%d" % [row["hud"], row["count"]])
	if deck:
		return
	for count: int in range(1, 6):
		var key: String = str(count)
		var identical: bool = before["small"][key] == after["small"][key]
		print("FEL53 SMALL count=%d identical=%s" % [count, "PASS" if identical else "FAIL"])
		_check(identical, "small hand %d retained exact rest, hover, aim and drag transforms" % count)
	for count: int in range(1, 6):
		var key: String = str(count)
		var identical: bool = before["hover_small"][key] == after["hover_small"][key]
		print("FEL53 HOVER_SMALL count=%d identical=%s" % [count, "PASS" if identical else "FAIL"])
		_check(identical, "small hand %d retained mouse and controller geometry at every index" % count)
	for row: Dictionary in after["hover"]:
		print("FEL53 HOVER count=%d hud=%s index=%d overlaps_hud=%d left_clear=%.2f right_clear=%.2f shift_left=%.2f shift_right=%.2f input=%s" % [
			row["count"], row["hud"], row["index"], row["overlaps_hud"], row["left_clear"], row["right_clear"],
			row["shift_left"], row["shift_right"], row["input"],
		])
		_check(row["overlaps_hud"] == 0 and minf(row["left_clear"], row["right_clear"]) >= Budget.COLUMN_GAP_PX,
			"%s %s %d/%d keeps the HUD clearance" % [row["hud"], row["input"], row["index"], row["count"]])
	var stable: bool = before["dock"] == after["dock"]
	print("FEL53 DOCK hand 7->0 still=%s" % ("PASS" if stable else "FAIL"))
	_check(stable, "dock homes match release through the shrink")
