extends "res://tools/drr01/fight.gd"
## Sizes from the baked rests and the live board projection. Fit uses the
## complete reflected action envelope against the mounted room and boss bar.

const Actor = preload("res://scripts/actor_presentation.gd")
const Bosses = preload("res://scripts/dragon_boss_library.gd")
const Geometry = preload("res://tools/drr05/geometry.gd")
const Room = preload("res://scripts/room_generator.gd")
const Tharokh = preload("res://scripts/tharokh_cutout/renderer.gd")
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const EPSILON := 0.001 # Screen-pixel precision of the submitted board geometry.
const SIZE_OUTPUT := "user://probes/drr13_size"

var _checks: int
var _collisions: int
var _edge_gap: float = INF
var _boss_gap: float = INF


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var fixture: String = _arg(args, "--fixture")
	_dry = DisplayServer.get_name() == "headless"
	if fixture.is_empty():
		_fail("Supply the verified depth-8 encounter")
		return
	if _dry:
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Progression.set_run_storage_path(fixture.path_join("current_run.save"))
	Progression.set_storage_path(fixture.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr13-size.save")
	Progression.set_storage_path("user://drr13-size-profile.json")
	if _base.get("dragon_inspection", {}).get("id") != "tharokh" or not await _mount(_base):
		_fail("Could not mount the Worldspine Vault")
		return
	var board: Control = _scene.get("board_view")
	if not _measure_size(board):
		_fail("Unexpected size or floor registration")
		return
	await _check_fit_and_capture(board, "worldspine_depth8")
	await _check_layouts(board)
	var passed: bool = _collisions == 0
	print("DRR13 FIT layouts=%d min_frame_margin_px=%.3f min_boss_bar_gap_px=%.3f collisions=%d %s" %
		[_checks, _edge_gap, _boss_gap, _collisions, "PASS" if passed else "TODO_DESIGN_THAROKH_FIT"])
	quit(int(not passed))


func _renderer() -> Node:
	var board: Control = _scene.get("board_view")
	var actor: Dictionary = Geometry.unit(board, "tharokh")
	return null if actor.is_empty() else board.call("unit_cutout_renderer", actor)


func _measure_size(board: Control) -> bool:
	var dragon: Dictionary = Geometry.unit(board, "tharokh")
	var actor_center: Vector2 = board.call("_unit_center", dragon)
	var hero_scale: float = board.call("source_pixel_scale_for_type", "player")
	var renderer: Node = _renderer()
	var by_view: Dictionary = {}
	var aligns: bool = true
	for direction: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT]:
		renderer.present({"clip": "idle", "direction": direction}, true)
		var snapshot: Dictionary = renderer.snapshot()
		var view: String = snapshot["facing"]
		var mirrored: bool = snapshot["mirrored"]
		var draw: Rect2 = board.call("_unit_draw_rect", dragon)
		var px: float = draw.size.x / Actor.SOURCE_SIZE
		var rest: Image = _rig_paint("%s/rest.png" % view)
		var body: Rect2i = _body_bounds(renderer.rigs[view].layout, rest)
		var anchor: Vector2 = Actor.floor_anchor("tharokh", view, mirrored)
		var root_error: float = actor_center.distance_to(draw.position + anchor * px)
		var expected_top: float = actor_center.y - (anchor.y - rest.get_used_rect().position.y) * px
		var hud_top: float = board.call("_unit_art_top_y", dragon, actor_center)
		var hud: Rect2 = board.call("_enemy_hud_actor_clear_rect", dragon, actor_center)
		var inspection: Rect2 = board.call("enemy_inspection_visual_global_rect", dragon["key"])
		var screen_hud: Rect2 = board.get_global_transform() * hud
		var body_width: float = body.size.x * px / hero_scale
		var height: float = (actor_center.y - hud_top) / hero_scale
		var entry: Dictionary = {"scale": px / hero_scale, "height": height, "width": body_width}
		var valid: bool = root_error <= EPSILON and absf(expected_top - hud_top) <= EPSILON \
			and hud.position.y <= hud_top and inspection.grow(EPSILON).encloses(screen_hud)
		if by_view.has(view):
			valid = valid and is_equal_approx(entry["scale"], by_view[view]["scale"])
		by_view[view] = entry
		aligns = aligns and valid
		print("DRR13 SIZE VIEW %s mirrored=%s root_error_px=%.6f hud_height_px=%.3f body_width_px=%.3f %s" %
			[view, str(mirrored), root_error, actor_center.y - hud_top, body.size.x * px,
			"PASS" if valid else "FAIL"])
	var front: Dictionary = by_view["front"]
	var rear: Dictionary = by_view["rear"]
	var rear_factor: float = rear["scale"] / front["scale"]
	var passed: bool = aligns and is_equal_approx(float(front["scale"]), 2.35) and is_equal_approx(rear_factor, 1.15)
	print("DRR13 SIZE art_scale=%.2f rear_factor=%.2f front_h_board=%.3f rear_h_board=%.3f rear_body_w_over_front=%.6f %s" %
		[front["scale"], rear_factor, front["height"], rear["height"], rear["width"] / front["width"],
		"PASS" if passed else "FAIL"])
	return passed


func _body_bounds(layout: Dictionary, rest: Image) -> Rect2i:
	# Ownership masks omit the swinging tail and its mace. Intersect with the
	# baked renderer's rest alpha so concealed sockets contribute no silhouette.
	var mask: Image = Image.create_empty(255, 255, false, Image.FORMAT_RGBA8)
	for part: Dictionary in layout["parts"]:
		if part["name"] in ["tail", "tail_tip"]:
			continue
		var paint: Image = _rig_paint(part["file"])
		var offset: Array = part["offset"]
		mask.blend_rect(paint, Rect2i(Vector2i.ZERO, paint.get_size()), Vector2i(offset[0], offset[1]))
	var used: Rect2i = mask.get_used_rect()
	var left: int = used.end.x
	var right: int = used.position.x
	for y: int in range(used.position.y, used.end.y):
		for x: int in range(used.position.x, used.end.x):
			if mask.get_pixel(x, y).a > 0.0 and rest.get_pixel(x, y).a > 0.0:
				left = mini(left, x)
				right = maxi(right, x + 1)
	return Rect2i(left, used.position.y, right - left, used.size.y)


func _rig_paint(relative_path: String) -> Image:
	var image := Image.new()
	var path: String = "res://assets/units/tharokh_cutout/" + relative_path
	image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	return image


func _check_layouts(board: Control) -> void:
	var generator := Room.new()
	var state: Dictionary = _scene.get("_combat_state")
	var base_presentation: Dictionary = board.presentation.duplicate(false)
	# The floor, pillars and two-by-two spawn are fixed by RoomGenerator.
	# Exhaust the door masks, entry directions and elemental gate depths.
	for gate: int in range(1, Bosses.ELEMENTAL_BOSS_COUNT + 1):
		var depth: int = gate * Bosses.DEPTHS_PER_SEQUENCE
		for mask: int in range(1 << DIRECTIONS.size()):
			var connections: Array[Dictionary]
			for index: int in DIRECTIONS.size():
				if mask & (1 << index):
					connections.append({"door_dir": DIRECTIONS[index]})
			var room: Dictionary = {"type":"boss", "boss_id":"tharokh", "element":"earth",
				"depth":depth, "coord":Vector2i(depth, 0), "connections":connections}
			for direction: Vector2i in DIRECTIONS:
				var layout: Dictionary = generator.generate_room(int(_base["seed"]), room, direction)
				var shown: Dictionary = state.duplicate(true)
				for key: String in ["grid", "moss", "terrain", "traps", "loot", "enemies"]:
					shown[key] = layout[key]
				shown["player"]["pos"] = layout["player_start"]
				shown["room_coord"] = layout["coord"]
				board.set_combat_state(shown, [], [], Vector2i(-1, -1), "", "", {}, {}, base_presentation)
				board.reset_navigation()
				var entry: int = DIRECTIONS.find(direction)
				await _check_fit_and_capture(board, "depth%d_doors%d_entry%d" % [depth, mask, entry])


func _check_fit_and_capture(board: Control, label: String) -> void:
	if not _check_fit(board, label) and not _dry:
		await _frame()
		DirAccess.make_dir_recursive_absolute(SIZE_OUTPUT)
		var path: String = SIZE_OUTPUT.path_join("TODO_DESIGN_THAROKH_FIT_" + label + ".png")
		if _surface.get_texture().get_image().save_png(path) == OK:
			print("DRR13 FIT CAPTURE " + ProjectSettings.globalize_path(path))


func _check_fit(board: Control, label: String) -> bool:
	var actor: Dictionary = Geometry.unit(board, "tharokh")
	var center: Vector2 = board.call("_unit_center", actor)
	var scale: float = board.call("source_pixel_scale_for_type", "tharokh")
	var bounds: Rect2 = Actor.body_envelope("tharokh")
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var art: Rect2 = transform * Rect2(center + bounds.position * scale, bounds.size * scale)
	var frame: Rect2 = transform * board.call("_board_layout_available_rect")
	var boss: Rect2 = board.presentation.get("boss_health_frame_global_rect", Rect2())
	var edge: float = minf(minf(art.position.x-frame.position.x, art.position.y-frame.position.y),
		minf(frame.end.x-art.end.x, frame.end.y-art.end.y))
	var bar: float = maxf(maxf(art.position.x-boss.end.x, boss.position.x-art.end.x),
		maxf(art.position.y-boss.end.y, boss.position.y-art.end.y))
	var passed: bool = boss.has_area() and edge >= -EPSILON and bar >= -EPSILON
	_checks += 1
	_edge_gap = minf(_edge_gap, edge)
	_boss_gap = minf(_boss_gap, bar)
	if not passed:
		_collisions += 1
		print("TODO_DESIGN_THAROKH_FIT %s body=%s frame=%s boss_bar=%s" % [label, art, frame, boss])
	elif label == "worldspine_depth8":
		print("DRR13 FIT %s frame_margin_px=%.3f boss_bar_gap_px=%.3f PASS" % [label, edge, bar])
	return passed
