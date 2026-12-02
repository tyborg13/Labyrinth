extends "res://tools/fel71/check.gd"

const CaptureClock = preload("res://scripts/presentation_clock.gd")
const CLIP_LEAD_SECONDS: float = 1.0
const CLIP_TAIL_SECONDS: float = 0.8
const CROP_SIZE := Vector2i(480, 384)
const CROP_FOOT_OFFSET := Vector2i(240, 270)

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var output_index: int = args.find("--capture-output")
	if output_index < 0 or output_index + 1 >= args.size() or DisplayServer.get_name() == "headless":
		push_error("Fire capture needs a native renderer and --capture-output")
		quit(1)
		return
	var output: String = args[output_index + 1]
	var gear: Dictionary = {}
	var gear_index: int = args.find("--gear")
	if gear_index >= 0:
		for item: String in args[gear_index + 1].split(",", false):
			var pair: PackedStringArray = item.split("=", false, 1)
			gear[pair[0]] = pair[1]
	var instance: Node = load("res://scenes/run_scene.tscn").instantiate()
	root.add_child(instance)
	current_scene = instance
	await process_frame
	var fixture: Dictionary = Cases.build("fire_entry")
	Cases.install(instance, fixture, false, gear)
	DisplayServer.window_set_size(SIZE)
	await create_timer(CLIP_LEAD_SECONDS).timeout
	var board: Control = instance.get("board_view")
	var center: Vector2 = board.get_global_transform() * board.call("world_position_for_tile", fixture["target"])
	var top_left := Vector2i(center) - CROP_FOOT_OFFSET
	top_left = top_left.clamp(Vector2i.ZERO, SIZE - CROP_SIZE)
	print("FEL71 FIRE CROP=%d:%d:%d:%d" % [CROP_SIZE.x, CROP_SIZE.y, top_left.x, top_left.y])
	print("FEL71 FIRE GEAR=", (board.call("protagonist_animation_snapshot") as Dictionary).get("gear", ""))
	print("FEL71 FIRE START_FRAME=%d" % Engine.get_frames_drawn())
	await create_timer(CLIP_LEAD_SECONDS).timeout
	Cases.start(instance, fixture)
	var recap: Control = instance.get("_run_end_recap")
	var deadline_usec: int = CaptureClock.ticks_usec(false) + roundi(CASE_TIMEOUT_SECONDS * 1000000.0)
	var captured_impact: bool = false
	var captured_fall: bool = false
	while not recap.visible and CaptureClock.ticks_usec(false) < deadline_usec:
		await RenderingServer.frame_post_draw
		var state: Dictionary = board.get("combat_state")
		var shown: Dictionary = board.call("protagonist_animation_snapshot")
		if not captured_impact and int(state.get("player", {}).get("hp", 1)) == 0 and shown.get("clip") == "death":
			captured_impact = _save(output.path_join("fire_impact.png"))
		if not captured_fall and shown.get("clip") == "death" and is_equal_approx(float(shown["phase"]), 1.0):
			captured_fall = _save(output.path_join("fire_fallen.png"))
	if not captured_impact or not captured_fall or not recap.visible:
		push_error("Fire capture did not reach impact, the fallen pose and the recap")
		quit(1)
		return
	await create_timer(CLIP_TAIL_SECONDS).timeout
	await RenderingServer.frame_post_draw
	var saved_recap: bool = _save(output.path_join("fire_recap.png"))
	print("FEL71 FIRE END_FRAME=%d" % Engine.get_frames_drawn())
	await _release(instance)
	quit(0 if saved_recap else 1)

func _save(path: String) -> bool:
	var frame: Image = root.get_texture().get_image()
	if frame.get_size() != SIZE: frame.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	var saved: bool = frame.save_png(path) == OK
	if saved: print(path)
	return saved
