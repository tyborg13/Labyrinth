extends "res://tools/fx18/native_capture.gd"
## Production boss fixture and resolver from FX-18, recorded at 30 samples/s
## over the existing 60 Hz presentation clock.

const FxLayer = preload("res://scripts/dragon_body_fx/layer.gd")
const ApprovedFx = preload("res://tools/dfx02/approved_fx.gd")
const RecordingFps: int = 30
const IdleSeconds: int = 4
const IdleFrames: int = RecordingFps * IdleSeconds
const StripStride: int = 3
const StripColumns: int = 8
const StripTile := Vector2i(216, 216)
const CropFrame: int = IdleFrames / 2
const CropMargin: int = 72
const ReducedFrames: int = 12
const ProofSeed: int = 20261127
const CaseForDragon: Dictionary = {
	"vyraketh": "cinder_breath",
	"zekarion": "storm_lash",
	"iskaldra": "whiteout_lance",
}

var _dragon_id: String
var _actor_key: String
var _clip: FileAccess
var _thumbs: Array[Image]
var _recorded: int
var _run_path: String

func _take() -> void:
	_dragon_id = _arg("--dragon")
	_run_path = _arg("--out")
	_plan = OS.get_cmdline_user_args().has("--dry-run")
	if not CaseForDragon.has(_dragon_id) or _run_path.is_empty():
		_fail("Supply --dragon and a case output directory.")
		return
	ApprovedFx.include_held(PackedStringArray([_dragon_id]))
	if OS.get_environment("LABYRINTH_CEL_LOOK") != "all":
		_fail("DFX-02 capture requires LABYRINTH_CEL_LOOK=all.")
		return
	if _plan:
		_install_plan_clock()
	elif DisplayServer.get_name() == "headless" or Engine.get_write_movie_path().is_empty() or Clock._read_movie_fps() != FPS:
		_fail("Use native.sh for the fixed-rate native renderer.")
		return
	_case = CaseForDragon[_dragon_id]
	_output = _run_path
	if DirAccess.make_dir_recursive_absolute(_output) != OK:
		_fail("Could not create output directory.")
		return
	if not await _enter_fight(false): return
	var stats: Dictionary = await _record_fight()
	if _failed: return
	await _leave_fight()
	if not await _enter_fight(true): return
	if not await _record_reduced(): return
	await _leave_fight()
	var path: String = _output.path_join("take.json")
	var report := FileAccess.open(path, FileAccess.WRITE)
	if report == null:
		_fail("Could not write " + path)
		return
	report.store_string(JSON.stringify(stats, "\t"))
	report.close()
	print(path)
	print("DFX-02 %s %s: PASS %s" % ["DRY RUN" if _plan else "NATIVE", _dragon_id, JSON.stringify(stats)])
	quit()

func _enter_fight(reduced: bool) -> bool:
	_reduced = reduced
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["combat_speed"] = Settings.COMBAT_NORMAL
	settings["reduced_motion"] = reduced
	Settings.save_settings(settings)
	var profile: Dictionary = Tutorial.dismiss_tutorial(ProgressionStore.default_data())
	for prompt: String in Tutorial.prompt_ids():
		profile = Tutorial.resolve_progression(profile, prompt)
	_dragon_fixture = Cases.fixture(_case, _run_engine, _combat_engine, profile, DEFAULT_SEED, "")
	if _dragon_fixture.is_empty():
		_fail("The FX-18 boss fixture did not resolve " + _case)
		return false
	_actor_key = _dragon_fixture["step"]["actor_key"]
	_steps.clear()
	_steps.append(_dragon_fixture["step"])
	_complete = false
	if not await _start_take(_dragon_fixture):
		_fail("Could not start a 1920x1080 boss fight at 100% UI scale.")
		return false
	for i: int in READY_FRAMES:
		var renderer: Node = _renderer()
		if renderer != null and renderer.body_fx != null and renderer.body_fx.bind_when_ready():
			renderer.body_fx.rng.seed = ProofSeed
			renderer.body_fx.reset_particles()
			return true
		await _presented_frame()
	_fail("The boss or its live FX canvas did not become ready.")
	return false

func _leave_fight() -> void:
	_viewport.queue_free()
	await process_frame

func _record_fight() -> Dictionary:
	if not _plan:
		_clip = FileAccess.open(_output.path_join("frames.rgb"), FileAccess.WRITE)
		if _clip == null:
			_fail("Could not open the RGB recording.")
			return {}
	var fx: FxLayer = _renderer().body_fx
	var facing_before: Dictionary = _renderer().snapshot()
	var hero: Vector2i = _run._combat_state["player"]["pos"]
	var boss: Dictionary = _dragon_fixture["actor"]
	var direction: Vector2i = hero * 2 - ((boss["pos"] as Vector2i) * 2 + (boss["footprint"] as Vector2i) - Vector2i.ONE)
	var expected: Dictionary = _renderer().direction_for_delta(direction)
	if facing_before["clip"] != "idle" or facing_before["facing"] != expected["facing"] or facing_before["mirrored"] != expected["mirrored"]:
		_fail("The dragon did not face the hero during idle.")
		return {}
	var seen_particles: bool = false
	for frame: int in IdleFrames:
		await _record_interval()
		seen_particles = seen_particles or not fx._cells.is_empty()
		if not _save_sample(frame == 0, frame == CropFrame, "idle.png"): return {}
	if not seen_particles:
		_fail("The four-second idle did not exercise the FX layer.")
		return {}
	_drive_take()
	var attack_frames: int = 0
	var contact_frame: int = -1
	while not _complete and attack_frames < TAKE_LIMIT:
		await _record_interval()
		attack_frames += 1
		var shown: Dictionary = _run.board_view.presentation
		var contact: bool = contact_frame < 0 and _matches_step(shown.get("effect", {})) and float(shown.get("effect_progress", 0.0)) >= Dragon.CONTACT
		if contact: contact_frame = _recorded
		if not _save_sample(contact, false, "attack.png"): return {}
	if _clip != null:
		_clip.close()
		_clip = null
	if not _complete or contact_frame < 0:
		_fail("No complete live attack was recorded.")
		return {}
	if not _plan and not _save_strip(): return {}
	return {"dragon": _dragon_id, "case": _case, "fps": RecordingFps, "idle_frames": IdleFrames,
		"attack_frames": attack_frames, "contact_frame": contact_frame, "frame_count": _recorded, "strip_stride": StripStride,
		"facing": expected, "size": [CanvasSize.x, CanvasSize.y], "ui_scale": 1.0}

func _record_reduced() -> bool:
	for frame: int in ReducedFrames: await _presented_frame()
	var renderer: Node = _renderer()
	var fx: FxLayer = renderer.body_fx
	var expected: float = fx._glow_level(0.0)
	if not renderer.reduced_motion or not is_equal_approx(fx.level, expected) or not fx._cells.is_empty():
		_fail("The reduced-motion fight did not hold its steady glow.")
		return false
	if _plan: return true
	var image: Image = _view_image()
	return image != null and _save(image, "reduced-motion.png")

func _record_interval() -> void:
	@warning_ignore("integer_division")
	for frame: int in FPS / RecordingFps: await _presented_frame()

func _presented_frame() -> void:
	if _plan:
		await _plan_frame.presented
	else:
		await process_frame
		await RenderingServer.frame_post_draw

func _renderer() -> Node:
	var board: Control = _run.board_view
	for unit: Dictionary in board._visible_units():
		if unit.get("key") == _actor_key:
			return board.unit_cutout_renderer(unit)
	return null

func _view_image() -> Image:
	var image: Image = _viewport.get_texture().get_image()
	if image == null or image.get_size() != CanvasSize:
		_fail("Expected a 1920x1080 framebuffer.")
		return null
	image.convert(Image.FORMAT_RGB8)
	return image

func _save_sample(still: bool, closeup: bool, name: String) -> bool:
	var frame: int = _recorded
	_recorded += 1
	if _plan: return true
	var image: Image = _view_image()
	if image == null: return false
	_clip.store_buffer(image.get_data())
	if still and not _save(image, name): return false
	if closeup or frame % StripStride == 0:
		var crop: Image = _dragon_crop(image)
		if crop == null: return false
		if closeup:
			var doubled: Image = crop.duplicate()
			doubled.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_NEAREST)
			if not _save(doubled, "dragon-2x.png"): return false
		if frame % StripStride == 0:
			crop.resize(StripTile.x, StripTile.y, Image.INTERPOLATE_NEAREST)
			_thumbs.append(crop)
	return true

func _dragon_crop(image: Image) -> Image:
	var board: Control = _run.board_view
	var unit: Dictionary
	for actor: Dictionary in board._visible_units():
		if actor.get("key") == _actor_key:
			unit = actor
			break
	if unit.is_empty():
		_fail("The captured actor left the board.")
		return null
	var rect: Rect2 = board._unit_draw_rect(unit)
	var frame: Rect2 = board.get_global_transform_with_canvas() * rect.grow(CropMargin)
	return image.get_region(Rect2i(frame).intersection(Rect2i(Vector2i.ZERO, CanvasSize)))

func _save_strip() -> bool:
	var rows: int = ceili(float(_thumbs.size()) / StripColumns)
	var strip := Image.create_empty(StripTile.x * StripColumns, StripTile.y * rows, false, Image.FORMAT_RGB8)
	for i: int in _thumbs.size():
		@warning_ignore("integer_division")
		var position := Vector2i(i % StripColumns, i / StripColumns) * StripTile
		strip.blit_rect(_thumbs[i], Rect2i(Vector2i.ZERO, StripTile), position)
	return _save(strip, "strip.png")

