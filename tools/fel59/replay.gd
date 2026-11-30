extends "res://spec/peer_benchmark/director_tools/real_fight_clip_probe.gd"
## Play the director's fixture through Continue and production Pass handling.

const Trace = preload("res://tools/fel59/paint_trace.gd")
const Sources = preload("res://scripts/board_occlusion_sources.gd")
const FPS: int = 60
const ROUNDS: int = 3
const REST_FRAMES: int = 60
const ROUND_LEAD_SECONDS: float = 0.8
const CAPTURE_PHASES := {"start": 0.98, "mid": 0.55, "late": 0.20}
const REDUCED_HOLD_PROGRESS: float = 0.75
const TARGETS := {"tharokh": "stoneback_mite", "zekarion": "lightning_wisp"}
const TEST_PILLAR := Vector2i(4, 6)
const LAST_PROCESS_PRIORITY: int = 10000

class HeadlessDrawBoundary extends Node:
	func _process(_delta: float) -> void:
		_emit.call_deferred()

	func _emit() -> void:
		RenderingServer.frame_pre_draw.emit()
		RenderingServer.frame_post_draw.emit()

var _overlay: Node
var _first_frame: int
var _rows: Array[Dictionary]
var _saved: Dictionary = {}
var _reduced: bool = OS.get_environment("FEL59_REDUCED") == "1"
var _open: bool = OS.get_environment("FEL59_OPEN") == "1"
var _target: String

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		OS.set_environment("FEL59_FPS", str(FPS))
		if not Trace.install():
			_fail("FEL59 could not instrument presentation")
			return
		var boundary := HeadlessDrawBoundary.new()
		boundary.process_priority = LAST_PROCESS_PRIORITY
		root.add_child.call_deferred(boundary)
	super._initialize()

func _build_run_state(scenario: String, progression: Dictionary) -> Dictionary:
	var run: Dictionary = super._build_run_state(scenario, progression)
	if not _open or _failed: return run
	var battle: Dictionary = run["combat_state"]
	_check(battle["grid"][TEST_PILLAR.y][TEST_PILLAR.x] == "pillar", "Open fixture's pillar is missing")
	battle["grid"][TEST_PILLAR.y][TEST_PILLAR.x] = "stone"
	return run

func _sample_frames() -> void:
	_target = TARGETS.get(_options.get("biome", ""), "")
	_check(not _target.is_empty(), "Unknown fel-59 fixture")
	_check(root.size == FRAME_SIZE and root.content_scale_factor == 1.0, "Expected 1920x1080 at 100% UI scale")
	if _reduced:
		var settings: Dictionary = _capture_scene.get("_settings").duplicate()
		settings["reduced_motion"] = true
		_capture_scene.call("_on_settings_changed", settings)
	_overlay = _capture_board.get("_occlusion_silhouettes")
	await create_timer(ROUND_LEAD_SECONDS).timeout
	_first_frame = Engine.get_process_frames()
	for round_index: int in range(ROUNDS):
		await create_timer(ROUND_LEAD_SECONDS).timeout
		_capture_scene.call("_on_pass_turn_pressed")
		var idle: int = 0
		var frames: int = 0
		while idle < CLIP_IDLE_FRAMES and frames < CLIP_SETTLE_LIMIT_FRAMES:
			await RenderingServer.frame_post_draw
			await _sample(round_index)
			frames += 1
			idle = 0 if bool(_capture_scene.get("_animation_lock")) else idle + 1
		_check(idle == CLIP_IDLE_FRAMES, "Round failed to settle")
		print("FEL59 ROUND round=%d frames=%d" % [round_index + 1, frames])
	await create_timer(ROUND_LEAD_SECONDS).timeout
	var rest_start: int = Engine.get_process_frames()
	for frame: int in REST_FRAMES: await RenderingServer.frame_post_draw
	if _validate_only:
		var bars: Dictionary = {}
		var redraw_frames: Array[int]
		for frame: int in range(_first_frame, rest_start + REST_FRAMES):
			if Trace.bars.has(frame): bars[frame] = Trace.bars[frame]
			if Trace.redraws.has(frame): redraw_frames.append(frame)
		_manifest["fel59"] = {"samples": _rows, "bars": bars, "redraw_frames": redraw_frames,
			"rounds_start": _first_frame, "rest_start": rest_start, "rest_frames": REST_FRAMES,
			"reduced_motion": _reduced, "open": _open}
	else:
		for stage: String in (["start", "hold", "gone"] if _reduced else ["start", "mid", "late", "gone"]):
			_check(_saved.has(stage), "Missing death capture: " + stage)
		_manifest["fel59"] = {"captures": _saved, "type": _target, "reduced_motion": _reduced}

func _sample(round_index: int) -> void:
	var units: Dictionary = {}
	for unit: Dictionary in _capture_board.call("_visible_units"):
		var key: String = unit["key"]
		var entry: Dictionary = _overlay.entries.get(key, {})
		var rim: float = 0.0
		var registration: Array = []
		var sprite: Sprite2D = entry.get("sprite")
		if is_instance_valid(sprite) and sprite.visible and sprite.texture != null:
			rim = sprite.self_modulate.a
			registration = [str(sprite.position), str(sprite.scale), sprite.texture.get_instance_id()]
		var dying: bool = unit.get("death_animation", false)
		var death: float = Sources.death_alpha(_capture_board, unit) if dying else 1.0
		units[key] = {"type": unit["type"], "hp": unit["hp"], "max_hp": unit["max_hp"],
			"dying": dying, "death": death, "rim": rim, "registration": registration}
		if not _validate_only and unit["type"] == _target and dying:
			_capture_death(key, death, rim, float(unit.get("death_progress", 0.0)))
	if _validate_only:
		_rows.append({"frame": Engine.get_process_frames(), "round": round_index + 1,
			"hit_stop": Engine.time_scale == 0.0, "units": units})
	elif _saved.has("start") and not _saved.has("gone"):
		var key: String = _saved["start"]["key"]
		if not units.has(key): _capture_stage("gone", key, 0.0, 0.0)

func _capture_death(key: String, death: float, rim: float, progress: float) -> void:
	if not _saved.has("start") and death >= CAPTURE_PHASES["start"] and rim > 0.0:
		_capture_stage("start", key, death, rim)
	if not _saved.has("start"): return
	if death == 0.0:
		_check(rim == 0.0, "Rim still visible after body dissolve")
		_capture_stage("gone", key, death, rim)
	elif _reduced:
		if progress >= REDUCED_HOLD_PROGRESS:
			_check(rim == float(_saved["start"]["rim_alpha"]), "Reduced Motion rim faded before the body ended")
			_capture_stage("hold", key, death, rim)
	elif rim > 0.0:
		for stage: String in ["mid", "late"]:
			if death <= CAPTURE_PHASES[stage]: _capture_stage(stage, key, death, rim)

func _capture_stage(stage: String, key: String, death: float, rim: float) -> void:
	if _saved.has(stage): return
	var filename: String = _capture_label + "_" + stage + ".png"
	var path: String = _capture_output.path_join(filename)
	var frame: Image = root.get_texture().get_image()
	var valid: bool = not FileAccess.file_exists(path) and frame != null and frame.get_size() == FRAME_SIZE
	_check(valid and frame.save_png(path) == OK, "Cannot save 1920x1080 capture " + path)
	if valid:
		_saved[stage] = {"filename": filename, "key": key, "death_alpha": death, "rim_alpha": rim}
		print(ProjectSettings.globalize_path(path))
