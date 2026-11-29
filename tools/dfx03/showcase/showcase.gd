extends SceneTree
## Fixed-step lineup. Warm only the source cache before frame zero.
const Fronts = preload("res://tools/dfx03/showcase/fronts.json")
const Painting = preload("res://tools/dfx03/showcase/painting.gd")
const KeyReport = preload("res://tools/dfx03/showcase/key_report.gd")
const SCREEN := Vector2i(1920, 1080)
const FPS: int = 30
const SECONDS: int = 12
const CROP_SECOND: int = 6
const CROP_SCALE: int = 2
const SEED_BASE: int = 20261127
const BIND_TIMEOUT_MSEC: int = 10000
const BIND_POLL_MSEC: int = 1

var _config: Dictionary = Fronts.data
var _paintings: Dictionary
var _rects: Dictionary
var _out: String
var _dry: bool
var _drawn_frames: int
var _particle_frames: Dictionary
var _arc_levels: Array[float]

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dry = args.has("--dry-run")
	if args.is_empty() or not args[0].is_absolute_path() or _dry != (DisplayServer.get_name() == "headless"):
		_fail("Supply an absolute output directory and use --dry-run for headless.")
		return
	if not _dry and Engine.get_write_movie_path().is_empty():
		_fail("The native lineup requires the movie writer.")
		return
	_out = args[0]
	if not _build(): return
	var startup_frame: int = Engine.get_process_frames()
	for frame: int in FPS * SECONDS:
		if not _dry and frame > 0: await process_frame
		for dragon: String in _paintings:
			var painting: Painting = _paintings[dragon]
			painting.advance(0.0 if frame == 0 else 1.0 / FPS)
			if not _sample_particles(dragon, painting): return
		if not _check_arc_flash(): return
		if not _dry:
			await RenderingServer.frame_post_draw
			if frame == FPS * CROP_SECOND and not _save_crops(): return
		_drawn_frames += 1
	if _arc_levels[0] == _arc_levels[1]:
		_fail("Zekarion never changed its glow level during the arc witness.")
		return
	var arc_summary: String = "Zekarion arc glow %.6f..%.6f" % [_arc_levels[0], _arc_levels[1]]
	if not _dry: await process_frame
	for painting: Painting in _paintings.values():
		painting.fx.set_state(true, true)
		painting.advance(1.0 / FPS)
		if not _check_reduced(painting): return
	if not _dry:
		await RenderingServer.frame_post_draw
		var reduced: Image = _framebuffer()
		if reduced == null or not _save(reduced, _out.path_join("six_reduced.png")): return
	if not KeyReport.write(_out, _config, _paintings):
		_fail("Could not write the key report.")
		return
	if not _write_take(startup_frame): return
	print("DFX-03 SHOWCASE %s: PASS (%d idle frames at %d fps; %s; reduced particles=0)" %
		["DRY RUN" if _dry else "NATIVE", _drawn_frames, FPS, arc_summary])
	quit()

func _build() -> bool:
	if not _dry: root.mode = Window.MODE_WINDOWED
	root.size = SCREEN
	root.content_scale_size = SCREEN
	root.content_scale_factor = 1.0
	root.msaa_2d = Viewport.MSAA_DISABLED
	var background := ColorRect.new()
	background.color = Color(_config["background"])
	background.size = Vector2(SCREEN)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(background)
	var side: int = _config["cell"]
	var scale: int = _config["screen_px_per_art_px"]
	var layout: Dictionary = _config["grid"]
	var offset := Vector2i(layout["origin"][0], layout["origin"][1])
	var step := Vector2i(layout["step"][0], layout["step"][1])
	var columns: int = layout["columns"]
	var order: Array = _config["order"]
	for index: int in order.size():
		var dragon: String = order[index]
		@warning_ignore("integer_division")
		var position: Vector2i = offset + step * Vector2i(index % columns, index / columns)
		var rect := Rect2i(position, Vector2i.ONE * side)
		if not Rect2i(Vector2i.ZERO, SCREEN).encloses(rect): return _fail("Cell is outside the lineup: " + dragon)
		var painting := Painting.new()
		root.add_child(painting)
		var path: String = _out.path_join("cells/" + dragon + ".png")
		if not painting.setup(dragon, path, _config["dragons"][dragon], side, scale):
			return _fail("Could not build the single front part for " + dragon)
		_paintings[dragon] = painting
		_rects[dragon] = rect
		_particle_frames[dragon] = 0
	var deadline: int = Time.get_ticks_msec() + BIND_TIMEOUT_MSEC
	for index: int in order.size():
		var dragon: String = order[index]
		var painting: Painting = _paintings[dragon]
		while not painting.fx.bind_when_ready():
			if Time.get_ticks_msec() >= deadline: return _fail("Source bake timed out: " + dragon)
			OS.delay_msec(BIND_POLL_MSEC)
		var rect: Rect2i = _rects[dragon]
		if not painting.bind(rect.position, SEED_BASE + index): return _fail("Could not bind " + dragon)
	return true

func _sample_particles(dragon: String, painting: Painting) -> bool:
	var fx: Painting.Layer = painting.fx
	if not fx._board_cell.is_equal_approx(Vector2.ONE * float(_config["screen_px_per_art_px"])):
		return _fail("Unexpected particle pixel size: " + dragon)
	if fx._cells.is_empty(): return true
	_particle_frames[dragon] += 1
	var bounds := Rect2(Vector2.ZERO, Vector2(fx._viewport.size))
	for cell: Vector2i in fx._cells:
		if not bounds.encloses(Rect2(Vector2(cell) * fx._board_cell, fx._board_cell)):
			return _fail("Particle crossed the padded paint viewport for " + dragon)
	return true

func _check_arc_flash() -> bool:
	var painting: Painting = _paintings["zekarion"]
	var fx: Painting.Layer = painting.fx
	var glow: Dictionary = fx.definition_data["glow"]
	var flash: float = fx.systems[0].flash(fx.time)
	var expected: float = float(glow["amp"]) * lerpf(float(glow["floor"]), 1.0, flash)
	if not is_equal_approx(fx.level, expected): return _fail("Zekarion's glow broke sync with its own arc flash.")
	if _arc_levels.is_empty():
		_arc_levels.append(expected)
		_arc_levels.append(expected)
	_arc_levels[0] = minf(_arc_levels[0], expected)
	_arc_levels[1] = maxf(_arc_levels[1], expected)
	return true

func _check_reduced(painting: Painting) -> bool:
	var fx: Painting.Layer = painting.fx
	for system: Painting.Layer.ParticleSystem in fx.systems:
		if not system.alive.is_empty(): return _fail("The reduced lineup has live particles.")
	var glow: Dictionary = fx.definition_data.get("glow", {})
	var steady: float = 0.0
	if Painting.Layer.Source.shows_glow(glow):
		steady = float(glow["amp"]) * lerpf(float(glow["floor"]), 1.0, 0.5)
	return (fx._cells.is_empty() and not fx._had_cells and is_equal_approx(fx.level, steady)) or _fail("Reduced paint or glow mismatch.")

func _save_crops() -> bool:
	var image: Image = _framebuffer()
	if image == null: return false
	var dir: String = _out.path_join("six_2x")
	if DirAccess.make_dir_recursive_absolute(dir) != OK: return _fail("Could not create the crop directory.")
	for dragon: String in _rects:
		var crop: Image = image.get_region(_rects[dragon])
		crop.resize(crop.get_width() * CROP_SCALE, crop.get_height() * CROP_SCALE, Image.INTERPOLATE_NEAREST)
		if not _save(crop, dir.path_join(dragon + ".png")): return false
	return true

func _framebuffer() -> Image:
	var image: Image = root.get_texture().get_image()
	if image == null or image.get_size() != SCREEN or not is_equal_approx(root.content_scale_factor, 1.0):
		_fail("Expected a 1920x1080 framebuffer at 100% scale.")
		return null
	image.convert(Image.FORMAT_RGB8)
	return image

func _write_take(startup_frame: int) -> bool:
	var rects: Dictionary
	for dragon: String in _rects:
		var cell: Rect2i = _rects[dragon]
		rects[dragon] = [cell.position.x, cell.position.y, cell.size.x, cell.size.y]
	var path: String = _out.path_join("take.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: return _fail("Could not write the take report.")
	file.store_string(JSON.stringify({
		"size": [SCREEN.x, SCREEN.y], "ui_scale": root.content_scale_factor,
		"fps": FPS, "frames": _drawn_frames, "crop_frame": CROP_SECOND * FPS,
		"writer_start_frame": startup_frame, "particle_frames": _particle_frames,
		"arc_glow_range": _arc_levels, "rects": rects,
	}, "\t"))
	var status: Error = file.get_error()
	file.close()
	print(path)
	return status == OK or _fail("Could not finish writing the take report.")

func _save(image: Image, path: String) -> bool:
	if image.save_png(path) != OK: return _fail("Could not write " + path)
	print(path)
	return true

func _fail(message: String) -> bool:
	printerr("DFX-03 SHOWCASE FAIL: " + message)
	quit(1)
	return false
