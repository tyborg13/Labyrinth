extends SceneTree

const Combat = preload("res://scripts/combat_engine.gd")
const Fixture = preload("res://tools/skl02/fixture.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Scene = preload("res://scenes/run_scene.tscn")
const SIZE := Vector2i(1920, 1080)
const FRAME_MSEC: int = 100
const LEAD_FRAMES: int = 3
const TAIL_FRAMES: int = 6
const STRIP_FRAMES: int = 8
const FIGHT_TIMEOUT_MSEC: int = 12000
const READY_TIMEOUT_MSEC: int = 20000
const BOARD_LUMA_SAMPLE := Vector2i(64, 36)
const LUMA_SAMPLE_DELTA: float = 0.03
const MIN_BOARD_FRACTION: float = 0.20
const TRIGGER_BOARD_FRACTION: float = 0.5
const CASES: Array[String] = ["air", "fire", "ice", "lightning"]

var combat := Combat.new()
var viewport: SubViewport
var scene: Node
var finished: bool = false
var presented_frames: int = 0
var playback_board: Control
var submitted_popups: Array[String]
var presented_popups: Array[String]
var submitted_blocker: String
var presented_blocker: String

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _case(id: String) -> Dictionary:
	match id:
		"air":
			var state: Dictionary = Fixture.board(combat, {"battering_wind": 3, "off_balance": 1})
			return _stage(state, "buffet", 0, ["off_balance"])
		"fire":
			var state: Dictionary = Fixture.fire(combat, {"kindling": 3, "slow_burn": 1, "firestorm": 1, "reavers_edge": 3, "granite": 1})
			return _stage(state, "cinder_second", 2, ["slow_burn", "firestorm"])
		"ice":
			var state: Dictionary = Fixture.ice(combat, {"bitter_cold": 3, "creeping_frost": 1, "deep_winter": 1, "reavers_edge": 3, "granite": 1})
			state["player"]["pos"] = Fixture.TARGET + Vector2i.LEFT
			return _stage(state, "cold_shoulder", 0, ["creeping_frost", "deep_winter"])
		"lightning":
			var state: Dictionary = Fixture.lightning(combat, {"conductor": 3, "live_ground": 1, "thunderhead": 1, "reavers_edge": 3, "granite": 1})
			var electrified := Vector2i(9, 5)
			state["enemies"][2]["pos"] = electrified
			Fixture.Ground.remove(state, Fixture.DISTANT, "electrified")
			Fixture.place(state, electrified, "electrified")
			var staged: Dictionary = _stage(state, "chain_bolt", 0, ["thunderhead", "live_ground"])
			staged["turn_start"] = true
			return staged
	return {}

func _stage(state: Dictionary, card_id: String, action_index: int, expected: Array) -> Dictionary:
	preload("res://scripts/combat_hand_instances.gd").replace_all(state["deck"], [card_id])
	var actions: Array = combat.card_play_actions(card_id, state)
	for index: int in range(action_index):
		state = combat.apply_player_action(state, actions[index])
	return {"before": state, "action": actions[action_index], "expected": expected}

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var dry_run: bool = args.has("--dry-run")
	var smoke: bool = args.has("--playback-smoke")
	var output: String = args[0] if not args.is_empty() and not dry_run and not smoke else ""
	if not dry_run and not smoke and (output.is_empty() or DisplayServer.get_name() == "headless"):
		push_error("SKL02 capture needs a renderer and an output directory.")
		quit(1)
		return
	if not dry_run:
		Store.set_storage_path("user://skl02_capture_profile.json")
		Store.set_run_storage_path("user://skl02_capture.save")
		Settings.set_storage_path("user://skl02_capture_settings.json")
		var settings: Dictionary = Settings.default_settings()
		settings["ui_scale"] = 1.0
		settings["reduced_motion"] = smoke
		Settings.save_settings(settings)
		viewport = SubViewport.new()
		viewport.size = SIZE
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		if not smoke:
			RenderingServer.frame_pre_draw.connect(_record_submitted_frame)
			RenderingServer.frame_post_draw.connect(_record_presented_frame)
	for id: String in CASES:
		var scenario: Dictionary = _case(id)
		var before: Dictionary = scenario["before"]
		var action: Dictionary = scenario["action"]
		var steps: Array[Dictionary]
		var action_start: Dictionary = preload("res://scripts/combat_skill_rules.gd").turn_start(combat, before.duplicate(true), steps) if scenario.get("turn_start", false) else before
		var resolved: Dictionary = combat.resolve_player_action_for_presentation(action_start, action, Fixture.TARGET)
		var seen: Array = resolved["state"].get("skill_events", []).map(func(event: Dictionary) -> String: return event["skill_id"])
		if seen != scenario["expected"]:
			push_error("SKL02 staged case %s expected %s and got %s." % [id, scenario["expected"], seen])
			quit(1)
			return
		print("SKL02 STAGED %s %s" % [id, seen])
		if not dry_run and not await _capture_case("" if smoke else output.path_join(id), id, before, action_start, steps, action, resolved):
			quit(1)
			return
	var mode: String = "DRY RUN" if dry_run else ("PLAYBACK SMOKE" if smoke else "RENDERER")
	print("SKL02 CAPTURE %s PASS" % mode)
	if not output.is_empty():
		print(output)
	quit()

func _capture_case(output: String, id: String, before: Dictionary, action_start: Dictionary, steps: Array[Dictionary], action: Dictionary, resolved: Dictionary) -> bool:
	var record: bool = not output.is_empty()
	if record:
		DirAccess.make_dir_recursive_absolute(output)
	scene = Scene.instantiate()
	viewport.add_child(scene)
	await process_frame
	scene.call("_close_dialogue")
	Fixture.set_scene(scene, before)
	scene.call("_refresh_ui")
	var board: Control = scene.get("board_view")
	var sample_points: Array[Vector2i]
	var empty_luma: PackedFloat32Array
	var board_fraction: float = 0.0
	if record:
		var deadline: int = Time.get_ticks_msec() + READY_TIMEOUT_MSEC
		if not await _wait_for_combat_intro(board, deadline):
			push_error("SKL02 %s timed out after 20 s waiting for the combat intro and a presented board." % id)
			return false
		sample_points = board_sample_points(scene._contextual_combat_board_tile_polygon(), SIZE)
		if sample_points.is_empty():
			push_error("SKL02 %s has no rendered board polygon to sample." % id)
			return false
		var hidden: Array[Node]
		for layer: Node in board.get_parent().get_children(true):
			if layer.name not in ["BaseBackdrop", "BoardBackdrop", "CombatAtmosphere"]:
				_hide_board_roots(layer, hidden)
		var empty: Image = await _reference_frame(deadline, id, "empty-board")
		for canvas: Node in hidden:
			if is_instance_valid(canvas): canvas.show()
		if empty == null: return false
		var drawn: Image = await _reference_frame(deadline, id, "drawn-board")
		if drawn == null: return false
		empty_luma = sample_board_luma(empty, sample_points)
		board_fraction = changed_sample_fraction(empty_luma, sample_board_luma(drawn, sample_points))
		print("SKL02_REFERENCE %s board_changed_fraction=%.4f minimum=%.2f" % [id, board_fraction, MIN_BOARD_FRACTION])
		if board_fraction < MIN_BOARD_FRACTION:
			push_error("SKL02 %s drawn board matches the empty-board reference (changed fraction %.4f)." % [id, board_fraction])
			return false
		playback_board = board
	scene.set("_animation_lock", true)
	finished = false
	var start: int = Time.get_ticks_msec()
	var playback_deadline: int = start + FIGHT_TIMEOUT_MSEC
	var previous: int = presented_frames
	var frame: int = 0
	var tail: int = 0
	var strip_end: int = 0
	var frames: Array[Image]
	var stills: Dictionary = {}
	var observed: Dictionary = {}
	var expected: Array = resolved["state"]["skill_events"]
	while tail < TAIL_FRAMES or frame < strip_end:
		if record:
			if not await wait_for_presented_frame(self, playback_deadline, previous, _presented_frame_count):
				push_error("SKL02 %s playback timed out after 12 s waiting for a presented frame." % id)
				return false
			previous = presented_frames
		else:
			await process_frame
		var now: int = Time.get_ticks_msec()
		if now >= playback_deadline:
			push_error("SKL02 %s playback timed out after 12 s." % id)
			return false
		var popups: Array[String] = presented_popups
		if not record: popups = _popup_ids(board)
		var fresh: Array[String]
		fresh.assign(popups.filter(func(skill_id: String) -> bool: return not observed.has(skill_id)))
		var elapsed: int = now - start
		var sample_due: bool = elapsed >= frame * FRAME_MSEC
		if record and (sample_due or not fresh.is_empty()) and not _require_clear_frame(id, "playback"):
			return false
		var image: Image = viewport.get_texture().get_image() if record and (sample_due or not fresh.is_empty()) else null
		for skill_id: String in fresh:
			if record:
				var fraction: float = changed_sample_fraction(empty_luma, sample_board_luma(image, sample_points))
				var minimum: float = trigger_minimum(board_fraction)
				print("SKL02_TRIGGER_LUMA %s %s board_changed_fraction=%.4f minimum=%.4f" % [id, skill_id, fraction, minimum])
				if fraction < minimum:
					push_error("SKL02 trigger %s/%s matches the empty-board reference (changed fraction %.4f)." % [id, skill_id, fraction])
					return false
				stills[skill_id] = image
				strip_end = maxi(strip_end, frame + STRIP_FRAMES)
			observed[skill_id] = true
			print("SKL02_TRIGGER %s %s %d" % [id, skill_id, elapsed])
		if not sample_due:
			continue
		if record:
			if image.get_size() != SIZE: return false
			frames.append(image)
			print("SKL02_FRAME %s %d %d" % [id, frame, elapsed])
		frame += 1
		if frame == LEAD_FRAMES:
			_play.call_deferred(before, action_start, steps, action, resolved)
		if finished:
			tail += 1
	playback_board = null
	scene.queue_free()
	await process_frame
	if observed.size() != expected.size():
		push_error("SKL02 case %s submitted %s for %s." % [id, observed.keys(), expected])
		return false
	# Encoding must not stall the renderer between 100 ms capture samples.
	for index: int in frames.size():
		if frames[index].save_png(output.path_join("frame_%04d.png" % index)) != OK: return false
	for skill_id: String in stills:
		if stills[skill_id].save_png(output.path_join("trigger_%s.png" % skill_id)) != OK: return false
	return true

func _popup_ids(board: Control) -> Array[String]:
	var ids: Array[String]
	for entry: Dictionary in board.get("presentation").get("floating_texts", []):
		var id: String = str(entry.get("skill_id", ""))
		if not id.is_empty() and not ids.has(id): ids.append(id)
	return ids

func _record_submitted_frame() -> void:
	if is_instance_valid(playback_board): submitted_popups = _popup_ids(playback_board)
	submitted_blocker = capture_blocker(scene) if is_instance_valid(scene) and scene.is_node_ready() else ""

func _record_presented_frame() -> void:
	presented_popups = submitted_popups
	presented_blocker = submitted_blocker
	presented_frames += 1

func _presented_frame_count() -> int:
	return presented_frames

func _hide_board_roots(node: Node, hidden: Array[Node]) -> void:
	# Explicitly hide every board canvas, including independent cel render roots.
	if (node is CanvasItem or node is CanvasLayer) and node.visible:
		hidden.append(node)
		node.hide()
	for child: Node in node.get_children(true):
		_hide_board_roots(child, hidden)

func _reference_frame(deadline: int, id: String, label: String) -> Image:
	if await wait_for_presented_frame(self, deadline, presented_frames, _presented_frame_count):
		return viewport.get_texture().get_image() if _require_clear_frame(id, label) else null
	push_error("SKL02 %s timed out after 20 s waiting for the %s reference." % [id, label])
	return null

func _require_clear_frame(id: String, label: String) -> bool:
	if presented_blocker.is_empty():
		return true
	push_error("SKL02 %s %s frame is covered by %s." % [id, label, presented_blocker])
	return false

static func capture_blocker(run: Node) -> String:
	var scope: Control = run._controller_focus_scope()
	if is_instance_valid(scope) and scope != run.ui_root and scope.is_visible_in_tree():
		return str(scope.name)
	for overlay: Control in [run._dialogue_overlay, run._relic_choice_backdrop, run._post_combat_victory_overlay, run._drag_overlay]:
		if is_instance_valid(overlay) and overlay.is_visible_in_tree():
			return str(overlay.name)
	return "combat modal" if run._controller_modal_visible() else ""

static func wait_for_presented_frame(tree: SceneTree, deadline: int, previous: int, frame_count: Callable) -> bool:
	while Time.get_ticks_msec() < deadline:
		await tree.process_frame
		if Time.get_ticks_msec() < deadline and int(frame_count.call()) > previous:
			return true
	return false

func _wait_for_combat_intro(board: Control, deadline: int) -> bool:
	var intro: Dictionary = {"done": false}
	_present_combat_intro.call_deferred(intro)
	var previous: int = presented_frames
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if Time.get_ticks_msec() >= deadline or presented_frames == previous: continue
		previous = presented_frames
		if not intro["done"] or not board.is_visible_in_tree() or not is_equal_approx(board.modulate.a, 1.0):
			continue
		var keys: Array = board.call("_visible_units").map(func(unit: Dictionary) -> String: return str(unit.get("key", "")))
		if keys.has("player") and keys.has("enemy_1") and bool(board.call("_board_tile_is_visible_to_player", Fixture.TARGET)):
			return true
	return false

func _present_combat_intro(status: Dictionary) -> void:
	await scene.call("_present_opening_hand_after_combat_entry")
	status["done"] = true

static func board_sample_points(polygon: PackedVector2Array, image_size: Vector2i) -> Array[Vector2i]:
	var points: Array[Vector2i]
	if polygon.size() < 3:
		return points
	var bounds := Rect2(polygon[0], Vector2.ZERO)
	for vertex: Vector2 in polygon:
		bounds = bounds.expand(vertex)
	bounds = bounds.intersection(Rect2(Vector2.ZERO, Vector2(image_size)))
	if not bounds.has_area():
		return points
	var step: Vector2 = bounds.size / Vector2(BOARD_LUMA_SAMPLE)
	for y: int in BOARD_LUMA_SAMPLE.y:
		for x: int in BOARD_LUMA_SAMPLE.x:
			var pixel := Vector2i((bounds.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * step).floor())
			# A single pixel keeps interpolation from pulling in the HUD at an edge.
			if Geometry2D.is_point_in_polygon(Vector2(pixel) + Vector2(0.5, 0.5), polygon):
				points.append(pixel)
	return points

static func sample_board_luma(image: Image, points: Array[Vector2i]) -> PackedFloat32Array:
	var luma := PackedFloat32Array()
	luma.resize(points.size())
	for index: int in points.size():
		luma[index] = image.get_pixelv(points[index]).get_luminance()
	return luma

static func sample_luma(image: Image, region: Rect2i) -> PackedFloat32Array:
	var sample: Image = image.get_region(region)
	sample.resize(BOARD_LUMA_SAMPLE.x, BOARD_LUMA_SAMPLE.y, Image.INTERPOLATE_BILINEAR)
	var luma := PackedFloat32Array()
	luma.resize(BOARD_LUMA_SAMPLE.x * BOARD_LUMA_SAMPLE.y)
	for y: int in BOARD_LUMA_SAMPLE.y:
		for x: int in BOARD_LUMA_SAMPLE.x:
			luma[y * BOARD_LUMA_SAMPLE.x + x] = sample.get_pixel(x, y).get_luminance()
	return luma

static func changed_sample_fraction(empty: PackedFloat32Array, samples: PackedFloat32Array) -> float:
	if empty.is_empty() or empty.size() != samples.size(): return 0.0
	var changed: int = 0
	for i: int in empty.size():
		if absf(empty[i] - samples[i]) > LUMA_SAMPLE_DELTA: changed += 1
	return float(changed) / float(empty.size())

static func trigger_minimum(board_fraction: float) -> float:
	return maxf(MIN_BOARD_FRACTION, board_fraction * TRIGGER_BOARD_FRACTION)

func _play(before: Dictionary, action_start: Dictionary, steps: Array[Dictionary], action: Dictionary, resolved: Dictionary) -> void:
	if not steps.is_empty():
		await scene.call("_animate_enemy_phase_steps", before.duplicate(true), steps, action_start, before)
	await scene.call("_animate_player_action_step", action_start, resolved["state"], action["_card_id"], action, Fixture.TARGET, resolved.get("chain_hits", []))
	finished = true
