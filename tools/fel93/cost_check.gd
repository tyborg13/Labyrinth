extends "res://tools/fel89/connector_cost_probe.gd"
## Use the same crowded board and animated-idle exercise as the baseline probe.

const BASE := Vector3i(9, 2666, 2336) # f000e040a commands, vertices, triangles
const MAX_TRIANGLE_RATIO := 1.05

func _run() -> void:
	Runtime.apply_from_environment()
	if DisplayServer.get_name() != "headless":
		_fail("FEL93 cost check expects headless Godot")
		return
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(REFERENCE))
	if not data is Dictionary:
		_fail("FEL93 cannot read the crowded fel-89 reference")
		return
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	Settings.apply_settings(settings, root, false)
	root.size = WINDOW
	root.content_scale_size = WINDOW
	root.content_scale_factor = 1.0
	var board: Control = Board.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(board)
	var state: Dictionary = _state(data)
	var shown: Dictionary = _presentation(data, state)
	shown["show_all_enemy_intents"] = true
	_submit(board, state, shown)
	await _settle()

	var cache: RefCounted = board._threat_connectors
	var total := Vector3i.ZERO
	for pass_counts: Vector3i in cache.air.submitted_geometry(): total += pass_counts
	var ratio: float = float(total.z) / BASE.z
	print("FEL93 CROWDED commands=%d vertices=%d triangles=%d triangle_delta=%+.2f%% baseline=%s" %
		[total.x, total.y, total.z, (ratio - 1.0) * 100.0, BASE])
	var same_commands: bool = total.x == BASE.x and _floor_layers(board).is_empty() and cache.parts_by_key.size() == 3
	var under_budget: bool = ratio <= MAX_TRIANGLE_RATIO
	var before: Dictionary = cache.draw_submissions.duplicate()
	var rebuilds: int = cache.rebuilds
	var isolated: Dictionary = shown.duplicate(false)
	isolated["show_all_enemy_intents"] = false
	isolated["isolated_enemy_actor_keys"] = ["enemy_1"]
	_submit(board, state, isolated)
	for frame: int in HOVER_BLOCK_FRAMES: await process_frame
	var reused: bool = cache.rebuilds == rebuilds and cache.draw_submissions == before
	print("FEL93 HOVER rebuilds=%d air_submissions=%d" % [cache.rebuilds - rebuilds, _submission_delta(cache, before, true)])
	if not await _animated_idle(board, state, shown): return
	var passed: bool = same_commands and under_budget and reused
	print("FEL93 COST %s same_commands=%s within_triangle_budget=%s hover_reused=%s" %
		["PASS" if passed else "FAIL", same_commands, under_budget, reused])
	quit(int(not passed))
