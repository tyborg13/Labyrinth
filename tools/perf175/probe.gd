extends SceneTree
## Run the release input handlers with private checkpoints at each route start.
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Store = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Cel = preload("res://scripts/cel_look.gd")
const Clock = preload("res://scripts/presentation_clock.gd")
const ViewportCheck = preload("res://tools/hitch_census/viewport.gd")
const Routes = preload("res://tools/perf175/routes.gd")
const Trace = preload("res://tools/perf175/trace.gd")
const Paths = preload("res://scripts/path_utils.gd")
const CAPTURE = preload("res://tools/perf175/identity.gd")
const SIZE := Vector2i(1920, 1080)
const SCALE := 1.0
const FPS := 60
const SETTLE_FRAMES := 12
const READY_MS := 45000
const PROBE_SEED := 175
const CLEAR_CARD := "quick_stab"
const CLEAR_HP := 1

var _output: String
var _case: String
var _mode: String
var _reduced: bool
var _native: bool
var host: Control
var trace: Trace
var identity: CAPTURE
var error: String
var trial: Dictionary

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--output="): _output = arg.trim_prefix("--output=")
		elif arg.begins_with("--case="): _case = arg.trim_prefix("--case=")
		elif arg.begins_with("--mode="): _mode = arg.trim_prefix("--mode=")
		elif arg == "--reduced-motion": _reduced = true
	_native = DisplayServer.get_name() != "headless"
	if not _output.is_absolute_path() or Cel.mode != "all" or Cel._files.is_empty():
		_fail("Absolute output and installed cel look required")
		return
	if (_mode == "capture" and not _native) or (_mode == "capture-dry-run" and _native):
		_fail("Capture mode and renderer disagree")
		return
	root.mode = Window.MODE_WINDOWED
	root.content_scale_size = SIZE
	root.content_scale_factor = SCALE
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.size = SIZE
	Engine.max_fps = FPS
	OS.low_processor_usage_mode = false
	OS.low_processor_usage_mode_sleep_usec = 0
	if _native: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	trace = Trace.new()
	root.add_child(trace)
	if not _native:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
		if _mode != "capture": Clock.use_headless_fixed_fps(FPS)
	if _case == "identity":
		seed(PROBE_SEED)
		identity = CAPTURE.new(self, _output, _native)
	Store.set_storage_path("user://perf175-profile.json")
	Store.set_run_storage_path("user://perf175-run.save")
	Settings.set_storage_path("user://perf175-settings.json")
	Analytics.set_storage_dir("user://perf175-analytics")
	var settings: Dictionary = Settings.default_settings()
	settings.merge({"ui_scale": SCALE, "display_mode": "windowed", "reduced_motion": _reduced}, true)
	if not Settings.save_settings(settings):
		_fail("Could not save isolated probe settings")
		return
	await boundary()
	var viewport: Dictionary = ViewportCheck.capture(root)
	var validation: Dictionary = ViewportCheck.validate(viewport, SIZE, SCALE)
	if not str(validation.failure).is_empty():
		_fail(validation.failure)
		return
	var kind: String = "door" if _case == "identity" else _case
	print("PERF175 finding generated route ", kind)
	var route: Dictionary = Routes.find(kind)
	if route.is_empty():
		_fail("No generated route for " + kind)
		return
	var reports: Dictionary = {}
	var trials: PackedStringArray = ["cold", "warm"] if identity == null else ["identity"]
	for arm: String in trials:
		trial = {"route_seed": route.previous.seed, "destination": str(route.destination)}
		if not await _route(kind, route):
			_fail(error)
			return
		await close_host()
		reports[arm] = trial
		for key: String in trial:
			if trial[key] is Dictionary and trial[key].has("counts"):
				print("PERF175 %s %s %s" % [arm, key, JSON.stringify(trial[key].counts)])
	if identity != null and not await identity.xrays():
		_fail(error)
		return
	var report := FileAccess.open(_output.path_join("receipt.json"), FileAccess.WRITE)
	if report == null:
		_fail("Could not write receipt")
		return
	report.store_string(JSON.stringify({"cases": reports, "viewport": viewport, "native": _native,
		"cel_look": Cel.mode, "reduced_motion": _reduced, "source_sha256": OS.get_environment("PERF175_SOURCE_SHA256"),
		"metal_bundle": OS.get_environment("PERF175_BUNDLE"), "renderer": RenderingServer.get_current_rendering_driver_name(),
		"godot": Engine.get_version_info().string, "captures": identity.frames if identity != null else {}}, "\t"))
	report.close()
	print("PERF175 %s PASS case=%s trials=%d native=%s" % [_mode, _case, reports.size(), _native])
	quit()

func _route(kind: String, route: Dictionary) -> bool:
	print("PERF175 route ", route.previous.seed, " ", route.previous.current_room, " -> ", route.destination)
	if not await open_host(route.previous): return false
	var dest: Vector2i = route.destination
	var door: Vector2i = host._door_tile_for_destination(dest)
	if not host._exit_destinations_by_tile.has(door): return reject("Missing board exit for %s" % dest)
	var expected: String = {"door": "pre_battle", "battle": "pre_battle", "campfire": "campfire", "scavenger": "room"}[kind]
	var label: String = {"door": "", "battle": "pre_battle", "campfire": "campfire", "scavenger": "scavenger"}[kind]
	_start(label)
	host.board_view.tile_clicked.emit(door)
	if not await _wait_mode(expected, dest): return false
	_finish(label)
	if kind == "scavenger" and host._current_room_merchant_kind() != "scavenger":
		return reject("Generated room did not open as Scavenger")
	if kind not in ["door", "battle"]: return true
	if identity != null:
		await identity.align()
		if not identity.record("pre-battle"): return false
	var begin: BaseButton = host._pre_battle_panel.find_child("PreBattleStartButton", true, false)
	if not is_instance_valid(begin) or not begin.is_visible_in_tree() or begin.disabled:
		return reject("Pre-battle Start button is unavailable")
	_start("begin" if kind == "battle" else "")
	begin.pressed.emit()
	if not await _wait_mode("combat", dest): return false
	if kind == "battle":
		_finish("begin")
		return true
	# Stage the final hit in the same generated room, then use the real card,
	# victory, reward and board-exit handlers. The fixture only changes setup.
	if not await _clear_fight(dest): return false
	if host._run_state.get("mode") == "reward":
		host._on_skip_reward_pressed()
	if not await _wait_mode("room", dest): return false
	var exits: Array = host._run_engine.exit_options(host._run_state)
	if exits.is_empty(): return reject("Cleared room did not expose a door")
	door = exits.front().door_tile
	if not host._exit_destinations_by_tile.has(door): return reject("Cleared-room exit missing from board")
	if identity != null: await identity.align()
	_start("door")
	host.board_view.tile_clicked.emit(door)
	var seen: Dictionary = {}
	var until: int = Time.get_ticks_msec() + READY_MS
	while Time.get_ticks_msec() < until:
		await boundary()
		var step: int = int(host.board_view.presentation.get("door_opening", {}).get("frame", -1))
		if step >= 0 and not seen.has(step):
			seen[step] = true
			if identity != null and not identity.record("door-%02d" % step): return false
		if host._run_state.get("current_room") == exits.front().coord and _settled(): break
	if host._run_state.get("current_room") != exits.front().coord or not _settled() or seen.is_empty():
		return reject("Door did not animate and settle in destination")
	var expected_steps: int = 1 if _reduced else host.DOOR_OPENING_FRAMES
	if identity != null and seen.size() != expected_steps:
		return reject("Capture missed door steps. Saw %s expected %d" % [seen.keys(), expected_steps])
	trial["door_steps"] = seen.keys()
	await settle()
	_finish("door")
	return true

func _clear_fight(room: Vector2i) -> bool:
	var checkpoint: Dictionary = host._run_state.duplicate(true)
	var combat: Dictionary = checkpoint.combat_state
	var target: Dictionary = {}
	for enemy: Dictionary in combat.get("enemies", []):
		if host._combat_engine._enemy_footprint_tiles(enemy).size() == 1:
			target = enemy
			break
	if target.is_empty(): return reject("Door fixture needs a single-tile opponent")
	var player: Vector2i = combat.player.pos
	var grid: Array = combat.grid
	var tile := Vector2i(-1, -1)
	for direction: Vector2i in [Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN]:
		var candidate: Vector2i = player + direction
		if Paths.is_passable(grid, candidate):
			tile = candidate
			break
	if tile.x < 0: return reject("Door fixture needs adjacent floor for the final hit")
	target["hp"] = CLEAR_HP
	target["pos"] = tile
	var enemies: Array[Dictionary]
	enemies.append(target)
	combat["enemies"] = enemies
	combat["deck"]["hand"] = [CLEAR_CARD]
	host._load_run_state(checkpoint)
	if not await _wait_mode("combat", room): return false
	host._on_card_pressed(0)
	await boundary()
	if not host._pending_target_tiles.has(tile):
		return reject("Final-hit fixture target %s is absent from %s" % [tile, host._pending_target_tiles])
	host.board_view.tile_clicked.emit(tile)
	var until: int = Time.get_ticks_msec() + READY_MS
	while Time.get_ticks_msec() < until:
		await boundary()
		if host._run_state.get("mode") in ["reward", "room"] and _settled(): return true
	return reject("Final card hit did not clear the room")

func _start(label: String) -> void:
	if not label.is_empty(): print("PERF175 trigger ", label)
	if not label.is_empty() and identity == null: trace.start(host)

func _finish(label: String) -> void:
	if not label.is_empty() and identity == null: trial[label] = trace.stop()

func open_host(state: Dictionary) -> bool:
	if not Store.save_data(state["progression"]) or not Store.save_run_state(state):
		return reject("Could not stage generated checkpoint")
	root.set_meta("labyrinth_resume_saved_run", true)
	host = load("res://scenes/run_scene.tscn").instantiate()
	root.add_child(host)
	current_scene = host
	var until: int = Time.get_ticks_msec() + READY_MS
	while Time.get_ticks_msec() < until:
		await boundary()
		if not host.initial_presentation_is_ready(): continue
		host._close_dialogue()
		return await _wait_mode(state.mode, state.current_room)
	return reject("Run scene did not finish loading")

func close_host() -> void:
	Store.flush_pending_run_saves()
	host.queue_free()
	await boundary()
	host = null

func _wait_mode(mode: String, room: Vector2i) -> bool:
	var until: int = Time.get_ticks_msec() + READY_MS
	while Time.get_ticks_msec() < until:
		await boundary()
		if host._run_state.get("mode") != mode or host._run_state.get("current_room") != room: continue
		if not _settled() or (mode == "pre_battle" and not _begin_visible()): continue
		if mode == "combat" and not host._combat_engine.is_player_turn(host._combat_state): continue
		await settle()
		return true
	return reject("Expected %s in %s, found %s in %s (lock=%s dialogue=%s phase=%s)" % [
		mode, room, host._run_state.get("mode"), host._run_state.get("current_room"), host._animation_lock,
		host._dialogue_active, host._room_entry.phase])

func _begin_visible() -> bool:
	return is_instance_valid(host._pre_battle_scrim) and host._pre_battle_scrim.visible

func _settled() -> bool:
	if host._animation_lock: return false
	if host._run_state.get("mode") == "pre_battle":
		return _begin_visible() and host._pre_battle_entry_tween == null \
			and host._pre_battle_panel.focus_behavior_recursive != Control.FOCUS_BEHAVIOR_DISABLED
	return host._room_entry.phase.is_empty()

func settle() -> void:
	for frame: int in SETTLE_FRAMES: await boundary()

func boundary() -> void:
	if _native: await RenderingServer.frame_post_draw
	else: await process_frame

func reject(message: String) -> bool:
	error = message
	return false

func _fail(message: String) -> void:
	push_error("PERF175 " + message)
	quit(1)
