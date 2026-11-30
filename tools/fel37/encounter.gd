extends SceneTree

const Settings = preload("res://scripts/settings_store.gd")
const Progression = preload("res://scripts/progression_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const SIZE := Vector2i(1920, 1080)
const FPS := 60
const SETTLE_LIMIT := 10 * FPS
const WARMUP_FRAMES := FPS
const SAMPLE_FRAMES := 4 * FPS
const READBACK := "user://probes/fel37/fel37-depth4-idle.png"

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		_fail("expected verified fixture directory and timing output path")
		return
	var dry: bool = DisplayServer.get_name() == "headless"
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_factor = 1.0
	OS.low_processor_usage_mode = false
	var scene: Control = load_encounter(root, args[0], false, dry)
	if scene == null:
		_fail("missing verified depth-4 encounter")
		return
	var board: Control = scene.get("board_view")
	var found: bool = false
	for frame: int in SETTLE_LIMIT:
		await _next_frame(dry)
		if ready(scene, board):
			found = true
			break
	if not found:
		_fail("depth-4 encounter did not become ready")
		return
	for frame: int in WARMUP_FRAMES:
		_face_front(board)
		await _next_frame(dry)
	var times := PackedInt64Array()
	var previous: int = Time.get_ticks_usec()
	for frame: int in SAMPLE_FRAMES:
		var renderer: Node = _face_front(board)
		if renderer == null:
			_fail("lost Vaeloryx")
			return
		await _next_frame(dry)
		var now: int = Time.get_ticks_usec()
		if not dry:
			if not DisplayServer.window_is_focused():
				_fail("native timing window lost focus")
				return
			if frame > 0: times.append(now - previous)
		previous = now
		var shown: Dictionary = renderer.snapshot()
		if shown.get("clip") != "idle" or shown.get("facing") != "front":
			_fail("expected Vaeloryx's front idle")
			return
	var output := FileAccess.open(args[1], FileAccess.WRITE)
	if output == null:
		_fail("could not write timings")
		return
	var backend := RenderingServer.get_current_rendering_method()
	output.store_string(JSON.stringify({"frame_usec": Array(times), "frames": SAMPLE_FRAMES,
		"renderer": backend, "adapter": RenderingServer.get_video_adapter_name(), "godot": Engine.get_version_info()}))
	output.close()
	# Take the contract still once all timed work is complete.
	if not dry:
		DirAccess.make_dir_recursive_absolute(READBACK.get_base_dir())
		var image: Image = root.get_texture().get_image()
		if image == null or image.get_size() != SIZE or image.save_png(READBACK) != OK:
			_fail("could not save the depth-4 idle still")
			return
		print(ProjectSettings.globalize_path(READBACK))
	print("FEL37 ENCOUNTER %s frames=%d" % ["DRY" if dry else "NATIVE", SAMPLE_FRAMES])
	quit()

static func load_encounter(host: Viewport, fixture: String, reduced: bool, dry: bool,
		boss_id: String = "vaeloryx", depth: int = 4) -> Control:
	Progression.set_run_storage_path(fixture.path_join("current_run.save"))
	Progression.set_storage_path(fixture.path_join("progression.json"))
	var run: Dictionary = Progression.load_saved_run()
	var profile: Dictionary = Progression.load_data()
	var dragon: Dictionary = run.get("dragon_inspection", {})
	if dragon.get("id") != boss_id or dragon.get("case") != "encounter" or int(dragon.get("depth", -1)) != depth:
		return null
	Progression.set_run_storage_path("user://fel37-capture.save")
	Progression.set_storage_path("user://fel37-capture-profile.json")
	for prompt: String in Tutorial.prompt_ids():
		profile = Tutorial.resolve_progression(profile, prompt)
	run["progression"] = profile
	if not Progression.save_data(profile) or not Progression.save_run_state(run): return null
	var preferences: Dictionary = Settings.default_settings()
	preferences["ui_scale"] = 1.0
	preferences["display_mode"] = Settings.DISPLAY_WINDOWED
	preferences["combat_speed"] = Settings.COMBAT_NORMAL
	preferences["reduced_motion"] = reduced
	if not Settings.save_settings(preferences): return null
	host.set_meta("labyrinth_resume_saved_run", true)
	var scene: Control = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	if dry:
		scene.get("_combat_pacing").free()
		var pacing := preload("res://tools/fx15/native_capture.gd").FixedPacing.new()
		scene.set("_combat_pacing", pacing)
		pacing.install(scene)
	host.add_child(scene)
	scene.call("_close_dialogue")
	return scene

static func ready(scene: Control, board: Control, boss_id: String = "vaeloryx") -> bool:
	return scene.initial_presentation_is_ready() and not bool(scene.get("_animation_lock")) and not _dragon(board, boss_id).is_empty()

static func _dragon(board: Control, boss_id: String = "vaeloryx") -> Dictionary:
	for actor: Dictionary in board._visible_units():
		if actor["type"] == boss_id and actor["role"] == "enemy": return actor
	return {}

static func _face_front(board: Control) -> Node:
	var actor: Dictionary = _dragon(board)
	if actor.is_empty(): return null
	var renderer: Node = board.unit_cutout_renderer(actor)
	if not is_instance_valid(renderer): return null
	renderer.facing = "front"
	renderer.mirrored = false
	renderer._apply_pose()
	return renderer

func _next_frame(dry: bool) -> void:
	if dry:
		await process_frame
		RenderingServer.frame_pre_draw.emit()
		RenderingServer.frame_post_draw.emit()
	else:
		await RenderingServer.frame_post_draw

func _fail(reason: String) -> void:
	push_error("FEL37 " + reason)
	quit(1)
