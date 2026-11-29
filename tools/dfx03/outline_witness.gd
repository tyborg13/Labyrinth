extends "res://tools/dfx03/regression.gd"
## The headless backend exposes rest-mask pixels and live texture bindings.
const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Paint = preload("res://tools/dfx03/paint_witness.gd")
const PILLAR_DRAGON: String = "iskaldra"
const OUT: String = "/private/tmp/labyrinth_codex/dfx-03/feedback-1"

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var path: String = args[0] if not args.is_empty() else OUT
	if not _check(DirAccess.make_dir_recursive_absolute(path) == OK, "Create outline witness directory"):
		quit(1)
		return
	var cells: String = path.path_join("feedback-1.cells")
	var baseline: String = args[1] if args.size() > 1 else path.path_join("round-0.cells")
	await _capture_maps(cells, ALL_DRAGONS)
	var original: PackedByteArray = FileAccess.get_file_as_bytes(baseline)
	if _check(not original.is_empty() and original == FileAccess.get_file_as_bytes(cells), "All six dragon maps match round zero"):
		print("DFX-03 PARTICLE MAPS: PASS (%d frames byte-identical)" % (ALL_DRAGONS.size() * DIRECTIONS.size() * REGRESSION_TICKS))
	for dragon: String in ALL_DRAGONS: await _check_alpha_sources(dragon)
	await _check_pillar()
	print("DFX-03 OUTLINE WITNESS: %s" % ("FAIL" if _failed else "PASS"))
	quit(int(_failed))

func _check_alpha_sources(dragon: String) -> void:
	var board: Board = _board()
	_submit(board, _state(dragon), {})
	var renderer: Node = board.unit_cutout_renderer(_unit(dragon))
	renderer.set_process(false)
	var fx: Fx = renderer.body_fx
	for frame: int in BIND_FRAME_LIMIT:
		if fx.bind_when_ready(): break
		await process_frame
	var unit: Dictionary = _actor(board)
	var tile: Vector2i = board._effective_unit_tile(unit)
	var entry: Dictionary = {"key": unit["key"], "kind": "unit", "data": unit, "tile": tile}
	var manager: Node = board._occlusion_silhouettes
	manager.team.sync()
	var rim: Sprite2D = manager.team.entries.get("enemy_1", {}).get("sprite")
	var xray := Sprite2D.new()
	xray.material = ShaderMaterial.new()
	xray.material.shader = preload("res://scripts/board_occlusion_silhouettes.gdshader")
	var xray_entry: Dictionary = {"sprite": xray, "source": entry}
	var rig_tex: Texture2D = renderer.texture()
	var isolated: bool = (fx._display.body == fx._viewport and fx._display.size == fx._viewport.size
		and fx._display.world_2d.get_canvas() != fx._viewport.world_2d.get_canvas())
	var valid: bool = rim != null and isolated and renderer.body_fx_display_texture(rig_tex) != rig_tex
	var rest_alpha: Dictionary
	var compared: int = 0
	var has_particles: bool = false
	fx.rng.seed = SEED
	fx.reset_particles()
	for direction: Vector2i in DIRECTIONS:
		renderer.present({"clip": "walk", "direction": direction}, false)
		var mask: Texture2D = Sources._unit_mask(board, unit)["mask_texture"]
		if not rest_alpha.has(mask): rest_alpha[mask] = _alpha_bytes(mask)
		@warning_ignore("integer_division")
		for frame: int in REGRESSION_TICKS / DIRECTIONS.size():
			fx.on_board_frame(TICK)
			has_particles = has_particles or not fx._cells.is_empty()
			var on: Dictionary = Sources.drawing(board, entry)
			RenderingServer.canvas_item_set_visible(fx._display.particles, false)
			var off: Dictionary = Sources.drawing(board, entry)
			var off_mask: Texture2D = Sources._unit_mask(board, unit)["mask_texture"]
			if not rest_alpha.has(off_mask): rest_alpha[off_mask] = _alpha_bytes(off_mask)
			RenderingServer.canvas_item_set_visible(fx._display.particles, true)
			manager.team._update("enemy_1")
			manager._update_pose(xray_entry)
			valid = (valid and on["texture"] == rig_tex and off["texture"] == rig_tex
				and rim.texture == rig_tex and xray.texture == rig_tex
				and not rest_alpha[mask].is_empty() and rest_alpha[mask] == rest_alpha[off_mask])
			compared += 1
	if _check(valid and has_particles and compared == REGRESSION_TICKS, dragon + " rim and x-ray use the isolated body"):
		print("DFX-03 ALPHA SOURCE %s: PASS (%d frames, identical rest alpha bytes and live rig bindings)" % [dragon, compared])
	xray.free()
	board.free()

func _check_pillar() -> void:
	var board := Paint.new()
	board.size = root.size
	root.add_child(board)
	var state: Dictionary = _state(PILLAR_DRAGON)
	_submit(board, state, {})
	var renderer: Node = board.unit_cutout_renderer(_unit(PILLAR_DRAGON))
	renderer.set_process(false)
	var fx: Fx = renderer.body_fx
	for frame: int in BIND_FRAME_LIMIT:
		if fx.bind_when_ready(): break
		await process_frame
	var unit: Dictionary = _actor(board)
	var body_tile: Vector2i = board._effective_unit_tile(unit)
	var rect: Rect2 = board._unit_texture_draw_rect(unit, board._unit_center(unit))
	var texture: Texture2D = board._prop_textures["pillar"]
	var alpha := Alpha.new()
	var mask: Dictionary = alpha.mask_for({"mask_texture": texture})
	var props: Array[Dictionary]
	for tile: Vector2i in board._rendered_tiles_in_draw_order():
		if not board._tile_draws_before(body_tile, tile) or state["grid"][tile.y][tile.x] != "stone": continue
		var prop_rect: Rect2 = board._prop_draw_rect(texture, board._prop_rect_for_tile(tile))
		if prop_rect.intersects(rect):
			props.append({"rect": prop_rect, "mask": mask, "tile": tile})
	renderer.present({"clip": "walk", "direction": Vector2i.DOWN}, false)
	fx.rng.seed = SEED
	fx.reset_particles()
	var witness: Dictionary
	for frame: int in REGRESSION_TICKS:
		fx.on_board_frame(TICK)
		for cell: Vector2i in fx._cells:
			var art_point: Vector2 = fx._canvas_from_world * ((Vector2(cell) + Vector2.ONE * 0.5) * fx._board_cell)
			var point: Vector2 = rect.position + art_point / Vector2(fx._viewport.size) * rect.size
			for prop: Dictionary in props:
				if Alpha.opaque_at(prop, point):
					witness = {"point": point, "tile": prop["tile"], "frame": frame + 1, "cell": cell}
					break
			if not witness.is_empty(): break
		if not witness.is_empty(): break
	if not _check(not witness.is_empty(), "Seeded particle intersects an opaque foreground pillar sample"):
		board.free()
		return
	var pillar_tile: Vector2i = witness["tile"]
	state = state.duplicate(true)
	state["grid"][pillar_tile.y][pillar_tile.x] = "pillar"
	_submit(board, state, {})
	var manager: Node = board._occlusion_silhouettes
	manager.team.sync()
	var body_painter: Paint = manager.team.bodies["enemy_1"]
	var drawn_unit: Dictionary = _actor(board)
	body_painter._draw_unit_sprite(drawn_unit)
	var route: String = "%d:_draw_unit_sprite:enemy_1" % body_painter.get_instance_id()
	var painter: Paint = board._aim_focus.canvases[route]["canvas"]
	painter.record_texture = true
	painter._draw_unit_sprite(drawn_unit)
	painter.record_texture = false
	var drawn: Dictionary = painter.paint[0] if not painter.paint.is_empty() else {}
	var pillar: Control = board._scene_render_layers_by_tile[pillar_tile]
	var covered: bool = false
	for entry: Dictionary in Sources.collect(board):
		if entry.get("prop_kind") == "pillar" and entry["tile"] == pillar_tile:
			entry["mask"] = alpha.mask_for(entry)
			covered = Alpha.opaque_at(entry, witness["point"])
			break
	var world_paint: bool = drawn.get("texture") == fx._display.get_texture()
	var contains: bool = (drawn.get("rect", Rect2()) as Rect2).has_point(witness["point"])
	var body_slot: bool = (painter.get_parent() == body_painter
		and body_painter.get_parent() == board._scene_render_layers_by_tile[body_tile])
	var pillar_later: bool = body_painter.get_parent().get_index() < pillar.get_index()
	var valid: bool = world_paint and contains and body_slot and pillar_later and covered and fx._cells.has(witness["cell"])
	if not valid:
		print("DFX-03 PILLAR DIAGNOSTIC %s %s paint=%s overlap=%s slot=%s order=%s cover=%s" %
			[body_tile, pillar_tile, world_paint, contains, body_slot, pillar_later, covered])
	if _check(valid, "A real foreground pillar paints over the seeded particle in the dragon's retained sort slot"):
		print("DFX-03 PILLAR SORT: PASS (dragon tile %s, pillar %s, particle frame %d)" % [body_tile, pillar_tile, witness["frame"]])
	board.free()

static func _actor(board: Board) -> Dictionary:
	for unit: Dictionary in board._visible_units():
		if unit["key"] == "enemy_1": return unit
	return {}

static func _alpha_bytes(texture: Texture2D) -> PackedByteArray:
	var rgba: Image = texture.get_image()
	if rgba == null or rgba.is_empty(): return PackedByteArray()
	rgba.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = rgba.get_data()
	var alpha := PackedByteArray()
	@warning_ignore("integer_division")
	alpha.resize(data.size() / 4)
	for index: int in alpha.size(): alpha[index] = data[index * 4 + 3]
	return alpha
