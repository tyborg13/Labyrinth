extends "res://tools/fel86/board_probe.gd"
## Compare submitted floor primitives in the same census fixtures at both
## revisions. Headless counts renderer inputs, before any GPU batching.

const BOARD_BASE := "a95c183a6"
const CRAGHIDE_FILE := "06_craghide_telegraph.json"
const MEDALLION_COMMANDS := 4 # A disc, two arcs, and its icon.

func _run() -> void:
	Runtime.apply_from_environment()
	_headless = DisplayServer.get_name() == "headless"
	if _headless: process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	root.size = WINDOW
	var settings: Dictionary = Settings.default_settings()
	settings["ui_scale"] = 1.0
	Settings.apply_settings(settings, root, false)
	root.content_scale_size = WINDOW
	root.content_scale_factor = 1.0
	_board = Board.new()
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_board)
	_engine = Combat.new()
	var current: bool = "_threat_floor" in _board
	for file: String in Ref.FILES:
		var data: Dictionary = Ref.read(file)
		var state: Dictionary = _state(data)
		var shown: Dictionary = _census_presentation(file, data, state)
		_board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, shown)
		for frame: int in SETTLE_FRAMES: await process_frame
		var commands: int = _old_floor_commands()
		if current:
			for slot: Node2D in _board._threat_floor.slots.values():
				commands += slot.get_child_count()
		print("FEL89B CENSUS revision=%s board=%s floor_commands=%d" %
			["fel-89b" if current else BOARD_BASE, file, commands])
		if not _headless:
			await RenderingServer.frame_post_draw
			print("FEL89B NATIVE board=%s whole_frame_draw_calls=%d" %
				[file, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
			_capture(file.get_basename())
	print("FEL89B THREAT FLOOR CENSUS: %d boards" % Ref.FILES.size())
	quit(int(_failures != 0))

func _output_dir() -> String:
	var output: String = OS.get_environment("FEL89_CENSUS_OUTPUT")
	return "user://probes/fel89-census" if output.is_empty() else output

# The posted Craghide turn is pre-beat. Its real state carries locked marks
# but there is no Pass beat receipt. Other fixtures replay the reference rows.
func _census_presentation(file: String, data: Dictionary, state: Dictionary) -> Dictionary:
	var shown: Dictionary = _presentation(data, state)
	if file == CRAGHIDE_FILE:
		for row: Dictionary in Ref.rows(data):
			if row["key"] == Threats.RULE_KEY: state["battlefield_rule"]["marks"] = row["tiles"]
		shown[Threats.REST_KEY].erase(PassRed.BATTLEFIELD_BEAT_FIRED)
		shown[PassRed.FLOOR_KEY] = shown[PassRed.FLOOR_KEY].filter(func(row: Dictionary) -> bool: return row["key"] != Threats.RULE_KEY)
	return shown

func _old_floor_commands() -> int:
	var count: int = 0
	var old_colors: Array[Color]
	old_colors.assign([Palette.DANGER, Palette.DANGER_BRIGHT, Palette.PREVIEW_INK, Palette.BATTLEFIELD_RULE])
	var layers: Array[Control]
	layers.append(_board._overlay_render_layer)
	layers.append_array(_board._scene_render_layers_by_tile.values())
	for layer: Control in layers:
		var canvases: Array[Control]
		canvases.append(layer)
		canvases.append_array(layer._layer_slices.canvases)
		for canvas: Control in canvases:
			for operation: Array in canvas._render_slice_ops:
				match operation[0]:
					"_draw_rule_threat_medallion": count += MEDALLION_COMMANDS
					"_draw_slice_threat_fill": count += 1
					"draw_colored_polygon":
						if old_colors.has(Color(operation[1][1], 1.0)): count += 1
	return count
