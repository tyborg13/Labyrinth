extends "res://tools/dfx02/witness.gd"
## Store the exact per-frame cell maps in a canonical order for binary comparison.
const REGRESSION_TICKS: int = 240
const DRAGONS: Array[String] = ["vyraketh", "zekarion", "iskaldra"]
const ALL_DRAGONS: Array[String] = ["vyraketh", "zekarion", "iskaldra", "tharokh", "noctyrax", "vaeloryx"]
const DIRECTIONS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1 and (args.size() != 2 or args[1] != "--all"):
		push_error("Supply one absolute output path for the maps, optionally followed by --all.")
		quit(1)
		return
	await _capture_maps(args[0], ALL_DRAGONS if args.size() == 2 else DRAGONS)
	print("DFX-03 MAP CAPTURE: %s" % ("FAIL" if _failed else "PASS"))
	quit(int(_failed))

func _capture_maps(path: String, dragons: Array[String] = DRAGONS) -> void:
	ApprovedFx.include_held(PackedStringArray(dragons))
	var maps := FileAccess.open(path, FileAccess.WRITE)
	if maps == null:
		_check(false, "Could not open " + path)
		return
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = root.size
	for dragon: String in dragons:
		var board: Board = _board()
		_submit(board, _state(dragon), {})
		var renderer: Node = board.unit_cutout_renderer(_unit(dragon))
		if not _check(renderer != null and renderer.body_fx != null, dragon + " has an approved FX node"):
			board.free()
			break
		renderer.set_process(false)
		var fx: Fx = renderer.body_fx
		for frame: int in BIND_FRAME_LIMIT:
			if fx.bind_when_ready(): break
			await process_frame
		if not _check(not fx.frames.is_empty(), dragon + " source cache ready"):
			board.free()
			break
		for direction: Vector2i in DIRECTIONS:
			renderer.present({"clip": "walk", "direction": direction}, false)
			fx.rng.seed = SEED
			fx.reset_particles()
			var plotted: int = 0
			for frame: int in REGRESSION_TICKS:
				fx.on_board_frame(TICK)
				var positions: Array = fx._cells.keys()
				positions.sort()
				maps.store_32(positions.size())
				plotted += positions.size()
				for cell: Vector2i in positions:
					maps.store_32(cell.x)
					maps.store_32(cell.y)
					var color: Color = fx._cells[cell]
					maps.store_float(color.r)
					maps.store_float(color.g)
					maps.store_float(color.b)
					maps.store_float(color.a)
			_check(plotted > 0, "%s %s plotted FX" % [dragon, direction])
			print("DFX-03 MAP %s %s: %d frames, %d plotted cells" % [dragon, direction, REGRESSION_TICKS, plotted])
		board.free()
	var status: Error = maps.get_error()
	maps.close()
	_check(status == OK, "Write all regression maps")
	print(path)
