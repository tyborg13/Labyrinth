extends "res://spec/peer_benchmark/director_tools/real_fight_clip_probe.gd"

const Proof = preload("res://tools/fel58/marker_proof.gd")
const PASS_PRESSES: int = 3
const PLAYBACK_FPS: int = 60
const BETWEEN_PASSES_SECONDS: float = 0.8

var _proof := Proof.new()

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		Engine.max_fps = PLAYBACK_FPS
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	super._initialize()

func _sample_frames() -> void:
	for round_index: int in range(PASS_PRESSES + 1):
		if round_index > 0:
			await create_timer(BETWEEN_PASSES_SECONDS).timeout
			_capture_scene.call("_on_pass_turn_pressed")
			await process_frame
			var frames: int = 0
			var idle: int = 0
			while idle < CLIP_IDLE_FRAMES and frames < CLIP_SETTLE_LIMIT_FRAMES:
				await process_frame
				frames += 1
				if _capture_scene.get("_run_state").get("mode") == "defeat": break
				var state: Dictionary = _capture_scene.get("_combat_state")
				var at_rest: bool = _combat_engine.is_player_turn(state) and not bool(_capture_scene.get("_animation_lock")) and _actors_are_idle()
				idle = idle + 1 if at_rest else 0
			var settled_state: Dictionary = _capture_scene.get("_combat_state")
			if _capture_scene.get("_run_state").get("mode") == "defeat":
				print("FEL58 TERMINAL round=%d outcome=defeat" % round_index)
				_check(round_index == PASS_PRESSES, "The fixture should reach all three Pass presses")
				break
			_check(idle == CLIP_IDLE_FRAMES, "Round %d did not return to player rest: current_actor=%s lock=%s idle_actors=%s" % [round_index, settled_state.get("current_actor"), _capture_scene.get("_animation_lock"), _actors_are_idle()])
		var label: String = "wind-rest-%d" % round_index
		print("FEL58 REST fixture=wind round=%d" % round_index)
		_capture_board._effects_render_layer.queue_redraw()
		await process_frame
		var previous_markers: int = _proof.marker_count
		_proof.sample(_capture_board, label, round_index)
		if not _validate_only and _proof.marker_count > previous_markers:
			await RenderingServer.frame_post_draw
			_save_rest_frame(label)
		await _proof.check_cost(self, _capture_board, label)
	_check(_proof.marker_count > 0, "Wind fight produced no collision markers")
	if _proof.release:
		_check(_proof.release_hero_pair_seen, "Release should show both hero contacts above 25% at one rest")
	_proof.finish("wind")
	_capture_errors.append_array(_proof.failures)

func _save_rest_frame(label: String) -> void:
	var frame: Image = root.get_texture().get_image()
	if frame == null or frame.get_size() != FRAME_SIZE:
		_check(false, "%s needs a 1920x1080 renderer capture" % label)
		return
	var path: String = _capture_output.path_join(label + ".png")
	if FileAccess.file_exists(path):
		_check(false, "Refusing to overwrite evidence: " + path)
		return
	_check(frame.save_png(path) == OK, "Save " + path)
	print(ProjectSettings.globalize_path(path))
