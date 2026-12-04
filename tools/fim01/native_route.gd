extends SceneTree
## Real menu-to-completion take. Read scene state for readiness and targeting;
## every player action enters the root viewport as input.

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Cel = preload("res://scripts/cel_look.gd")
const Graph = preload("res://scripts/section_map_graph.gd")
const RouteInput = preload("res://tools/smoke_recording/route_input.gd")
const RouteCombat = preload("res://tools/smoke_recording/route_combat.gd")

const SIZE := Vector2i(1920, 1080)
const UI_SCALE: float = 1.0
const FPS: int = 30
const LAYOUT_FRAMES: int = 6
const WAIT_FRAMES: int = 3600
const FIXTURE_SEED: int = 1
const DIALOGUE_HOLD: float = 1.5
const PROOF_HOLD: float = 1.0
const POINTER_AWAY := Vector2(960, 96)
const COMMIT_PHASES := [Tutorial.PHASE_FINISH_FIRST_CARD, Tutorial.PHASE_FINISH_KILL_CARD]

var scene: Node
var driver: RouteInput
var failed: bool
var _output: String
var _dry_run: bool
var _previous_user_dir: String
var _combat: RouteCombat
var _captures: Dictionary = {}
var _card_rects: Dictionary = {}
var _start_frame: int
var _end_frame: int

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	Runtime.apply_from_environment()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): _output = arg.trim_prefix("--out=")
		if arg == "--dry-run": _dry_run = true
		if arg.begins_with("--previous-user-dir="): _previous_user_dir = arg.trim_prefix("--previous-user-dir=")
	if not require(_dry_run == (DisplayServer.get_name() == "headless"), "Check rehearsal or renderer mode"): return
	if not require(_dry_run or not _previous_user_dir.is_empty() or not Engine.get_write_movie_path().is_empty(),
		"Use Movie Maker with audio for the first take"): return
	if not require(_dry_run or (Cel.mode == "all" and not Cel._files.is_empty()), "Use the installed cel look"): return
	if not require(DirAccess.dir_exists_absolute(_output), "Existing output directory"): return
	if _previous_user_dir.is_empty():
		if not require(not Store.load_data().get(Store.EMACIATED_FIRST_MEETING_SEEN_KEY)
			and int(Store.load_data().get("run_counter", -1)) == 0 and not Store.has_saved_run(), "Fresh isolated profile"): return
	else:
		if not require(_previous_user_dir.is_absolute_path() and DirAccess.dir_exists_absolute(_previous_user_dir),
			"Reuse the first take's isolated user directory"): return
		Store.set_storage_path(_previous_user_dir.path_join(Store.DEFAULT_STORAGE_PATH.get_file()))
		Store.set_run_storage_path(_previous_user_dir.path_join(Store.DEFAULT_RUN_STORAGE_PATH.get_file()))
		if not require(Store.load_data().get(Store.EMACIATED_FIRST_MEETING_SEEN_KEY) == true
			and int(Store.load_data().get("run_counter", -1)) == 1 and Store.has_saved_run(),
			"Verified first take profile and checkpoint"): return
	if not _dry_run:
		root.mode = Window.MODE_WINDOWED
		DisplayServer.window_set_size(SIZE)
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.set_meta("labyrinth_performance_probe_seed", FIXTURE_SEED)
	root.notify_mouse_entered()
	driver = RouteInput.new(self, false)
	_combat = RouteCombat.new(self)
	if _dry_run: process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	RenderingServer.frame_post_draw.connect(_witness_rendered_commit)
	var settings := Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = UI_SCALE
	if not require(Settings.save_settings(settings), "Write isolated capture settings"): return
	if not require(change_scene_to_file("res://scenes/main_menu.tscn") == OK, "Load production main menu"): return
	if not await until(func() -> bool: return _usable_named(current_scene, "StartButton"), "Main menu ready"): return
	witness("main_menu")
	await frames(LAYOUT_FRAMES)
	_start_frame = _frame_number()
	await _hold()
	await click_named(current_scene, "StartButton")
	if not _previous_user_dir.is_empty():
		await _record_next_run()
		return
	if not await _await_run(): return
	witness("first_waypoint")
	if not await _read_dialogue("emaciated_first_meeting", 5, "dialogue"): return
	if not require(Store.load_data().get(Store.EMACIATED_FIRST_MEETING_SEEN_KEY) == true, "First meeting acknowledgement saved"): return
	if not await _enter_map_room(true): return
	witness("first_room %s" % _state()["current_room"])
	if not await until(func() -> bool:
		return _usable_named(scene, "PreBattleStartButton") and scene.get("_pre_battle_entry_tween") == null,
		"Pre-battle Begin ready"): return
	await click_named(scene, "PreBattleStartButton")
	if not await until(func() -> bool: return mode() == "combat", "Start button enters combat"): return
	witness("began_first_combat")
	if not await _guided_combat(): return
	await _combat.finish_fight()
	if not require(not failed and mode() == "reward", "Win the real guided encounter"): return
	if not await _phase(Tutorial.PHASE_CHOOSE_REWARD): return
	await _reward()
	if not await _keep_new_gear(): return
	if not await _phase(Tutorial.PHASE_CHOOSE_PATH): return
	if not await _enter_map_room(false): return
	if not await _phase(Tutorial.PHASE_COMPLETE): return
	await _continue()
	if not await until(func() -> bool: return Tutorial.is_completed(Store.load_data()), "Tutorial completion saved"): return
	await _hold()
	_end_frame = _frame_number()
	Store.flush_pending_run_saves()
	var receipt := FileAccess.open(_output.path_join("route.json"), FileAccess.WRITE)
	if not require(receipt != null, "Open take receipt"): return
	receipt.store_string(JSON.stringify({
		"start_frame": _start_frame, "end_frame": _end_frame, "stills": _captures, "card_rects": _card_rects,
		"user_dir": ProjectSettings.globalize_path("user://"),
	}, "\t"))
	receipt.close()
	print("FIM01 ROUTE PASS live_voiced_phases=%d first_meeting_lines=5" % (_captures.size() - 5))
	_combat = null
	quit()

func _record_next_run() -> void:
	if not await until(func() -> bool: return _usable_named(current_scene, "ReplacementConfirmButton"), "Confirm replacement descent"): return
	await click_named(current_scene, "ReplacementConfirmButton")
	if not await _await_run(): return
	var dialogue: Dictionary = scene.get("_dialogue_script")
	var dialogue_id: String = str(dialogue.get("id", ""))
	if not require(dialogue_id.ends_with("_emaciated_man") and dialogue["lines"][0]["text"] == "Hehehe. You're back... so soon.",
		"Same profile hears the returning dialogue on run two, got " + dialogue_id): return
	if not await _read_dialogue(dialogue_id, 1, "returning"): return
	print("FIM01 RETURNING PASS run_counter=%d dialogue=%s" % [int(Store.load_data()["run_counter"]), dialogue_id])
	_combat = null
	quit()

func _await_run() -> bool:
	if not await until(func() -> bool:
		return is_instance_valid(current_scene) and current_scene.name == "RunScene" and current_scene.get("_dialogue_active"),
		"Load the Waypoint and its automatic dialogue"): return false
	scene = current_scene
	return true

func _read_dialogue(id: String, count: int, prefix: String) -> bool:
	if not require(scene.get("_dialogue_script").get("id") == id, "Expected " + id): return false
	for index: int in range(count):
		if not await until(func() -> bool:
			return scene.get("_dialogue_line_index") == index and scene.get("_dialogue_text_complete"),
			"Fully reveal %s line %d" % [id, index + 1]): return false
		await _still("%s-%d" % [prefix, index + 1])
		await _hold(DIALOGUE_HOLD)
		var overlay: Control = scene.get("_dialogue_overlay")
		await driver.click(overlay.get_global_transform_with_canvas() * Vector2(16, 16))
	return not failed

func _enter_map_room(automatic: bool) -> bool:
	var scrim: Control = scene.get("_large_map_scrim")
	if not automatic and not scrim.visible:
		if not await until(func() -> bool: return not scene.get("_animation_lock") and driver.usable(scene.get("_section_map_hud_button")),
			"Section map button ready"): return false
		var button: Control = scene.get("_section_map_hud_button")
		await driver.click(driver.point(button))
	var map: Control = scene.get("_large_map_view")
	var from: Vector2i = _state()["current_room"]
	for _frame: int in range(WAIT_FRAMES):
		await process_frame
		if not scrim.is_visible_in_tree() or not is_equal_approx(scrim.modulate.a, 1.0): continue
		var rooms: Dictionary = map.call("selectable_room_global_rects", map.call("available_destinations"))
		for coord: Vector2i in rooms:
			if str(Graph.room(_state(), coord).get("type", "")) != "combat": continue
			var node: Control = map.get("node_buttons").get(coord)
			if not driver.usable(node) or not map.call("can_activate_room", coord): continue
			var point: Vector2 = map.get_canvas_transform() * (rooms[coord] as Rect2).get_center()
			driver.motion(point)
			await process_frame
			# The map intro may cover the nodes even after the scrim is visible.
			# Wait until the viewport delivers hover to the actual room control.
			if not _hover_reaches(node): continue
			await driver.click(point)
			if map.get("activation_coord") == coord or _state().get("current_room") != from:
				return await until(func() -> bool: return _state().get("current_room") == coord and mode() == "pre_battle",
					"Travel completes at the next combat room")
	return require(false, "Map never accepted room input")

func _guided_combat() -> bool:
	if not await _tile_phase(Tutorial.PHASE_SELECT_PLAYER): return false
	if not await _tile_phase(Tutorial.PHASE_CHOOSE_MOVE): return false
	if not await _ack(Tutorial.PHASE_FLOOR_LOOT): return false
	if not await _phase(Tutorial.PHASE_INSPECT_ENEMY): return false
	var tiles: Array = scene.call("_guided_tutorial_allowed_board_tiles")
	if not require(tiles.size() == 1, "One prescribed enemy to inspect"): return false
	driver.motion(_combat.tile_point(tiles[0]))
	if not await _ack(Tutorial.PHASE_CONFIRM_INTENT): return false
	if not await _ack(Tutorial.PHASE_CARD_PLAYS): return false
	if not await _select(Tutorial.PHASE_SELECT_CARD_FOR_CANCEL): return false
	if not await _phase(Tutorial.PHASE_CANCEL_CARD): return false
	await _combat.cancel_mouse()
	if not await _select(Tutorial.PHASE_SELECT_FIRST_CARD): return false
	if not await _tile_phase(Tutorial.PHASE_SELECT_FIRST_TARGET): return false
	if not await _ack(Tutorial.PHASE_FIRST_PLAY): return false
	if not await _select(Tutorial.PHASE_SELECT_KILL_CARD): return false
	if not await _tile_phase(Tutorial.PHASE_SELECT_KILL_TARGET): return false
	if not await _ack(Tutorial.PHASE_KILL_REFUND): return false
	if not await _select(Tutorial.PHASE_SELECT_REFUND_CARD): return false
	if not await _tile_phase(Tutorial.PHASE_FINISH_REFUND_CARD): return false
	if not await _ack(Tutorial.PHASE_TURN_CLOCK): return false
	if not await _phase(Tutorial.PHASE_PASS_TURN): return false
	await _combat.pass_turn()
	return await _ack(Tutorial.PHASE_CORE_COMPLETE)

func _tile_phase(id: String) -> bool:
	if not await _phase(id): return false
	var tiles: Array = scene.call("_guided_tutorial_allowed_board_tiles")
	if not require(tiles.size() == 1, "One legal board tile for " + id): return false
	await _combat.click_tile(tiles[0])
	return not failed

func _select(id: String) -> bool:
	if not await _phase(id): return false
	var cards: Array = scene.call("_guided_tutorial_playable_card_indices")
	if not require(cards.size() == 1, "One legal card for " + id): return false
	return await _combat.select_mouse(cards[0])

func _ack(id: String) -> bool:
	if not await _phase(id): return false
	await _continue()
	return not failed

func _continue() -> void:
	var button: Control = _prompt().get("_continue_button")
	if require(driver.usable(button), "Lesson continuation is active"):
		await driver.click(driver.point(button))

func _phase(id: String) -> bool:
	if not await until(func() -> bool:
		return driver.usable(_prompt()) and _prompt().get_meta("prompt_id", "") == id and not scene.get("_animation_lock"),
		"Visible lesson " + id): return false
	await frames(LAYOUT_FRAMES)
	if not require(_prompt().get_meta("prompt_id", "") == id, "Settled lesson " + id): return false
	await _still("phase-" + id)
	await _hold()
	return not failed

func _reward() -> void:
	var recover: Control = scene.find_child("RewardRecoverButton", true, false)
	if driver.usable(recover):
		await driver.click(driver.point(recover))
		return
	var row: Control = scene.find_child("RewardCardRow", true, false)
	if not require(driver.usable(row) and row.get_child_count() > 0, "A reward choice is available"): return
	var card: Control = row.get_child(0).get_node("CardScaleFrame").get_child(0)
	await driver.click(driver.point(card))

# fim-04's "Equip it?" prompt for the floor-loot weapon follows the guided reward; the route keeps it in the pack.
func _keep_new_gear() -> bool:
	if not await until(func() -> bool:
		return is_instance_valid(scene.get("_equip_prompt")) or (driver.usable(_prompt()) and _prompt().get_meta("prompt_id", "") == Tutorial.PHASE_CHOOSE_PATH),
		"Equip prompt or path lesson"): return false
	while not failed and is_instance_valid(scene.get("_equip_prompt")):
		var prompt: Control = scene.get("_equip_prompt")
		var prompt_ref: WeakRef = weakref(prompt)
		if not await until(func() -> bool:
			var current: Control = prompt_ref.get_ref()
			return current == null or (bool(current.call("input_live")) and driver.usable(current.get("keep_button"))),
			"Equip prompt ready"): return false
		if not is_instance_valid(prompt): continue
		if not require(not driver.usable(_prompt()), "Lesson card hidden under the equip prompt"): return false
		await _still("equip-prompt")
		await _hold()
		await driver.click(driver.point(prompt.get("keep_button")))
		if not await until(func() -> bool: return scene.get("_equip_prompt") != prompt_ref.get_ref() or prompt_ref.get_ref() == null,
			"Equip prompt closed"): return false
	return not failed

func _prompt() -> Control:
	return scene.get("_contextual_combat_prompt")

func _state() -> Dictionary:
	return scene.get("_run_state")

func battle() -> Dictionary:
	return scene.get("_combat_state")

func hand() -> Array:
	return battle().get("deck", {}).get("hand", [])

func mode() -> String:
	return str(_state().get("mode", ""))

func combat_ready() -> bool:
	return mode() == "combat" and not scene.get("_animation_lock") and not scene.get("_dialogue_active") \
		and not scene.get("_opening_hand_draw_in_progress") and not hand().is_empty() \
		and scene.get("_combat_engine").call("is_player_turn", battle())

func click_named(parent: Node, name_: String) -> void:
	for _frame: int in range(WAIT_FRAMES):
		if failed or not is_instance_valid(parent): return
		var control: Control = parent.find_child(name_, true, false)
		if driver.usable(control):
			driver.motion(driver.point(control))
			await process_frame
			if driver.usable(control) and _hover_reaches(control):
				if _dry_run: witness("click_" + name_)
				await driver.click(driver.point(control))
				return
		else:
			await process_frame
	require(false, "Viewport never routed hover to %s (hover=%s)" % [name_, root.gui_get_hovered_control()])

func _hover_reaches(control: Control) -> bool:
	var hovered := root.gui_get_hovered_control()
	return hovered == control or (hovered != null and control.is_ancestor_of(hovered))

func _usable_named(parent: Node, name_: String) -> bool:
	return is_instance_valid(parent) and driver.usable(parent.find_child(name_, true, false))

func frames(count: int) -> void:
	for _frame: int in range(count):
		await process_frame

func _hold(seconds: float = PROOF_HOLD) -> void:
	await frames(LAYOUT_FRAMES if _dry_run else roundi(seconds * FPS))

func _frame_number() -> int:
	return Engine.get_process_frames() if _dry_run else Engine.get_frames_drawn()

func _still(name_: String) -> void:
	if not _dry_run: await RenderingServer.frame_post_draw
	_record_still(name_)

func _witness_rendered_commit() -> void:
	if not is_instance_valid(scene) or not driver.usable(_prompt()): return
	var phase: String = str(_prompt().get_meta("prompt_id", ""))
	var name_: String = "phase-" + phase
	if not COMMIT_PHASES.has(phase) or _captures.has(name_): return
	_record_still(name_)

func _record_still(name_: String) -> void:
	_captures[name_] = _frame_number()
	if name_.begins_with("phase-"):
		var card: Control = _prompt().get("_callout")
		var rect: Rect2i = Rect2i(card.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, card.size))
		_card_rects[name_.trim_prefix("phase-")] = [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
	if _dry_run:
		witness(name_)
		return
	var image: Image = root.get_texture().get_image()
	if image.get_size() != SIZE:
		image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	var path: String = _output.path_join(name_ + ".png")
	if require(image.save_png(path) == OK, "Save " + name_): print(path)

func until(predicate: Callable, detail: String, budget: int = WAIT_FRAMES) -> bool:
	for _frame: int in range(budget):
		if failed: return false
		if predicate.call(): return true
		await process_frame
	var current_name: String = str(current_scene.name) if is_instance_valid(current_scene) else "<none>"
	var state: String = " mode=%s phase=%s" % [mode(), scene.get("_guided_tutorial_phase_id")] if is_instance_valid(scene) else ""
	return require(false, "%s timed out in %s%s" % [detail, current_name, state])

func require(condition: bool, detail: String) -> bool:
	if not condition and not failed:
		failed = true
		push_error("FIM01 ROUTE: " + detail)
		quit(1)
	return condition

func require_click_target(condition: bool, target: Control, detail: String) -> bool:
	if not condition:
		var point: Variant = driver.point(target) if is_instance_valid(target) else null
		driver.diagnostics.remember(point, target, detail)
	return require(condition, detail)

func witness(detail: String) -> void:
	print("FIM01 ROUTE " + detail)
