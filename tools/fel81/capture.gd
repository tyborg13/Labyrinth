extends SceneTree
## Run the release combat scene through its card/board input handlers.

const Fixture = preload("fixture.gd")
const Vocabulary = preload("vocabulary.gd")
const RunScene = preload("res://scripts/run_scene.gd")
const Scene = preload("res://scenes/run_scene.tscn")
const Settings = preload("res://scripts/settings_store.gd")
const Store = preload("res://scripts/progression_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Cel = preload("res://scripts/cel_look.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const SIZE := Vector2i(1920, 1080)
const UI_SCALE := 1.0
const WAIT_MSEC := 8000
const SETTLE_FRAMES := 3
const NO_TILE := Vector2i(-1, -1)

var canvas: SubViewport
var scene: RunScene
var dry: bool
var output: String
var play_finished: bool


class HeadlessDraw extends Node:
	func _process(_delta: float) -> void:
		RenderingServer.frame_post_draw.emit()


func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	dry = args.has("--dry-run")
	for arg: String in args:
		if arg.begins_with("--output="): output = arg.trim_prefix("--output=")
	if dry != (DisplayServer.get_name() == "headless") or OS.get_environment("LABYRINTH_CEL_LOOK") != "all":
		await _finish("use LABYRINTH_CEL_LOOK=all and supply --dry-run for headless only")
		return
	if not dry and (Cel._files.is_empty() or not output.is_absolute_path() or DirAccess.make_dir_recursive_absolute(output) != OK):
		await _finish("native capture needs installed cel variants and an absolute writable --output= directory")
		return
	if not _configure():
		await _finish("could not save isolated probe settings and profile")
		return
	var base: Dictionary = Fixture.ordinary_fight()
	if base.is_empty():
		await _finish("generated fight does not match the fixture")
		return
	var ok: bool = await _mount(base)
	for sample: Dictionary in Fixture.CASES:
		if not ok: break
		ok = await _study(base, sample)
	if ok:
		ok = await Vocabulary.capture(self, base)
	await _finish("capture setup or state verification failed" if not ok else "")


func _configure() -> bool:
	Settings.set_storage_path("user://fel81-settings.json")
	Store.set_storage_path("user://fel81-profile.json")
	Store.set_run_storage_path("user://fel81-run.save")
	Analytics.set_storage_dir("user://fel81-analytics")
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = UI_SCALE
	if not Settings.save_settings(settings) or not Store.save_data(Fixture.profile()): return false
	Settings.apply_settings(settings, root, false)
	root.size = SIZE
	canvas = SubViewport.new()
	canvas.size = SIZE
	canvas.disable_3d = true
	canvas.msaa_2d = root.msaa_2d
	canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED if dry else SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	if dry:
		var draw := HeadlessDraw.new()
		draw.process_priority = 1000
		canvas.add_child(draw)
	return true


func _mount(base: Dictionary) -> bool:
	# Resume through the same route as an ordinary combat save.
	if not Store.save_run_state(Fixture.with_hand(base, Fixture.CASES[0]["card"])): return false
	root.set_meta("labyrinth_resume_saved_run", true)
	scene = Scene.instantiate()
	canvas.add_child(scene)
	var ready: bool = await _wait(func() -> bool: return scene.initial_presentation_is_ready() and not scene._animation_lock)
	return _check(ready and scene._run_state.get("mode") == "combat" and scene.board_view.is_visible_in_tree()
		and canvas.size == SIZE and is_equal_approx(Typography.ui_scale(scene), UI_SCALE), "ordinary RunScene combat at 1920x1080 and 100% UI scale")


func _load(base: Dictionary, card: String) -> bool:
	scene._load_run_state(Fixture.with_hand(base, card))
	scene._on_board_tile_hovered(NO_TILE)
	await _settle()
	return _check(scene._card_id_for_hand_index(0) == card and not scene._animation_lock, card + " fixture hand is ready")


func _study(base: Dictionary, sample: Dictionary) -> bool:
	var card: String = sample["card"]
	var near: Vector2i = sample["near"]
	var far: Vector2i = Fixture.FAR
	if not await _load(base, card): return false
	var before: Dictionary = scene._combat_state.duplicate(true)
	var prior_events: int = _card_events().size()
	await scene._on_card_pressed(0)
	if not await _wait(func() -> bool: return not scene.hand_box.is_emphasis_moving()):
		return _check(false, card + " selected hand pose did not settle")
	await _settle()
	if not _check(scene._selected_card_index == 0 and scene._pending_action_index == 0
		and scene._pending_selected_targets.is_empty() and scene._hovered_board_tile == NO_TILE
		and scene._pending_target_tiles.has(near) and scene._pending_target_tiles.has(far), card + " selected before board aim"):
		printerr("FEL81 targets ", scene._pending_target_tiles, " from ", before["player"]["pos"])
		return false
	if not await _capture(card + "_selected"): return false
	if not await _aim(card, near, true): return false
	if not await _aim_shortcut(card, near): return false
	if not await _aim(card, far, false): return false
	if not _check(_card_events().size() == prior_events, card + " selection and hover emitted no card play"): return false
	_commit(far)
	if not await _wait(func() -> bool: return not scene._combat_state["deck"]["hand"].has(card) and not scene._animation_lock):
		return _check(false, card + " commit did not reach the published hand")
	var after: Dictionary = scene._combat_state
	var events: Array[Dictionary] = _card_events()
	var receipt: Dictionary = events.back().get("payload", {}) if events.size() > prior_events else {}
	var targets: Array = receipt.get("selected_targets", [])
	var actual_targets: Array[Vector2i]
	for target: Dictionary in targets:
		actual_targets.append(Vector2i(int(target["x"]), int(target["y"])))
	if not _check(after["player"]["pos"] == far and after["deck"]["discard"].has(card)
		and after["enemies"][0]["hp"] == before["enemies"][0]["hp"] and scene._selected_card_index == -1
		and events.size() == prior_events + 1 and int(receipt.get("target_decision_count", 0)) == 1
		and actual_targets.size() == 2 and actual_targets[0] == far and actual_targets[1] == NO_TILE
		and int(receipt.get("enemy_hp_damage", -1)) == 0 and int(receipt.get("card_plays_spent", 0)) == 1
		and after.get("log", []) == before.get("log", []),
		card + " spent once at the empty aim with no attack damage"):
		printerr("FEL81 commit player=", after["player"]["pos"], " hand=", after["deck"]["hand"],
			" discard=", after["deck"]["discard"], " selected=", scene._selected_card_index,
			" events=", events.size() - prior_events, " targets=", actual_targets)
		return false
	var new_log: Array = (after.get("log", []) as Array).slice((before.get("log", []) as Array).size())
	print("FEL81 LOG %s %s" % [card, new_log])
	if not await _capture(card + "_committed"): return false
	return _check(await _wait(func() -> bool: return play_finished), card + " playback did not finish")


func _commit(tile: Vector2i) -> void:
	play_finished = false
	await scene._on_board_tile_clicked(tile)
	play_finished = true


func _aim(card: String, tile: Vector2i, has_target: bool) -> bool:
	_hover(tile)
	await _settle()
	var state: Dictionary = scene._preview_combat_state
	var actions: Array = scene._pending_actions
	var engine: RefCounted = scene._combat_engine
	var moved: Dictionary = engine.apply_player_action(state, actions[0], tile)
	var targets: Array[Vector2i] = engine.valid_targets_for_player_action(moved, actions[1])
	var forecast: Dictionary = scene._pass_preview_confirmed_hover_state(tile)
	var border: Node2D = scene.board_view.get("_targeted_tile_highlight")
	var in_range: bool = targets.has(Fixture.ENEMY) if has_target else targets.is_empty()
	if not _check(scene._hovered_board_tile == tile and scene._pending_target_tiles.has(tile)
		and scene._pending_selected_targets.is_empty() and moved["player"]["pos"] == tile and in_range
		and border.visible and border.get("tone") == "move"
		and forecast.get("player", {}).get("pos") == tile and forecast["enemies"][0]["hp"] == state["enemies"][0]["hp"],
		"%s hover %s from %s reaches %s and previews a ground-only decision" % [card, tile, state["player"]["pos"], targets]):
		return false
	return await _capture(card + ("_aim_with_target" if has_target else "_aim_without_target"))


func _aim_shortcut(card: String, approach: Vector2i) -> bool:
	_hover(Fixture.ENEMY)
	await _settle()
	var preview: Dictionary = scene._active_card_preview()
	var shortcut: Dictionary = scene._shortcut_plan_for_tile(preview, Fixture.ENEMY)
	var border: Node2D = scene.board_view.get("_targeted_tile_highlight")
	var forecast: Dictionary = scene._pass_preview_confirmed_hover_state(Fixture.ENEMY)
	if not _check(shortcut.get("move_target") == approach and border.visible and border.get("tone") == "attack"
		and not forecast.is_empty() and forecast["enemies"][0]["hp"] < scene._combat_state["enemies"][0]["hp"],
		card + " enemy aim picks the hovered legal approach and previews attack damage"):
		return false
	return await _capture(card + "_aim_enemy_shortcut")


func _hover(tile: Vector2i) -> void:
	scene._on_board_tile_hovered(tile)
	var board: Control = scene.board_view
	var point: Vector2 = board.get_global_transform_with_canvas() * board.world_position_for_tile(tile)
	scene._sync_click_targeting_arrow(point)


func _card_events() -> Array[Dictionary]:
	return Analytics.load_all_events().filter(func(event: Dictionary) -> bool: return event.get("event_type") == "card_played")


func _wait(condition: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + WAIT_MSEC
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	return condition.call()


func _settle() -> void:
	for _frame: int in SETTLE_FRAMES:
		await process_frame


func _capture(name: String) -> bool:
	if not dry:
		await RenderingServer.frame_post_draw
		var image: Image = canvas.get_texture().get_image()
		if not _check(image != null and image.get_size() == SIZE, name + " has a native 1920x1080 backing"): return false
		var path: String = output.path_join(name + ".png")
		if not _check(image.save_png(path) == OK, "write " + path): return false
		print(path)
	print("FEL81 PASS " + name)
	return true


func _check(ok: bool, description: String) -> bool:
	if not ok: printerr("FEL81 FAILED " + description)
	return ok


func _finish(error: String) -> void:
	if is_instance_valid(scene):
		scene.queue_free()
		await _settle()
	if is_instance_valid(canvas):
		canvas.queue_free()
		await _settle()
	preload("res://scripts/presentation_clock.gd").release_shutdown_callables()
	if error.is_empty(): print("FEL81 CAPTURE SETUP: PASS dry_run=", dry)
	else: printerr("FEL81 FAILED " + error)
	quit(0 if error.is_empty() else 1)
