extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Case = preload("res://tools/fel36/board_case.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Progression = preload("res://scripts/progression_store.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const FullRaster = preload("res://tools/fel36/pose_dump.gd").FullRaster
const Assets = preload("res://scripts/asset_loader.gd")
const FPS := 60
const IDLE_FRAMES := 4 * FPS
const SETTLE_LIMIT := 10 * FPS
const OUTPUT := "user://probes/fel36"

var _dry: bool
var _surface: SubViewport
var _start_movie_frame: int
var _rows: Dictionary = {}
var _metrics_dir: String
var _raster := FullRaster.new()

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_start_movie_frame = Engine.get_frames_drawn()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dry = DisplayServer.get_name() == "headless"
	if args.size() != 3:
		_fail("expected mode, fixture or roster, and result path")
		return
	root.size = Case.SIZE
	root.content_scale_size = Case.SIZE
	root.content_scale_factor = 1.0
	var container := SubViewportContainer.new()
	container.size = Vector2(Case.SIZE)
	root.add_child(container)
	_surface = SubViewport.new()
	_surface.disable_3d = true
	_surface.size = Case.SIZE
	_surface.msaa_2d = root.msaa_2d
	_surface.render_target_update_mode = SubViewport.UPDATE_DISABLED if _dry else SubViewport.UPDATE_ALWAYS
	container.add_child(_surface)
	var ok: bool
	if args[0] == "gallery": ok = await _gallery(args[1])
	elif args[0] in ["rest", "idle"]: ok = await _encounter(args[0], args[1])
	elif args[0] == "walk-metrics" and _dry:
		_metrics_dir = args[2].get_base_dir().path_join("masks")
		if DirAccess.make_dir_recursive_absolute(_metrics_dir) == OK:
			_rows["walk_frames"] = []
			ok = await _encounter("idle", args[1])
	if not ok:
		_fail("take failed: " + args[0])
		return
	var file := FileAccess.open(args[2], FileAccess.WRITE)
	if file == null:
		_fail("could not write take metadata")
		return
	file.store_string(JSON.stringify(_rows, "\t"))
	file.close()
	print("FEL36 NATIVE %s %s takes=%d PASS" % ["DRY" if _dry else "RENDER", args[0], _rows.size()])
	quit()

func _gallery(path: String) -> bool:
	var roster: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not roster is Array or roster.is_empty(): return false
	var board: Control = Board.new()
	_surface.add_child(board)
	board.size = Case.SIZE
	for row: Dictionary in roster:
		var type: String = row["unit"]
		var view: String = row["view"]
		var key: String = type + "-" + view
		var unit: Dictionary = Case.submit(board, type, view)
		await _next_frame()
		await _next_frame()
		if not _capture(key, board, unit, view, true): return false
	return true

func _encounter(mode: String, fixture: String) -> bool:
	Progression.set_run_storage_path(fixture.path_join("current_run.save"))
	Progression.set_storage_path(fixture.path_join("progression.json"))
	var run: Dictionary = Progression.load_saved_run()
	var profile: Dictionary = Progression.load_data()
	var info: Dictionary = run.get("dragon_inspection", {})
	if info.get("id") != "vaeloryx" or info.get("case") != "encounter" or int(info.get("depth", -1)) != 4:
		return false
	Progression.set_run_storage_path("user://fel36-capture.save")
	Progression.set_storage_path("user://fel36-capture-profile.json")
	for prompt: String in Tutorial.prompt_ids():
		profile = Tutorial.resolve_progression(profile, prompt)
	run["progression"] = profile
	if not Progression.save_data(profile) or not Progression.save_run_state(run): return false
	var preferences: Dictionary = Settings.default_settings()
	preferences["ui_scale"] = 1.0
	preferences["display_mode"] = Settings.DISPLAY_WINDOWED
	preferences["combat_speed"] = Settings.COMBAT_NORMAL
	preferences["reduced_motion"] = mode == "rest"
	Settings.save_settings(preferences)
	root.set_meta("labyrinth_resume_saved_run", true)
	var scene: Control = (load("res://scenes/run_scene.tscn") as PackedScene).instantiate()
	if _dry:
		scene.get("_combat_pacing").free()
		var pacing := preload("res://tools/fx15/native_capture.gd").FixedPacing.new()
		scene.set("_combat_pacing", pacing)
		pacing.install(scene)
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	_surface.add_child(scene)
	scene.call("_close_dialogue")
	var board: Control = scene.get("board_view")
	var found: bool = false
	for index: int in SETTLE_LIMIT:
		await _next_frame()
		if scene.initial_presentation_is_ready() and not bool(scene.get("_animation_lock")) and not _dragon(board).is_empty():
			found = true
			break
	if not found: return false
	var frames: int = IDLE_FRAMES if mode == "idle" else 1
	var frame_usec := PackedInt64Array()
	var previous_draw: int = 0
	for index: int in frames:
		var actor: Dictionary = _dragon(board)
		if actor.is_empty(): return false
		var renderer: Node = board.unit_cutout_renderer(actor)
		if not is_instance_valid(renderer): return false
		# Keep the authentic encounter intact and present the requested front
		# angle directly on its production renderer.
		renderer.facing = "front"
		renderer.mirrored = false
		renderer._apply_pose()
		await _next_frame()
		var drawn: int = Time.get_ticks_usec()
		if not _dry and index > 0: frame_usec.append(drawn - previous_draw)
		var shown: Dictionary = renderer.snapshot()
		if shown.get("clip") != mode or shown.get("facing") != "front": return false
		var should_save: bool = index == 0
		if not _capture("vaeloryx-" + mode, board, _dragon(board), "front", should_save): return false
		if should_save:
			_rows["vaeloryx-" + mode]["first"] = maxi(0, Engine.get_frames_drawn() - _start_movie_frame - 1)
			_rows["vaeloryx-" + mode]["frames"] = frames
		# Exclude the first still's readback and PNG write from the idle timings.
		previous_draw = Time.get_ticks_usec() if should_save else drawn
		if not _metrics_dir.is_empty() and not _save_walk_inputs(board, index): return false
	if not _dry and mode == "idle":
		_rows["vaeloryx-idle"]["frame_usec"] = Array(frame_usec)
	return true

func _save_walk_inputs(board: Control, frame: int) -> bool:
	var overlay: Node = board.get("_occlusion_silhouettes")
	var draws: Array[Dictionary]
	for actor: Dictionary in board._visible_units():
		var key: String = actor["key"]
		var renderer: Node = board.unit_cutout_renderer(actor)
		var images: Dictionary = {}
		for entries: Dictionary in [overlay.team.entries, overlay.entries]:
			var sprite: Sprite2D = entries.get(key, {}).get("sprite")
			if not is_instance_valid(sprite) or not sprite.is_visible_in_tree() or sprite.self_modulate.a <= 0.0: continue
			var texture: Texture2D = sprite.texture
			if texture == null: return false
			if not images.has(texture):
				var name: String = "%04d-%s-%d.png" % [frame, key, images.size()]
				var image: Image
				if texture is ViewportTexture and is_instance_valid(renderer):
					image = _raster.paint(renderer.viewport, renderer.rigs[renderer.facing])
				else:
					image = Assets.texture_source_image(texture)
				if image == null or image.save_png(_metrics_dir.path_join(name)) != OK: return false
				images[texture] = name
			var transform: Transform2D = sprite.get_global_transform_with_canvas()
			var rect: Rect2 = transform * sprite.get_rect()
			var radius: Vector2 = (sprite.material as ShaderMaterial).get_shader_parameter("radius_source")
			draws.append({"image": images[texture], "unit": actor["type"],
				"view": renderer.facing if is_instance_valid(renderer) else "front",
				"rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y,
					radius.x * transform.x.length(), radius.y * transform.y.length()]})
	if not draws.any(func(row: Dictionary) -> bool: return row["unit"] == "vaeloryx"): return false
	_rows["walk_frames"].append(draws)
	return true

func _dragon(board: Control) -> Dictionary:
	for actor: Dictionary in board._visible_units():
		if actor["type"] == "vaeloryx" and actor["role"] == "enemy": return actor
	return {}

func _capture(key: String, board: Control, actor: Dictionary, view: String, save: bool) -> bool:
	if actor.is_empty(): return false
	var renderer: Node = board.unit_cutout_renderer(actor)
	if is_instance_valid(renderer) and renderer.facing != view: return false
	var overlay: Node = board.get("_occlusion_silhouettes")
	var sprite: Sprite2D = overlay.team.entries.get(actor["key"], {}).get("sprite")
	if not is_instance_valid(sprite) or not sprite.is_visible_in_tree() or sprite.texture == null:
		print("FEL36 NATIVE missing visible body rim for " + key)
		return false
	var rect: Rect2 = board._unit_draw_rect(actor)
	var transform: Transform2D = board.get_global_transform_with_canvas()
	rect = (transform * rect).intersection(Rect2(Vector2.ZERO, Vector2(Case.SIZE)))
	if not rect.has_area(): return false
	if not save: return true
	_rows[key] = {"unit": actor["type"], "view": view,
		"bounds": [rect.position.x, rect.position.y, rect.size.x, rect.size.y]}
	if not _dry:
		var image: Image = _surface.get_texture().get_image()
		if image == null or image.get_size() != Case.SIZE: return false
		DirAccess.make_dir_recursive_absolute(OUTPUT)
		if image.save_png(OUTPUT.path_join("fel36-" + key + ".png")) != OK: return false
	return true

func _next_frame() -> void:
	await process_frame
	if not _dry: await RenderingServer.frame_post_draw

func _fail(reason: String) -> void:
	push_error("FEL36 NATIVE " + reason)
	quit(1)
