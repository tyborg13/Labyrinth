extends SceneTree
## Headless real Save & Quit and title-screen Continue around controlled wins.
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Recent = preload("res://scripts/recent_event_store.gd")
const Policy = preload("res://tools/run_hunt_policy.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Fixture = preload("res://tools/qa144/fixture.gd")
const ControlObserver = preload("res://tools/qa144/control_observer.gd")
const Hover = preload("res://tools/qa144/hover_watch.gd")
const Watch = preload("res://tools/qa144/victory_watch.gd")

const SIZE := Vector2i(1920, 1080)
const FPS := 120
const TIME_SCALE := 4.0
const DEADLINE_MS := 75000
const MIN_REVEAL_FRAMES := 2
const SPLIT_DECISION_LIMIT := 75
const SPLIT_SETTLE_FRAMES := 8
const SEED := 144201
const SKILL_PROFILE_LEVEL := 2
const SKILL_PROFILE_ID := "measured_breath"
const OUTPUT_ENV := "QA144_OUTPUT"
const CASE_ENV := "QA144_CASE"
const CUT_ENV := "QA144_CUT"

var output: String
var kind: String
var cut: String
var log: FileAccess
var scene: Node
var decision: int
var _last_action: Dictionary = {}
var _watch := Watch.new()
var _hover := Hover.new()
var _native: bool
var _split_policy := Policy.new()
var _split_next_frame: int

func _initialize() -> void:
	Runtime.apply_from_environment()
	_native = DisplayServer.get_name() != "headless"
	output = OS.get_environment(OUTPUT_ENV)
	kind = OS.get_environment(CASE_ENV)
	cut = OS.get_environment(CUT_ENV)
	if output.is_empty() or DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("QA144 resume probe requires a writable QA144_OUTPUT")
		quit(2)
		return
	log = FileAccess.open(output.path_join("cut-%s.jsonl" % cut), FileAccess.WRITE)
	Store.set_storage_path(output.path_join("progression.json"))
	Store.set_run_storage_path(output.path_join("run.save"))
	Analytics.set_storage_dir(output.path_join("analytics"))
	Recent.set_storage_path(output.path_join("recent_events.json"))
	Settings.set_storage_path(output.path_join("settings.json"))
	if cut != "continue":
		var settings: Dictionary = Settings.default_settings()
		settings["ui_scale"] = 1.0
		Settings.save_settings(settings)
		var profile: Dictionary = Tutorial.complete_tutorial(Store.load_data())
		if kind == "skill_receipt":
			profile["level"] = SKILL_PROFILE_LEVEL
			var skill_ids: Array[String]
			skill_ids.append(SKILL_PROFILE_ID)
			profile["skill_ids"] = skill_ids
		Store.save_data(profile)
	root.mode = Window.MODE_WINDOWED
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.gui_embed_subwindows = true
	root.size = SIZE
	root.content_scale_size = SIZE
	root.set_meta("labyrinth_performance_probe_seed", SEED)
	Engine.max_fps = FPS
	Engine.time_scale = 1.0 if _native or kind == "hover" else TIME_SCALE
	if not _native: process_frame.connect(_draw)
	_run.call_deferred()

func _draw() -> void:
	RenderingServer.frame_post_draw.emit()

func _run() -> void:
	if cut == "continue":
		change_scene_to_file("res://scenes/main_menu.tscn")
		await _continue_from_title()
		return
	var owner: Node = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	owner.set_script(ControlObserver)
	root.add_child(owner)
	current_scene = owner
	var boot_deadline: int = Time.get_ticks_msec() + DEADLINE_MS
	while not is_instance_valid(current_scene) or not current_scene.initial_presentation_is_ready():
		if Time.get_ticks_msec() > boot_deadline:
			_fail("initial run did not install")
			return
		await process_frame
	scene = current_scene
	Fixture.install(scene, SEED, kind)
	_watch.attach(scene)
	var deadline: int = Time.get_ticks_msec() + DEADLINE_MS
	while scene._animation_lock or scene._dialogue_active or scene._hand_layout_pending_revision >= 0:
		if Time.get_ticks_msec() > deadline:
			_fail("fixture did not settle")
			return
		await process_frame
	_watch.sample(self)
	scene.qa144_emit = _report_scene_event
	_emit("ready", {"context": _context(), "disk": _disk(scene)})
	if kind == "hover":
		await _hover.sweep(self, _capture if _native else Callable())
		if OS.get_environment("QA146_REPRO") == "1":
			await _qa146_repro()
			_close(scene)
			return
		await _hover_transfer_click()
		await _hover_click_and_play()
		_close(scene)
		return
	var first_action: String = "hero_move" if kind == "hero_move" else ("card" if kind in ["card", "hover"] else "pass")
	_dispatch(first_action)
	var last_death: int = -1
	var reveal_frames: int = 0
	var entered_victory: bool = false
	var ooze_finished: bool = false
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	_split_policy.rng = rng
	_split_policy.no_embrace = true
	deadline = Time.get_ticks_msec() + DEADLINE_MS
	while Time.get_ticks_msec() < deadline:
		await RenderingServer.frame_post_draw
		if not is_instance_valid(scene): break
		_watch.sample(self)
		var frame: int = Engine.get_process_frames()
		var deaths: Array = scene.board_view.presentation.get("death_animation_units", [])
		var victory: bool = scene._post_combat_victory_overlay.visible
		var reveal: bool = scene._reward_reveal_pending and scene._relic_choice_overlay.visible
		if not deaths.is_empty(): last_death = frame
		if reveal: reveal_frames += 1
		if victory and not entered_victory:
			entered_victory = true
			_emit("victory_starts", {"context": _context(), "frame": frame, "last_death_frame": last_death, "disk": _disk(scene)})
		if cut == "crash" and last_death >= 0 and deaths.is_empty():
			_emit("kill_now", {"context": _context(), "frame": frame, "last_death_frame": last_death,
				"victory_visible": victory, "disk": _disk(scene)})
			OS.kill(OS.get_process_id())
			_fail("self SIGKILL failed")
			return
		if (cut == "victory" and victory) or (cut == "reveal" and reveal_frames == MIN_REVEAL_FRAMES):
			_emit("save_quit", {"context": _context(), "frame": frame, "victory": victory, "reveal": reveal,
				"committed": Watch.won_state(scene, scene._committed_run_state()), "disk": _disk(scene)})
			scene._on_save_and_quit_pressed()
			await _continue_from_title()
			return
		if kind == "ooze_split" and not ooze_finished and not scene._animation_lock:
			var droplets: Array
			for enemy: Dictionary in scene._combat_state.get("enemies", []):
				if enemy.get("type") == "cinder_droplet" and int(enemy.get("hp", 0)) > 0: droplets.append(enemy["id"])
			_emit("ooze_split", {"context": _context(), "living_droplets": droplets,
				"rail": Watch.rail(scene).keys(), "mode": scene._run_state.get("mode")})
			if droplets.is_empty(): break
			ooze_finished = true
		if ooze_finished and not scene._animation_lock and scene._run_state.get("mode") == "combat" and frame >= _split_next_frame:
			if decision >= SPLIT_DECISION_LIMIT: break
			_split_action()
			_split_next_frame = frame + SPLIT_SETTLE_FRAMES
		if cut == "control" and scene._run_state.get("mode") in ["reward", "treasure"] and not scene._animation_lock:
			_emit("control_reward", {"context": _context(), "disk": _disk(scene), "screen": Watch.won_state(scene, scene._run_state)})
			_close(scene)
			return
	_fail("requested boundary did not occur")

func _split_action() -> void:
	var offers: Array = _split_policy.offers(scene)
	if offers.is_empty(): return
	var chosen: Dictionary = _split_policy.choose(scene, offers)
	decision += 1
	_last_action = chosen.duplicate(false)
	_last_action.erase("control")
	_last_action.erase("object")
	_last_action["decision"] = decision
	_emit("input", {"context": _context(), "action": _last_action})
	_split_policy.dispatch(scene, chosen)

func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = output.path_join(name + ".png")
	var image: Image = root.get_texture().get_image()
	if image == null or image.get_size() != SIZE or image.save_png(path) != OK:
		_fail("capture failed: " + path)
		return
	print(path)

func _qa146_repro() -> void:
	# The three slow sweep endpoints and wrong-card click from finding 1.
	for point: Vector2 in Hover.REPRO_SWEEP:
		_hover._move(root, point)
		await process_frame
		if point != Hover.REPRO_SWEEP[-1]:
			for frame: int in range(Hover.SLOW_DWELL_FRAMES): await process_frame
	var point: Vector2 = Hover.REPRO_CLICK
	var drawn: int = Hover.drawn_index(scene, point)
	var hand: Array = scene._combat_state["deck"]["hand"].duplicate()
	decision += 1
	var activated: Array[int] = _click_card_point(point)
	var played_id: String = str(hand[activated[0]]) if activated.size() == 1 else "none"
	var drawn_id: String = str(hand[drawn]) if drawn >= 0 else "none"
	print("QA146 REPRO activated=%s drawn=%s %s" % [
		played_id, drawn_id, "PASS" if played_id == drawn_id and drawn_id == "pale_spark" else "FAIL"])
	_emit("qa146_repro", {"context": _context(), "activated": played_id, "drawn": drawn_id, "point": str(point)})

func _hover_transfer_click() -> void:
	var clicked: bool = false
	for index: int in range(scene.hand_box.get_child_count()):
		var point: Vector2 = _hover._point_for(scene, index)
		if point == Hover.OUTSIDE_HAND: continue
		_hover._move(root, point)
		await process_frame
		var geometry: Dictionary = _hover._geometry(scene)
		for sample: Dictionary in geometry["mismatches"]:
			if int(sample["drawn"]) < 0 or int(sample["hit"]) < 0: continue
			decision += 1
			var received: Array[int] = _click_card_point(sample["point"])
			_emit("hover_transfer_click", {"context": _context(), "aimed_card": index, "sample": sample,
				"activated": received, "selected": scene._selected_card_index})
			clicked = true
			break
		if clicked: break
		for frame: int in range(Hover.SLOW_DWELL_FRAMES): await process_frame
	if not clicked: _emit("hover_transfer_click", {"context": _context(), "different_targets_found": false})
	if scene._selected_card_index >= 0: scene._on_board_cancel_requested()
	_hover._move(root, Hover.OUTSIDE_HAND)
	for frame: int in range(Hover.REST_FRAMES): await process_frame

func _click_card_point(point: Vector2) -> Array[int]:
	var received: Array[int]
	var handlers: Dictionary = {}
	for index: int in range(scene.hand_box.get_child_count()):
		var widget: Control = scene._hand_card_control(index)
		var handler: Callable = func() -> void: received.append(index)
		handlers[widget] = handler
		widget.activated.connect(handler)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)
	for widget: Control in handlers:
		if is_instance_valid(widget): widget.activated.disconnect(handlers[widget])
	return received


func _hover_click_and_play() -> void:
	decision += 1
	var point: Vector2 = _hover._point_for(scene, 0)
	if point == Hover.OUTSIDE_HAND:
		_fail("first card is outside the visible input region")
		return
	_hover._move(root, point)
	for frame: int in range(Hover.SLOW_DWELL_FRAMES): await process_frame
	point = _hover._point_for(scene, 0)
	var received: Array[int] = _click_card_point(point)
	_emit("hover_click", {"context": _context(), "point": str(point), "drawn": 0,
		"activated": received, "selected": scene._selected_card_index, "size": str(scene.get_viewport_rect().size)})
	if scene._selected_card_index < 0: return
	scene._on_board_tile_clicked(Fixture.HERO)
	if not scene._animation_lock: scene._on_confirm_card_play_pressed()
	var deadline: int = Time.get_ticks_msec() + DEADLINE_MS
	while scene._animation_lock and Time.get_ticks_msec() < deadline:
		await RenderingServer.frame_post_draw
		_hover.during_action(self)
	_hover.during_action(self)
	_hover._move(root, Hover.OUTSIDE_HAND)
	for frame: int in range(Hover.REST_FRAMES): await process_frame
	_emit("hover_play_ready", {"context": _context(), "locked": scene._animation_lock, "rest": _hover._rest(scene)})
	_dispatch("pass")
	deadline = Time.get_ticks_msec() + DEADLINE_MS
	while scene._animation_lock and Time.get_ticks_msec() < deadline:
		await RenderingServer.frame_post_draw
		_hover.during_action(self)
	_hover.during_action(self)
	_hover._move(root, Hover.OUTSIDE_HAND)
	for frame: int in range(Hover.REST_FRAMES): await process_frame
	_emit("hover_draw_ready", {"context": _context(), "locked": scene._animation_lock, "rest": _hover._rest(scene)})


func _dispatch(action: String) -> void:
	decision += 1
	_last_action = {"kind": action, "decision": decision, "card_id": Fixture.CARD if action == "card" else ""}
	_emit("input", {"context": _context(), "action": _last_action})
	if action == "card":
		scene._on_card_pressed(0)
		scene._on_board_tile_clicked(Fixture.HERO)
		if scene._selected_card_index >= 0 and not scene._animation_lock: scene._on_confirm_card_play_pressed()
	elif action == "hero_move":
		scene._on_board_tile_clicked(Fixture.HERO)
		scene._on_board_tile_clicked(Fixture.REACH_EXIT)
	else:
		scene._on_pass_turn_pressed()

func _continue_from_title() -> void:
	var deadline: int = Time.get_ticks_msec() + DEADLINE_MS
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var menu: Node = current_scene
		if not is_instance_valid(menu) or not menu.has_method("_on_continue_button_pressed") or menu.continue_button.disabled: continue
		_emit("title_continue", {"disk": _disk_for_title(), "button": menu.continue_button.text})
		menu.continue_button.pressed.emit()
		await _observe_resume(deadline)
		return
	_fail("title did not offer Continue")

func _disk_for_title() -> Dictionary:
	var state: Dictionary = Watch.disk_state(output.path_join("run.save"))
	var reward: Dictionary = (state.get("pending_reward", {}) as Dictionary).duplicate(false)
	reward.erase("board_state")
	return {"mode": state.get("mode"), "reward": reward, "room": str(state.get("current_room")),
		"pending_combat": not (state.get("combat_state", {}) as Dictionary).is_empty(),
		"continuation_steps": (state.get(ControlObserver.COMBAT_CONTINUATION_KEY, []) as Array).size()}

func _observe_resume(deadline: int) -> void:
	var initial: Dictionary = {}
	var saw_victory: bool = false
	var death_frames: int = 0
	while Time.get_ticks_msec() < deadline:
		await RenderingServer.frame_post_draw
		var resumed: Node = current_scene
		var handing_off: bool = is_instance_valid(resumed) and resumed.name == "MenuRunTransition"
		if handing_off: resumed = resumed.destination
		if not is_instance_valid(resumed) or not resumed.has_method("has_installed_run") or not resumed.has_installed_run(): continue
		scene = resumed
		if initial.is_empty():
			initial = Watch.won_state(scene, scene._run_state)
			_emit("continued_initial", {"context": _context(), "state": initial, "locked": scene._animation_lock})
		if scene._post_combat_victory_overlay.visible: saw_victory = true
		if not (scene.board_view.presentation.get("death_animation_units", []) as Array).is_empty(): death_frames += 1
		if handing_off or scene._animation_lock or scene._reward_intro_pending(): continue
		var screen: Dictionary = Watch.won_state(scene, scene._run_state)
		_emit("continued_ready", {"context": _context(), "initial": initial, "screen": screen, "disk": _disk(scene),
			"victory_replayed": saw_victory, "death_frames": death_frames,
			"reward_visible": scene._relic_choice_overlay.visible})
		_close(scene)
		return
	_fail("Continue did not reach an input boundary")

func _disk(owner: Node) -> Dictionary:
	return Watch.won_state(owner, Watch.disk_state(output.path_join("run.save")))

func _context() -> Dictionary:
	return {"seed": SEED, "decision": decision, "case": kind, "cut": cut,
		"mode": scene._run_state.get("mode") if is_instance_valid(scene) else null}

func _report_scene_event(event: String, data: Dictionary) -> void:
	data["context"] = _context()
	_emit(event, data)

func _emit(event: String, data: Dictionary) -> void:
	var line: String = JSON.stringify({"event": event, "data": data})
	log.store_line(line)
	log.flush()
	print("QA144 " + line)

func _close(owner: Node) -> void:
	owner.queue_free()
	for index: int in range(4): await process_frame
	quit()

func _fail(reason: String) -> void:
	push_error("QA144 " + reason)
	quit(1)
