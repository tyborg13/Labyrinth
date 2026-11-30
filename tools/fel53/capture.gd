extends SceneTree
## Real combat capture. The same script can be passed by absolute path to release.

const Store = preload("res://scripts/progression_store.gd")
const Cel = preload("res://scripts/cel_look.gd")
const Settings = preload("res://scripts/settings_store.gd")
const HandInstances = preload("res://scripts/combat_hand_instances.gd")
const DESKTOP := Vector2i(1920, 1080)
const DECK := Vector2i(1280, 800)
const SETTLE_FRAMES: int = 16
const SETTLE_LIMIT: int = 180
const MIDDLE_INDEX: int = 3
const HOVER_STATES := {"first": 0, "middle": MIDDLE_INDEX, "last": 6}
const DRAG_CAPTURE_CARDS: int = 7
const DRAG_CAPTURE_FRAMES: int = 6
const CHAIN_CAPTURE_FRAMES: int = 8
const ACTION_CAPTURE_FRAMES: int = DRAG_CAPTURE_FRAMES
const ACTION_CAPTURE_ENTRIES := ["close_slide", "staged_draw"]
const ACTION_MAX_TICK: int = 10
const ACTION_REFIT_EDGE_CHANGE: float = 80.0
const DISCARD_CAPTURE_CARDS: int = 5
const DISCARD_CANCEL_TICK: int = 10
const FIRST_DRAW_RESIZE := Vector2i(2000, 1080)
const SECOND_DRAW_RESIZE := Vector2i(2048, 1080)
const DRAW_CAPTURE_START_COUNT: int = 5
const DRAW_CAPTURE_RESIZE_TICK: int = 5
const VICTORY_CAPTURE_WAIT_FRAMES: int = 90
const CARDS: Array[String] = Array([
	"bloody_lunge", "sidestep_slash", "waning_pulse", "guarded_step", "buffet",
	"shadow_step", "hamstring_shot", "quick_stab", "guarded_step", "waning_pulse",
], TYPE_STRING, "", null)

var _failed: bool

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var dry_run: bool = OS.get_cmdline_user_args().has("--dry-run")
	var output: String = _arg("--output")
	var drag_index: int = -1
	var chain_tick: int = -1
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var action: String = _arg("--action-mid-ease")
	var action_tick: int = -1
	var interruption: String = ""
	for mode: String in ["--hover-during-close", "--cancel-then-discard", "--resize-during-draw", "--resize-during-draw-then-victory"]:
		if not args.has(mode):
			continue
		if not interruption.is_empty() or args.has("--action-mid-ease") or args.has("--drag-start") or args.has("--drag-chain"):
			_check(false, mode + " runs by itself")
			quit(1)
			return
		interruption = mode
	if args.has("--action-mid-ease"):
		var tick_index: int = args.find("--action-mid-ease") + 2
		var requested: String = args[tick_index] if tick_index < args.size() else ""
		if action not in ACTION_CAPTURE_ENTRIES or not requested.is_valid_int() or int(requested) not in range(1, ACTION_MAX_TICK + 1) \
			or args.has("--drag-start") or args.has("--drag-chain"):
			_check(false, "--action-mid-ease needs close_slide or staged_draw, then a tick from 1 to 10, and runs by itself")
			quit(1)
			return
		action_tick = int(requested)
	elif args.has("--drag-chain"):
		var requested: String = _arg("--drag-chain")
		if args.has("--drag-start") or not requested.is_valid_int() or int(requested) < 1 or int(requested) >= CHAIN_CAPTURE_FRAMES:
			_check(false, "--drag-chain needs 1–7 ticks and runs by itself")
			quit(1)
			return
		chain_tick = int(requested)
	elif args.has("--drag-start"):
		var requested: String = _arg("--drag-start")
		if not requested.is_valid_int() or int(requested) < 0 or int(requested) >= DRAG_CAPTURE_CARDS:
			_check(false, "--drag-start needs a zero-based index from 0 to 6")
			quit(1)
			return
		drag_index = int(requested)
	if not dry_run and (output.is_empty() or DisplayServer.get_name() == "headless" or Cel.mode != "all"):
		push_error("FEL53 capture requires a window, --output, and LABYRINTH_CEL_LOOK=all (or use --dry-run).")
		quit(1)
		return
	if not dry_run and DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("FEL53 cannot create " + output)
		quit(1)
		return
	_configure_window(DESKTOP)
	if not dry_run:
		root.warp_mouse(Vector2.ZERO)
	if interruption == "--resize-during-draw-then-victory":
		await _capture_resized_draw_victory(output, dry_run)
		_finish_capture(4, dry_run)
		return
	var fixture: Dictionary = _fixture("normal")
	if fixture.is_empty():
		quit(1)
		return
	var scene: Control = _open_scene()
	await process_frame
	var states: int = 7
	if interruption == "--resize-during-draw":
		await _capture_resized_draw(scene, fixture, output, dry_run)
		states = ACTION_CAPTURE_FRAMES
	elif not interruption.is_empty():
		await _capture_interruption(scene, fixture, interruption, output, dry_run)
		states = ACTION_CAPTURE_FRAMES
	elif action_tick >= 0:
		await _capture_action(scene, fixture, action, action_tick, output, dry_run)
		states = ACTION_CAPTURE_FRAMES
	elif chain_tick >= 0:
		await _capture_drag_chain(scene, fixture, chain_tick, output, dry_run)
		states = CHAIN_CAPTURE_FRAMES
	elif drag_index >= 0:
		await _capture_drag_start(scene, fixture, drag_index, output, dry_run)
		states = DRAG_CAPTURE_FRAMES
	else:
		await _capture_rest_and_hover(scene, fixture, output, dry_run)
	scene.queue_free()
	await process_frame
	_finish_capture(states, dry_run)

func _finish_capture(states: int, dry_run: bool) -> void:
	print("FEL53 CAPTURE %s states=%d %s" % [
		"DRY RUN" if dry_run else "WINDOWED", states, "FAIL" if _failed else "PASS",
	])
	quit(1 if _failed else 0)

func _capture_rest_and_hover(scene: Control, fixture: Dictionary, output: String, dry_run: bool) -> void:
	for count: int in range(5, 9):
		await _load_hand(scene, fixture, count)
		_check(scene.hand_box.emphasized_index() == -1, "capture rest %d has no emphasis" % count)
		await _capture("rest_%d" % count, output, dry_run)
		if count == 7:
			for state: String in HOVER_STATES:
				var index: int = HOVER_STATES[state]
				var card: CardWidget = scene._hand_card_control(index)
				_move_pointer(card.get_global_transform_with_canvas() * (card.size * 0.5))
				await _settle(scene)
				_check(scene.hand_box.emphasized_index() == index and is_equal_approx(scene.hand_box.emphasis_strength(), 1.0), "capture %s card reached full hover" % state)
				await _capture("hover_7_" + state, output, dry_run)
				_move_pointer(Vector2.ZERO)
				await _settle(scene)

func _capture_drag_start(scene: Control, fixture: Dictionary, index: int, output: String, dry_run: bool) -> void:
	await _start_mouse_drag(scene, fixture, index)
	for frame: int in range(DRAG_CAPTURE_FRAMES):
		_check(int(scene.get("_drag_card_index")) == index, "drag capture owns the real proxy on frame %d" % frame)
		await _capture("drag_start_%d_%02d" % [index, frame], output, dry_run)
		if dry_run and frame + 1 < DRAG_CAPTURE_FRAMES:
			await process_frame
	scene._cancel_drag_play(false)

func _capture_drag_chain(scene: Control, fixture: Dictionary, k: int, output: String, dry_run: bool) -> void:
	await _start_mouse_drag(scene, fixture, 0)
	for frame: int in range(CHAIN_CAPTURE_FRAMES):
		if frame == k:
			var point: Vector2 = scene._controller_board_point((scene.get("_combat_state") as Dictionary)["player"]["pos"])
			_move_pointer(point, MOUSE_BUTTON_MASK_LEFT)
			_check(bool(scene.get("_drag_targeting_active")), "chain switched to live board targeting")
		_check(int(scene.get("_drag_card_index")) == 0, "chain captured a live drag on frame %d" % frame)
		await _capture("drag_chain_%d_%02d" % [k, frame], output, dry_run)
		if dry_run and frame + 1 < CHAIN_CAPTURE_FRAMES:
			await process_frame
	scene._cancel_drag_play(false)

func _capture_action(scene: Control, fixture: Dictionary, entry: String, k: int, output: String, dry_run: bool) -> void:
	await _start_mouse_drag(scene, fixture, 0)
	for tick: int in range(k - 1):
		await process_frame
	var prefix: String = "action_mid_ease_%s_%d" % [entry, k]
	await _capture(prefix + "_before", output, dry_run)
	if dry_run:
		await process_frame
	_check(int(scene.get("_drag_card_index")) == 0, "action capture owns the live drag")
	_change_captured_hand(scene, entry)
	_check(scene.hand_box.is_sliding(), "action captured the real fan slide")
	for frame: int in range(ACTION_CAPTURE_FRAMES - 1):
		await _capture("%s_%02d" % [prefix, frame], output, dry_run)
		if dry_run:
			await process_frame
	scene._cancel_drag_play(false)

func _change_captured_hand(scene: Control, entry: String) -> void:
	var fan: HandFanContainer = scene.hand_box
	var deck: Dictionary = scene.get("_combat_state")["deck"]
	if entry == "close_slide":
		_close_captured_slot(scene, 0)
		_check(fan.get_child_count() == DRAG_CAPTURE_CARDS - 1, "close slide removed the played slot")
		return
	var poses: Array[Dictionary] = fan.close_slide_origins()
	HandInstances.append(deck, CARDS[DRAG_CAPTURE_CARDS])
	scene._mark_combat_preview_state_changed()
	scene._refresh_ui()
	var new_poses: Array[Dictionary] = fan.close_slide_origins()
	_check(new_poses.size() == DRAG_CAPTURE_CARDS + 1, "staged draw added a visible slot")
	if new_poses.size() == poses.size() + 1:
		poses.append(new_poses.back())
		_receive_staged_poses(fan, poses)

func _close_captured_slot(scene: Control, index: int, hold: bool = false) -> void:
	var close: Dictionary = scene._hand_close_slide_origins(scene.get("_combat_state")["deck"]["hand"], index)
	_check(not close.is_empty(), "captured the surviving close-slide origins")
	scene._cancel_drag_play(false)
	_discard_captured_slot(scene, index)
	scene._begin_hand_close_slide(close, hold)

func _discard_captured_slot(scene: Control, index: int) -> void:
	var deck: Dictionary = scene.get("_combat_state")["deck"]
	(deck["discard"] as Array).append(deck["hand"][index])
	HandInstances.remove_at(deck, index)
	scene._mark_combat_preview_state_changed()
	scene._refresh_ui()

func _capture_interruption(scene: Control, fixture: Dictionary, mode: String, output: String, dry_run: bool) -> void:
	var fan: HandFanContainer = scene.hand_box
	var hover: bool = mode == "--hover-during-close"
	var prefix: String = "hover_close" if hover else "cancel_discard"
	if hover:
		var right: int = DRAG_CAPTURE_CARDS - 1
		await _start_mouse_drag(scene, fixture, right)
		await process_frame
		_move_pointer(Vector2.ZERO, MOUSE_BUTTON_MASK_LEFT)
		_close_captured_slot(scene, right, true)
		var release := InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		root.push_input(release, true)
		fan.resume_close_slide()
	else:
		await _start_mouse_drag(scene, fixture, 0, DISCARD_CAPTURE_CARDS)
		for tick: int in range(DISCARD_CANCEL_TICK):
			await process_frame
		scene._animate_drag_cancel_to_source()
	await _capture(prefix + "_before", output, dry_run)
	if dry_run:
		await process_frame
	if hover:
		var card: Control = scene._hand_card_control(0)
		_move_pointer(card.get_global_transform_with_canvas() * (card.size * 0.5))
		scene._flush_hand_hover_emphasis(scene.get("_board_hover_refresh_generation"))
		fan.apply_layout_immediately()
		_check(fan.emphasized_index() == 0, "hover captured the opposite edge")
	else:
		_check(bool(scene.get("_drag_cancel_in_progress")), "discard interrupts the visible cancel return")
		_discard_captured_slot(scene, DISCARD_CAPTURE_CARDS / 2)
	_check(fan.is_sliding(), "capture owns the action slide")
	for frame: int in range(ACTION_CAPTURE_FRAMES - 1):
		await _capture("%s_%02d" % [prefix, frame], output, dry_run)
		if dry_run:
			await process_frame

func _capture_resized_draw(scene: Control, fixture: Dictionary, output: String, dry_run: bool) -> void:
	await _load_hand(scene, fixture, DRAW_CAPTURE_START_COUNT)
	var combat: Dictionary = scene.get("_combat_state")
	var before: Dictionary = combat.duplicate(true)
	HandInstances.append(combat["deck"], "waning_pulse")
	HandInstances.append(combat["deck"], "defend")
	var transition: Dictionary = scene._draw_hand_transition_between_states(before, combat)
	scene.set("_animation_lock", true)
	scene._animate_draw_cards_fx(transition["draw_entries"], Rect2(), 0, transition)
	for tick: int in range(DRAW_CAPTURE_RESIZE_TICK - 1):
		await process_frame
	_check(not scene.get("_draw_hand_transition_proxies").is_empty(), "resize capture starts during the staged draw")
	await _capture("resize_draw_before", output, dry_run)
	if dry_run:
		await process_frame
	root.size = FIRST_DRAW_RESIZE
	await _capture("resize_draw_00", output, dry_run, FIRST_DRAW_RESIZE)
	if dry_run:
		await process_frame
	root.size = SECOND_DRAW_RESIZE
	for frame: int in range(1, ACTION_CAPTURE_FRAMES - 1):
		await _capture("resize_draw_%02d" % frame, output, dry_run, SECOND_DRAW_RESIZE)
		if dry_run:
			await process_frame
	_check(scene.hand_box.get_child_count() == DRAW_CAPTURE_START_COUNT + 2 and scene.hand_box.is_visible_in_tree(),
		"resized staged draw published the final hand")
	scene.set("_animation_lock", false)

func _capture_resized_draw_victory(output: String, dry_run: bool) -> void:
	var fixture: GDScript = load("res://tools/fel57/draw_outcome_fixture.gd")
	var headless_draw: Callable = func() -> void: RenderingServer.frame_post_draw.emit()
	if dry_run:
		process_frame.connect(headless_draw)
	var scene: Control = await fixture.open_victory(self, _check)
	await _settle(scene)
	fixture.play(scene)
	for frame: int in range(fixture.WAIT_FRAMES):
		if not scene.get("_draw_hand_transition_proxies").is_empty():
			break
		await process_frame
	_check(not scene.get("_draw_hand_transition_proxies").is_empty(), "Cinder Second staged its draw")
	await _capture("draw_victory_before_resize", output, dry_run)
	root.size = FIRST_DRAW_RESIZE
	await process_frame
	await _capture("draw_victory_after_resize", output, dry_run, FIRST_DRAW_RESIZE)
	for frame: int in range(fixture.WAIT_FRAMES):
		if scene.get("_run_state").get("mode") != "combat":
			break
		await process_frame
	await process_frame
	_check(scene.get("_run_state").get("mode") == "reward", "Cinder Second defeated the last enemy")
	_check(scene.get("_draw_hand_transition_proxies").is_empty() and scene.get("_staged_draw_fan") == null,
		"the reward screen has no staged hand")
	await _capture("draw_victory_reward", output, dry_run, FIRST_DRAW_RESIZE)
	for frame: int in range(VICTORY_CAPTURE_WAIT_FRAMES):
		await process_frame
	await _capture("draw_victory_reward_settled", output, dry_run, FIRST_DRAW_RESIZE)
	scene.queue_free()
	await process_frame
	if dry_run:
		process_frame.disconnect(headless_draw)

# Inject the poses at the same fan boundary used by playback. This places the
# action precisely on the chosen tick without waiting for a combat cue.
func _start_action(scene: Control, entry: String) -> void:
	var fan: HandFanContainer = scene.hand_box
	var poses: Array[Dictionary] = fan.close_slide_origins()
	if entry == "staged_draw":
		# A staged deal with a queued width refit adopts the proxy poses.
		var key: Vector3 = scene.get("_hand_hud_fit_key")
		key.x += ACTION_REFIT_EDGE_CHANGE
		scene._configure_combat_hand_layout(fan.get_child_count(), fan.get_child(0).custom_minimum_size, key)
		_receive_staged_poses(fan, poses)
		return
	var starts: Dictionary = {}
	for index: int in range(poses.size()):
		var slot: Control = fan.get_child(index)
		poses[index]["tint"] = slot.modulate
		starts[slot] = poses[index]
	fan.begin_close_slide(starts, entry == "held_close_slide")

func _receive_staged_poses(fan: HandFanContainer, poses: Array[Dictionary]) -> void:
	var transform: Transform2D = fan.get_global_transform()
	for pose: Dictionary in poses:
		pose["size"] = (pose["size"] as Vector2) * transform.get_scale().abs()
		pose["rotation"] = float(pose["rotation"]) + transform.get_rotation()
	fan.receive_draw_handoff(poses)
	fan.apply_layout_immediately()

func _start_mouse_drag(scene: Control, fixture: Dictionary, index: int, count: int = DRAG_CAPTURE_CARDS) -> void:
	await _load_hand(scene, fixture, count)
	var card: CardWidget = scene._hand_card_control(index)
	_move_pointer(card.get_global_transform_with_canvas() * (card.size * 0.5))
	await _settle(scene)
	_check(scene.hand_box.emphasized_index() == index and is_equal_approx(scene.hand_box.emphasis_strength(), 1.0), "drag capture begins from a raised card")
	var point: Vector2 = card.get_global_transform_with_canvas() * (card.size * 0.5)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = point
	root.push_input(press, true)
	_move_pointer(point - Vector2(0.0, CardWidget.DRAG_THRESHOLD * 2.0), MOUSE_BUTTON_MASK_LEFT)

func _configure_window(resolution: Vector2i) -> void:
	Settings.set_storage_path("user://fel53_probe_settings.json")
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["display_mode"] = "windowed"
	Settings.apply_settings(settings, root, false)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = DESKTOP
	root.size = resolution

func _fixture(room: String) -> Dictionary:
	var directory: String = _arg("--fixtures")
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join(room + ".json")))
	if not manifest is Dictionary or not bool(manifest.get("verified", false)):
		_check(false, "missing verified fixture manifest for " + room)
		return {}
	var prefix: String = "INSPECTION_FIXTURE_RESULT "
	for line: String in FileAccess.get_file_as_string(directory.path_join(room + "-fixture.log")).split("\n"):
		if not line.begins_with(prefix):
			continue
		var info: Dictionary = JSON.parse_string(line.trim_prefix(prefix))
		var profile: String = "user://fel53_probe_profile.json"
		if DirAccess.copy_absolute(info["progression_path"], ProjectSettings.globalize_path(profile)) != OK:
			break
		Store.set_storage_path(profile)
		Store.set_run_storage_path(info["save_path"])
		var state: Dictionary = Store.load_saved_run()
		Store.set_run_storage_path("user://fel53_probe.save")
		if state.get("mode") == "combat" and not bool(state.get("debug_boss_run", false)):
			return state
		break
	_check(false, "missing production combat save/profile for " + room)
	return {}

func _open_scene() -> Control:
	var scene: Control = load("res://scenes/run_scene.tscn").instantiate()
	root.add_child(scene)
	return scene

func _load_hand(scene: Control, fixture: Dictionary, count: int) -> void:
	var state: Dictionary = fixture.duplicate(true)
	var hand: Array[String] = CARDS.slice(0, count)
	state["combat_state"]["deck"]["hand"] = hand
	scene._load_run_state(state)
	await _settle(scene)
	_check(scene.hand_box.get_child_count() == count, "loaded %d real card slots" % count)
	for index: int in range(mini(count, scene.hand_box.get_child_count())):
		var card: CardWidget = scene._hand_card_control(index)
		_check(card.is_visible_in_tree() and card.card_id == hand[index], "loaded visible named card %s" % hand[index])

func _settle(scene: Control, sample: Callable = Callable()) -> void:
	for frame: int in range(SETTLE_LIMIT):
		if sample.is_valid():
			sample.call()
		if frame >= SETTLE_FRAMES and not scene.hand_box.is_sliding() and not scene.hand_box.is_emphasis_moving() and int(scene.get("_hand_layout_pending_revision")) < 0:
			return
		await process_frame
	_check(false, "hand layout did not settle")

func _capture(state: String, output: String, dry_run: bool, resolution: Vector2i = DESKTOP) -> void:
	print("FEL53 CAPTURE STATE " + state)
	if dry_run or _failed:
		return
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image == null or image.is_empty() or image.get_width() * resolution.y != image.get_height() * resolution.x:
		_check(false, "capture backing is missing or has the wrong aspect ratio")
		return
	if image.get_size() != resolution:
		image.resize(resolution.x, resolution.y, Image.INTERPOLATE_LANCZOS)
	var path: String = output.path_join(state + ".png")
	_check(image.save_png(path) == OK, "write " + path)
	print(path)

func _move_pointer(point: Vector2, buttons: MouseButtonMask = 0) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	motion.button_mask = buttons
	root.push_input(motion, true)

func _arg(name: String) -> String:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var index: int = args.find(name)
	return args[index + 1] if index >= 0 and index + 1 < args.size() else ""

func _check(condition: bool, description: String) -> void:
	if not condition:
		_failed = true
		push_error("FEL53 " + description)
