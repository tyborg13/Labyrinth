extends RefCounted
## Samples the displayed prompt after draw. Disk writes happen after the strip
## so capture I/O cannot skip motion frames.

const PromptPanel = preload("res://scripts/equip_prompt_panel.gd")
const OPEN_MSEC: Array = [0, 50, 100, 150, 200, 300, 400, 500]
const HANDOFF_CLOSE_MSEC: Array = [0, 50, 100, 150]
const HANDOFF_OPEN_MSEC: Array = [0, 50, 100, 200, 300, 400, 500]
const THUMB := Vector2i(480, 270)
const CLOCK_ROUNDING_MSEC: float = 0.002

var owner: SceneTree
var native: bool
var output: String
var _previous_id: int
var _stages: Array[Dictionary]
var _shots: Array[Image]
var _paths: PackedStringArray
var _stage: int = 0
var _index: int = 0
var _name: String
var _track_reward: bool
var _fps: int
var _movie_frame: int = -1
var _last_reward_frame: int = -1
var _handoff_frame: int = -1
var _input_live_frame: int = -1
var _panel_rect: Rect2i
var _hud_rect: Rect2i

func _init(session: SceneTree, rendered: bool, folder: String) -> void:
	owner = session
	native = rendered
	output = folder

func watch_open(track_reward: bool, fps: int) -> void:
	_name = "open"
	_track_reward = track_reward
	_fps = fps
	_stages.append({"label": "open", "times": OPEN_MSEC})
	RenderingServer.frame_post_draw.connect(_after_draw)

func watch_handoff(previous: Control) -> void:
	_name = "handoff"
	_previous_id = previous.get_instance_id()
	_stages.append({"label": "handoff_close", "times": HANDOFF_CLOSE_MSEC})
	_stages.append({"label": "handoff_open", "times": HANDOFF_OPEN_MSEC})
	RenderingServer.frame_post_draw.connect(_after_draw)

func done() -> bool:
	return not _stages.is_empty() and _stage >= _stages.size()

func stop() -> void:
	if RenderingServer.frame_post_draw.is_connected(_after_draw):
		RenderingServer.frame_post_draw.disconnect(_after_draw)

func _after_draw() -> void:
	# Movie Maker writes one frame after each draw. Start listening before the
	# first iteration so these ordinals are zero-based AVI frame indices.
	_movie_frame += 1
	if done() or not is_instance_valid(owner.scene): return
	var prompt: Control = owner.prompt()
	if _track_reward: _measure_reward_handoff(prompt)
	if prompt == null: return
	var is_previous: bool = prompt.get_instance_id() == _previous_id
	var is_close: bool = _stages[_stage]["label"] == "handoff_close"
	if is_close:
		if not is_previous or prompt.phase != PromptPanel.Phase.CLOSING: return
	elif is_previous or prompt.phase == PromptPanel.Phase.CLOSING:
		return
	var elapsed_msec: float = prompt.seconds_since_motion_start() * 1000.0
	var targets: Array = _stages[_stage]["times"]
	while _index < targets.size() and elapsed_msec + CLOCK_ROUNDING_MSEC >= targets[_index]:
		var target: int = int(targets[_index])
		if native:
			_shots.append(owner.root.get_texture().get_image())
			_paths.append("%s_%03d.png" % [_stages[_stage]["label"], target])
			print("FIM03 FRAME %s target_ms=%d actual_ms=%.3f" % [_stages[_stage]["label"], target, elapsed_msec])
		_index += 1
	if _index == targets.size():
		_stage += 1
		_index = 0
	if done(): stop()

func _measure_reward_handoff(prompt: Control) -> void:
	if prompt == null:
		if owner.scene._relic_choice_backdrop.is_visible_in_tree():
			_last_reward_frame = _movie_frame
			var hud: Control = owner.scene.top_bar
			_hud_rect = Rect2i(hud.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, hud.size))
	elif prompt.get_meta("dim_source") == "reward":
		if _handoff_frame < 0: _handoff_frame = _movie_frame
		if _input_live_frame < 0 and prompt.input_live():
			_input_live_frame = _movie_frame
			_panel_rect = Rect2i(prompt.frame.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, prompt.frame.size))

func write() -> bool:
	if _track_reward and not _write_reward_bounds():
		return false
	if not native: return done()
	var strip: Image = Image.create_empty(THUMB.x * _shots.size(), THUMB.y, false, Image.FORMAT_RGB8)
	for index: int in range(_shots.size()):
		var shot: Image = _shots[index]
		var path: String = output.path_join(_paths[index])
		if not owner.check(shot != null and shot.save_png(path) == OK, "save motion frame " + path):
			return false
		print(path)
		shot.resize(THUMB.x, THUMB.y, Image.INTERPOLATE_LANCZOS)
		shot.convert(Image.FORMAT_RGB8)
		strip.blit_rect(shot, Rect2i(Vector2i.ZERO, THUMB), Vector2i(index * THUMB.x, 0))
	var strip_path: String = output.path_join(_name + "_strip.png")
	if not owner.check(strip.save_png(strip_path) == OK, "save motion strip"):
		return false
	print(strip_path)
	return true

func _write_reward_bounds() -> bool:
	var valid: bool = _last_reward_frame >= 0 and _handoff_frame == _last_reward_frame + 1 \
		and _input_live_frame > _handoff_frame and _panel_rect.has_area() and _hud_rect.has_area()
	if not owner.check(valid, "a reward dim must hand over on the next recorded frame"):
		return false
	print("FIM03 HANDOFF FRAMES reward=%d prompt=%d input_live=%d" % [_last_reward_frame, _handoff_frame, _input_live_frame])
	if not native: return true
	var path: String = output.path_join("handoff_reward.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not owner.check(file != null, "write handoff frame indices"):
		return false
	var viewport: Vector2i = Vector2i(owner.root.get_visible_rect().size)
	file.store_string(JSON.stringify({
		"last_reward_frame": _last_reward_frame,
		"first_prompt_frame": _handoff_frame,
		"input_live_frame": _input_live_frame,
		"width": viewport.x, "height": viewport.y, "fps": _fps,
		"panel_rect": [_panel_rect.position.x, _panel_rect.position.y, _panel_rect.size.x, _panel_rect.size.y],
		"hud_rect": [_hud_rect.position.x, _hud_rect.position.y, _hud_rect.size.x, _hud_rect.size.y]
	}, "\t") + "\n")
	print(path)
	return true
