extends "res://tools/perf175/probe.gd"
## Fresh process per publication path, including the frames before entry.

const Assets = preload("res://scripts/asset_loader.gd")
const BONFIRE_PATH := "res://assets/art/tiles/campfire_bonfire_idle.png"

var _frame_started: int
var _process_trace: Trace
var _frame_times: Array[Dictionary]

func _sample_frame() -> void:
	var now: int = Time.get_ticks_usec()
	_frame_times.append({"frame": _frame_times.size(), "start_us": _frame_started,
		"us": now - _frame_started, "process_us": maxi(0, _process_trace.process_end_us - _frame_started)})
	_frame_started = now

func _run() -> void:
	var path: String = OS.get_environment("PERF176_PUBLICATION_CASE")
	root.content_scale_size = SIZE
	root.content_scale_factor = SCALE
	root.size = SIZE
	Engine.max_fps = FPS
	Clock.use_headless_fixed_fps(FPS)
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Store.set_storage_path("user://perf176-publication-profile.json")
	Store.set_run_storage_path("user://perf176-publication-run.save")
	Settings.set_storage_path("user://perf176-publication-settings.json")
	Analytics.set_storage_dir("user://perf176-publication-analytics")
	var settings: Dictionary = Settings.default_settings()
	settings.merge({"ui_scale": SCALE, "display_mode": "windowed", "reduced_motion": false}, true)
	if not Settings.save_settings(settings):
		_fail("Could not save publication settings")
		return
	var route: Dictionary = Routes.find("campfire")
	var passed: bool
	if not route.is_empty():
		if path == "resume":
			passed = await _measure_resume(route)
		else:
			_begin_frame_receipt()
			passed = await _visit(path, route)
	if not passed:
		_fail("Publication route %s failed: %s" % [path, error])
		return
	await boundary()
	print("PERF176 PUBLICATION ", JSON.stringify({"kind": "frames", "frames": _frame_times}))
	print("PERF176 PUBLICATION ROUTE PASS path=%s cel=%s frame=%d" % [path, Cel.mode, Engine.get_process_frames()])
	await close_host()
	await settle()
	quit()

func _begin_frame_receipt() -> void:
	_frame_started = Time.get_ticks_usec()
	process_frame.connect(_sample_frame)
	_process_trace = Trace.new()
	root.add_child(_process_trace)

func _campfire_checkpoint(route: Dictionary) -> Dictionary:
	var rules := preload("res://scripts/run_engine.gd").new()
	return rules.move_to_room(route.previous, route.destination)

func _measure_resume(route: Dictionary) -> bool:
	var state: Dictionary = _campfire_checkpoint(route)
	if state.get("mode") != "campfire": return reject("Could not stage campfire checkpoint")
	if not Store.save_data(state["progression"]) or not Store.save_run_state(state):
		return reject("Could not save isolated resume fixture")
	# Compile and instantiate the fixture before the entry frame. Resume
	# still installs the checkpoint and builds its board in the same frame.
	host = load("res://scenes/run_scene.tscn").instantiate()
	root.set_meta("labyrinth_resume_saved_run", true)
	await process_frame
	_begin_frame_receipt()
	root.add_child(host)
	current_scene = host
	return await _wait_mode("campfire", route.destination)

func _visit(path: String, route: Dictionary) -> bool:
	var destination: Vector2i = route.destination
	if path in ["resume", "title"]:
		var state: Dictionary = _campfire_checkpoint(route)
		if state.get("mode") != "campfire": return reject("Could not stage campfire checkpoint")
		if path == "resume": return await open_host(state)
		return await _continue_from_title(state)
	if not await open_host(route.previous): return false
	if path == "door-cold":
		var door: Vector2i = host._door_tile_for_destination(destination)
		if not host._exit_destinations_by_tile.has(door): return reject("Missing cold board exit")
		host.board_view.tile_clicked.emit(door)
		return await _wait_mode("campfire", destination)
	if path == "mystery":
		var rooms: Dictionary = host._run_state["rooms"]
		var room: Dictionary = rooms.get(destination, rooms.get("%d,%d" % [destination.x, destination.y], {}))
		if room.is_empty(): return reject("Missing mystery fixture destination")
		room["type"] = "mystery"
		room["mystery_type"] = "campfire"
	if path != "automatic": host._open_large_map()
	if path == "map-travel":
		await boundary()
		if Assets.has_cached_texture(BONFIRE_PATH): return reject("Immediate selection missed the cold publication")
	else:
		var deadline: int = Time.get_ticks_msec() + READY_MS
		while not Assets.has_cached_texture(BONFIRE_PATH) and Time.get_ticks_msec() < deadline:
			await boundary()
		if not Assets.has_cached_texture(BONFIRE_PATH): return reject("Map did not publish the bonfire")
		await settle()
	if not host._large_map_view.can_activate_room(destination): return reject("Campfire cannot be selected on the map")
	host._large_map_view.activate_room(destination)
	return await _wait_mode("campfire", destination)

func _continue_from_title(state: Dictionary) -> bool:
	if not Store.save_data(state["progression"]) or not Store.save_run_state(state):
		return reject("Could not save title checkpoint")
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await settle()
	if menu.continue_button.disabled: return reject("Title Continue is disabled")
	menu.continue_button.pressed.emit()
	var deadline: int = Time.get_ticks_msec() + READY_MS
	while Time.get_ticks_msec() < deadline:
		await boundary()
		if current_scene == null or not current_scene.has_method("initial_presentation_is_ready"): continue
		if current_scene.initial_presentation_is_ready():
			host = current_scene
			return host._run_state.get("mode") == "campfire"
	return reject("Title Continue did not reach campfire")
