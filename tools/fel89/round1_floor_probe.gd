extends "res://tools/fel89/threat_floor_census.gd"
## F2 uses the submitted pulse painter. F3 can capture the live tile without
## its aiming marker. Headless F3/F4 sample the submitted fragment geometry.

const TEST_TILE := Vector2i(2, 5)
const MAX_CHANNEL_DELTA := 1.0 / 255.0
const FILTER_HALF_PIXEL := 0.5
const ROUND1_OUTPUT := "user://probes/fel89-round1"
const ZoneStyle = preload("res://scripts/threat_zone_style.gd")
const SurfaceRules = preload("res://scripts/board_surface_rules.gd")
const SWEEP_MIN_PERCENT := 75
const SWEEP_MAX_PERCENT := 150
const FADE_MIDPOINT := 0.5

func _run() -> void:
	Runtime.apply_from_environment()
	_headless = DisplayServer.get_name() == "headless"
	if _headless: process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	else: root.mode = Window.MODE_WINDOWED
	root.size = WINDOW
	root.content_scale_size = WINDOW
	root.content_scale_factor = 1.0
	_board = Board.new()
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_board)
	_engine = Combat.new()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = args[0] if not args.is_empty() else "f4"
	match mode:
		"f2": await _rule_pulse()
		"f3": await _target_paint()
		"f4": _spill_cost()
		"f4-native": await _native_spill_identity()
		"g3": _rule_isolation_fade()
		"g4": await _surface_lift()
		"g5": await _sweep_spill_geometry()
		_: _expect(false, "Unknown round-one case")
	print("FEL89B R1 %s: %s (%d failures)" % [mode.to_upper(), "PASS" if _failures == 0 else "FAIL", _failures])
	quit(int(_failures != 0))

func _output_dir() -> String:
	var path: String = OS.get_environment("FEL89_R1_OUTPUT")
	return ROUND1_OUTPUT if path.is_empty() else path

func _send(state: Dictionary, shown: Dictionary) -> void:
	_board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, shown)

func _rule_pulse() -> void:
	var data: Dictionary = Ref.read(Ref.FILES[0])
	var state: Dictionary = _state(data)
	var shown: Dictionary = _presentation(data, state)
	var rest: Dictionary = shown[Threats.REST_KEY]
	var hero: Vector2i = rest[PassRed.BATTLEFIELD_BEAT_FIRED][0]["tiles"][0]
	state["player"]["pos"] = hero
	rest["hero_tile"] = hero
	rest["threats"] = []
	shown["reduced_motion"] = false
	shown[PassRed.FLOOR_KEY] = [{"key": Threats.RULE_KEY, "tiles": [hero], "hero_hit": true, "rule_outline": true}]
	_send(state, shown)
	await process_frame
	var due: int = await _pulse_count(hero)
	var socket: bool = false
	if "_threat_floor" in _board:
		var slot: Node2D = _board._threat_floor.slots.get(hero)
		socket = is_instance_valid(slot) and slot.has_node("RuleSocket")
		var pulse: Node2D = slot.get_node_or_null("RuleHeroPulse") if socket else null
		_expect(socket and pulse != null and pulse.get_index() > slot.get_node("RuleSocketIcon").get_index(),
			"The real pulse painter follows the socket and its icon")
	# a95c183a6 also pulsed for a retained earlier rule contact even when
	# the next beat had no receipt. A not-due turn without a hit stays quiet.
	rest.erase(PassRed.BATTLEFIELD_BEAT_FIRED)
	_send(state, shown)
	await process_frame
	var earlier: int = await _pulse_count(hero)
	shown[PassRed.FLOOR_KEY] = []
	_send(state, shown)
	await process_frame
	var no_hit: int = await _pulse_count(hero)
	_expect(due > 0 and earlier > 0 and no_hit == 0, "Actual rule-only hits pulse and a not-due turn without a hit does not")
	print("FEL89B R1 F2 hero=%s due_pulse_commands=%d due_socket=%s earlier_hit_pulse_commands=%d not_due_without_hit=%d" %
		[hero, due, socket, earlier, no_hit])

func _pulse_count(tile: Vector2i) -> int:
	if "_threat_floor" in _board:
		var slot: Node2D = _board._threat_floor.slots.get(tile)
		if is_instance_valid(slot) and slot.has_node("RuleHeroPulse"):
			var pulse: CanvasItem = slot.get_node("RuleHeroPulse")
			var sample: Array[int]
			sample.append(0)
			pulse.draw.connect(func() -> void: sample[0] += 1, CONNECT_ONE_SHOT)
			_board._queue_continuous_render_redraws()
			for frame: int in 2: await process_frame
			return sample[0]
	var total: int = 0
	var overlay: Control = _board._overlay_render_layer
	var painters: Array[Control]
	painters.append(overlay)
	painters.append_array(overlay._layer_slices.canvases)
	for painter: Control in painters:
		for operation: Array in painter._render_slice_ops:
			if operation[0] == "_draw_slice_threat_fill": total += 1
	return total

func _rule_isolation_fade() -> void:
	var data: Dictionary = Ref.read(Ref.FILES[0])
	var state: Dictionary = _state(data)
	var shown: Dictionary = _presentation(data, state)
	var rest: Dictionary = shown[Threats.REST_KEY]
	var hero: Vector2i = rest[PassRed.BATTLEFIELD_BEAT_FIRED][0]["tiles"][0]
	state["player"]["pos"] = hero
	rest["hero_tile"] = hero
	rest["threats"] = []
	shown[PassRed.FLOOR_KEY] = [{"key": Threats.RULE_KEY, "tiles": [hero], "hero_hit": true, "rule_outline": true}]
	shown["reduced_motion"] = false
	_send(state, shown)
	var floor: RefCounted = _board._threat_floor
	var pulse: Node2D = floor.slots[hero].get_node("RuleHeroPulse")
	var before: float = pulse.self_modulate.a
	shown["isolated_enemy_actor_keys"] = ["enemy_1"]
	_send(state, shown)
	var start: float = pulse.self_modulate.a
	var reference: WeakRef = floor._tweens.get(Threats.RULE_KEY)
	var fade: Tween = reference.get_ref() if reference != null else null
	_expect(fade != null and is_equal_approx(start, before), "Rule-only pulse begins its fade at the displayed opacity")
	if fade == null: return
	fade.custom_step(ZoneStyle.ISOLATION_SECONDS * FADE_MIDPOINT)
	var middle: float = pulse.self_modulate.a
	fade.custom_step(ZoneStyle.ISOLATION_SECONDS * FADE_MIDPOINT)
	var end: float = pulse.self_modulate.a
	_expect(middle < before and middle > end and is_equal_approx(end, ZoneStyle.DIM_ALPHA), "Rule-only pulse reaches dim through an intermediate opacity")
	shown["reduced_motion"] = true
	shown["isolated_enemy_actor_keys"] = []
	_send(state, shown)
	var reduced_clear: float = pulse.self_modulate.a
	shown["isolated_enemy_actor_keys"] = ["enemy_1"]
	_send(state, shown)
	var reduced_dim: float = pulse.self_modulate.a
	_expect(is_equal_approx(reduced_clear, before) and is_equal_approx(reduced_dim, end), "Reduced motion applies both targets immediately")
	print("FEL89B R2 G3 seconds=%.2f alpha=%.3f->%.3f->%.3f reduced=%.2f->%.2f" %
		[ZoneStyle.ISOLATION_SECONDS, start, middle, end, reduced_clear, reduced_dim])

func _surface_lift() -> void:
	var data: Dictionary = Ref.read(Ref.FILES[0])
	var state: Dictionary = _state(data)
	state["surfaces"] = {}
	var shown: Dictionary = _presentation(data, state)
	shown["board_targeting"] = true
	var context: Dictionary = {"active": true, "reduced_motion": true, "targets": [TEST_TILE], "colors": {"valid": Palette.GOLD}}
	_send(state, shown)
	for frame: int in SETTLE_FRAMES: await process_frame
	_board.set_targeted_tile_context(context, TEST_TILE)
	var scene_layer: Control = _board._scene_render_layers_by_tile[TEST_TILE]
	var painter: Node2D = _board._targeted_tile_threat
	var slot: Node2D = _board._threat_floor.slots[TEST_TILE]
	_expect(painter.get_parent() == scene_layer and slot.get_parent() == painter, "Aim begins in the receiving tile")
	var burning: Dictionary = state.duplicate(true)
	burning["surfaces"][SurfaceRules.tile_key(TEST_TILE)] = {"elemental": "fire"}
	_send(burning, shown)
	var submitted_host: String = str(painter.get_parent().name)
	_expect(_board._lifted_ground_focus and painter.get_parent() == scene_layer and slot.get_parent() == painter,
		"First fire keeps the lift at the authored scene depth")
	_board.set_targeted_tile_context(context, TEST_TILE)
	for frame: int in SETTLE_FRAMES: await process_frame
	var surface_index: int = -1
	for slice: Control in scene_layer._layer_slices.canvases:
		if slice._render_slice_ops.size() == 1 and slice._render_slice_ops[0][0] == "_draw_board_surface":
			surface_index = slice.get_index()
	_expect(painter.get_parent() == scene_layer and painter.show_behind_parent and surface_index >= 0
		and painter.get_index() == surface_index + 1 and slot.get_parent() == painter,
		"Reapplying aim leaves the painter after the surface in the same tile")
	print("FEL89B R2 G4 fire=%s reapply=%s surface_index=%d painter_index=%d" %
		[submitted_host, painter.get_parent().name, surface_index, painter.get_index()])
	_board.set_targeted_tile_context({}, Vector2i(-1, -1))

func _sweep_spill_geometry() -> void:
	var faces_checked: int = 0
	var invalid: int = 0
	var frames: int = 0
	for file: String in Ref.FILES:
		if file == Ref.FILES[1]: continue
		var data: Dictionary = Ref.read(file)
		var state: Dictionary = _state(data)
		_send(state, _census_presentation(file, data, state))
		for percent: int in range(SWEEP_MIN_PERCENT, SWEEP_MAX_PERCENT + 1):
			# Exercise the full specified projection range without changing
			# the production navigation limits.
			_board._navigation_zoom = percent / 100.0
			_board._navigation_uses_default_zoom = false
			_board._navigation_transform_changed(false)
			await process_frame
			frames += 1
			for stamps: Dictionary in _board._threat_floor._by_key.values():
				for stamp: Polygon2D in stamps.values():
					if stamp.polygons.is_empty(): continue
					for face: PackedVector2Array in _faces(stamp):
						faces_checked += 1
						if Geometry2D.triangulate_polygon(face).is_empty(): invalid += 1
	_expect(faces_checked > 0 and invalid == 0, "Every submitted spill face in the zoom sweep triangulates")
	print("FEL89B R2 G5 zoom=0.75..1.50 step=0.01 board_projections=%d faces=%d untriangulable=%d" %
		[frames, faces_checked, invalid])

func _target_paint() -> void:
	var data: Dictionary = Ref.read(Ref.FILES[0])
	var state: Dictionary = _state(data)
	var shown: Dictionary = _presentation(data, state)
	# Keep the reference coverage fixed so the comparison isolates painting
	# the aim target and does not compare distinct forecasts.
	_send(state, shown)
	for frame: int in SETTLE_FRAMES: await process_frame
	var slot: Node2D = _board._threat_floor.slots[TEST_TILE]
	var stamps: Array[Polygon2D]
	for child: Node in slot.get_children():
		if child is Polygon2D and (child.material as ShaderMaterial).get_shader_parameter("inside_zone") == false:
			stamps.append(child)
	_expect(not stamps.is_empty(), "The requested Shatterstorm tile receives neighboring spill")
	var children: Array[Node] = slot.get_children()
	var placement: Transform2D = slot.get_global_transform_with_canvas()
	_expect(slot.has_node("RuleSocket"), "The receiving tile has shared rule and body paint")
	var before: Image
	if not _headless:
		await RenderingServer.frame_post_draw
		var frame: Image = root.get_texture().get_image()
		print(_save_image(frame, "f3_before.png"))
		before = frame.get_region(_target_crop())
	_board.set_targeted_tile_context({"active": true, "reduced_motion": true, "targets": [TEST_TILE],
		"colors": {"valid": Palette.GOLD}}, TEST_TILE)
	for frame: int in SETTLE_FRAMES: await process_frame
	_expect(slot.get_parent() == _board._targeted_tile_threat and slot.get_children() == children and slot.is_visible_in_tree()
		and slot.get_global_transform_with_canvas().is_equal_approx(placement),
		"Aim moves every retained stamp and socket in the same order")
	var diff: Image
	if _headless:
		diff = _headless_target_diff(stamps)
	else:
		# Omit only the targeting marker and its legacy hover fill.
		_board._targeted_tile_highlight.hide()
		_board._targeted_tile_threat._paint = {}
		_board._targeted_tile_threat.queue_redraw()
		_board._overlay_render_layer._threat_lift_tile = Vector2i(-1, -1)
		_board._queue_render_layer_redraw(_board._overlay_render_layer)
		for frame: int in SETTLE_FRAMES: await process_frame
		await RenderingServer.frame_post_draw
		var frame: Image = root.get_texture().get_image()
		print(_save_image(frame, "f3_aim_without_marker.png"))
		diff = _native_target_diff(before, frame.get_region(_target_crop()))
	var changed: int = 0
	for y: int in diff.get_height():
		for x: int in diff.get_width():
			if diff.get_pixel(x, y).r > MAX_CHANNEL_DELTA: changed += 1
	var path: String = _save_image(diff, "f3_tile_diff.png")
	_expect(changed == 0, "Tile spill agrees with rest outside the aiming marker")
	print("FEL89B R1 F3 tile=%s spill_stamps=%d changed_pixels=%d source=%s diff=%s" %
		[TEST_TILE, stamps.size(), changed, "software spill sampling" if _headless else "native", path])
	_board.set_targeted_tile_context({}, Vector2i(-1, -1))
	_expect(slot.get_parent() == _board._scene_render_layers_by_tile[TEST_TILE], "Release restores the ordinary tile painter")

func _target_crop() -> Rect2i:
	var polygon: PackedVector2Array = _board._tile_polygon(TEST_TILE)
	var bounds := Rect2(polygon[0], Vector2.ZERO)
	for point: Vector2 in polygon: bounds = bounds.expand(point)
	return Rect2i(bounds.position.floor(), bounds.size.ceil())

func _headless_target_diff(stamps: Array[Polygon2D]) -> Image:
	var crop: Rect2i = _target_crop()
	var diff := Image.create_empty(crop.size.x, crop.size.y, false, Image.FORMAT_RGB8)
	for stamp: Polygon2D in stamps:
		if stamp.is_visible_in_tree(): continue
		var paint: Dictionary = _spill_inputs(stamp)
		var origin: Vector2 = stamp.get_global_transform_with_canvas().origin
		var diamond: PackedVector2Array = _local_diamond()
		for y: int in crop.size.y:
			for x: int in crop.size.x:
				var point: Vector2 = Vector2(crop.position + Vector2i(x, y)) + Vector2.ONE * FILTER_HALF_PIXEL - origin
				if not Geometry2D.is_point_in_polygon(point, diamond): continue
				var delta: float = _spill_channel_bound(paint, point)
				if delta > diff.get_pixel(x, y).r: diff.set_pixel(x, y, Color(delta, 0.0, 0.0))
	return diff

func _native_target_diff(before: Image, after: Image) -> Image:
	var diff := Image.create_empty(before.get_width(), before.get_height(), false, Image.FORMAT_RGB8)
	var polygon: PackedVector2Array = _board._tile_polygon(TEST_TILE)
	for y: int in diff.get_height():
		for x: int in diff.get_width():
			var pixel := Vector2i(x, y)
			if not Geometry2D.is_point_in_polygon(Vector2(_target_crop().position + pixel) + Vector2.ONE * FILTER_HALF_PIXEL, polygon): continue
			var a: Color = before.get_pixelv(pixel)
			var b: Color = after.get_pixelv(pixel)
			diff.set_pixelv(pixel, Color(maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))), 0.0, 0.0))
	return diff

func _save_image(image: Image, file: String) -> String:
	var dir: String = ProjectSettings.globalize_path(_output_dir())
	DirAccess.make_dir_recursive_absolute(dir)
	var path: String = dir.path_join(file)
	_expect(image.save_png(path) == OK, "Write the pixel proof image")
	return path

func _spill_cost() -> void:
	for file: String in Ref.FILES:
		if file == Ref.FILES[1]: continue
		var data: Dictionary = Ref.read(file)
		var state: Dictionary = _state(data)
		_send(state, _census_presentation(file, data, state))
		var diamond: PackedVector2Array = _local_diamond()
		var diamond_area: float = _polygon_area(diamond)
		var before: float = 0.0
		var after: float = 0.0
		var spill: int = 0
		var boss_before: float = 0.0
		var boss_after: float = 0.0
		var lost: Dictionary
		for key: String in _board._threat_floor._by_key:
			for stamp: Polygon2D in _board._threat_floor._by_key[key].values():
				var edges: int = stamp.material.get_shader_parameter("edge_count")
				before += diamond_area * edges
				if key == "enemy_1": boss_before += diamond_area * edges
				if stamp.material.get_shader_parameter("inside_zone"):
					_expect(stamp.polygon == diamond and stamp.polygons.is_empty(), "Body geometry is identical to r0")
					after += diamond_area * edges
					if key == "enemy_1": boss_after += diamond_area * edges
					continue
				spill += 1
				var faces: Array[PackedVector2Array] = _faces(stamp)
				for face: PackedVector2Array in faces:
					_expect(not Geometry2D.triangulate_polygon(face).is_empty(), "Every submitted spill face triangulates")
					var work: float = _polygon_area(face) * edges
					after += work
					if key == "enemy_1": boss_after += work
				var paint: Dictionary = _spill_inputs(stamp)
				var origin: Vector2 = stamp.get_global_transform_with_canvas().origin
				for y: int in range(floori(origin.y + diamond[0].y), ceili(origin.y + diamond[2].y)):
					for x: int in range(floori(origin.x + diamond[3].x), ceili(origin.x + diamond[1].x)):
						var point: Vector2 = Vector2(x, y) + Vector2.ONE * FILTER_HALF_PIXEL - origin
						if not Geometry2D.is_point_in_polygon(point, diamond): continue
						if faces.any(func(face: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(point, face)): continue
						var delta: float = _spill_channel_bound(paint, point)
						if delta > 0.0:
							var pixel := Vector2i(x, y)
							lost[pixel] = float(lost.get(pixel, 0.0)) + delta
		var max_delta: float = 0.0
		var over: int = 0
		for delta: float in lost.values():
			max_delta = maxf(max_delta, delta)
			if delta > MAX_CHANNEL_DELTA: over += 1
		_expect(spill > 0 and after < before, "Clipping reduces exterior fragment-loop work")
		_expect(max_delta <= MAX_CHANNEL_DELTA and over == 0, "Every baseline pixel with visible spill is retained")
		print("FEL89B R1 F4 %s evaluations=%d->%d enemy_1=%d->%d spill_stamps=%d max_channel_delta_bound=%.6f pixels_over_1_255=%d" %
			[file, roundi(before), roundi(after), roundi(boss_before), roundi(boss_after), spill, max_delta, over])

# Render the exact retained stamps in a fixed viewport without the board's
# animated art. Temporarily submit the full r0 diamonds on the same materials.
func _native_spill_identity() -> void:
	if _headless:
		_expect(false, "The native pixel comparison requires a renderer")
		return
	for file: String in Ref.FILES:
		if file == Ref.FILES[1]: continue
		var data: Dictionary = Ref.read(file)
		var state: Dictionary = _state(data)
		_send(state, _census_presentation(file, data, state))
		var viewport := SubViewport.new()
		viewport.size = WINDOW
		viewport.world_2d = World2D.new()
		viewport.msaa_2d = root.msaa_2d
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		var stamps: Array[Polygon2D]
		for slot: Node2D in _board._threat_floor.slots.values():
			var paint := Node2D.new()
			viewport.add_child(paint)
			paint.position = slot.get_global_transform_with_canvas().origin
			for child: Node in slot.get_children():
				var source: Polygon2D = child as Polygon2D
				if source == null or (source.material as ShaderMaterial).get_shader_parameter("inside_zone") == null: continue
				var stamp: Polygon2D = source.duplicate()
				paint.add_child(stamp)
				if not stamp.material.get_shader_parameter("inside_zone"): stamps.append(stamp)
		await RenderingServer.frame_post_draw
		var after: Image = viewport.get_texture().get_image()
		print(_save_image(after, "f4_" + file.get_basename() + "_clipped.png"))
		var diamond: PackedVector2Array = _local_diamond()
		for stamp: Polygon2D in stamps:
			stamp.polygon = diamond
			var no_faces: Array[PackedInt32Array]
			stamp.polygons = no_faces
		await RenderingServer.frame_post_draw
		var before: Image = viewport.get_texture().get_image()
		var peak: float = 0.0
		var over: int = 0
		var diff := Image.create_empty(WINDOW.x, WINDOW.y, false, Image.FORMAT_RGB8)
		var edits: Rect2i = before.get_used_rect().merge(after.get_used_rect())
		for y: int in range(edits.position.y, edits.end.y):
			for x: int in range(edits.position.x, edits.end.x):
				var a: Color = before.get_pixel(x, y)
				var b: Color = after.get_pixel(x, y)
				var delta: float = maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))
				peak = maxf(peak, delta)
				if delta > MAX_CHANNEL_DELTA + 0.000001: over += 1
				diff.set_pixel(x, y, Color(delta, 0.0, 0.0))
		_expect(over == 0, "The native F4 RGB comparison must keep all channels within one code value")
		var path: String = _save_image(diff, "f4_" + file.get_basename() + "_diff.png")
		print("FEL89B R1 F4 NATIVE %s max_channel_delta=%.6f pixels_over_1_255=%d diff=%s" % [file, peak, over, path])
		viewport.queue_free()

func _local_diamond() -> PackedVector2Array:
	var width: float = _board._tile_width()
	return PackedVector2Array([Vector2(0.0, -width * 0.25), Vector2(width * 0.5, 0.0),
		Vector2(0.0, width * 0.25), Vector2(-width * 0.5, 0.0)])

static func _faces(stamp: Polygon2D) -> Array[PackedVector2Array]:
	var faces: Array[PackedVector2Array]
	if stamp.polygons.is_empty():
		faces.append(stamp.polygon)
		return faces
	for indices: PackedInt32Array in stamp.polygons:
		var face := PackedVector2Array()
		for index: int in indices: face.append(stamp.polygon[index])
		faces.append(face)
	return faces

static func _polygon_area(polygon: PackedVector2Array) -> float:
	var twice: float = 0.0
	for i: int in polygon.size(): twice += polygon[i].cross(polygon[(i + 1) % polygon.size()])
	return absf(twice) * 0.5

static func _spill_inputs(stamp: Polygon2D) -> Dictionary:
	var shader: ShaderMaterial = stamp.material
	var lines: PackedVector4Array = shader.get_shader_parameter("contour")
	lines.resize(int(shader.get_shader_parameter("edge_count")))
	return {"lines": lines, "scale": shader.get_shader_parameter("pixel_scale"),
		"keyline": shader.get_shader_parameter("keyline"), "alpha": stamp.color.a * stamp.self_modulate.a,
		"keyline_width": shader.get_shader_parameter("keyline_width"), "keyline_alpha": shader.get_shader_parameter("keyline_alpha"),
		"widths": shader.get_shader_parameter("glow_widths"), "glows": shader.get_shader_parameter("glow_alphas")}

# The exterior shader only attenuates the destination via the keyline and
# adds color via the glow. Their summed weights bound any lost 8-bit channel.
static func _spill_channel_bound(paint: Dictionary, point: Vector2) -> float:
	var floor_px: Vector2 = point / paint["scale"]
	var distance: float = INF
	for edge: Vector4 in paint["lines"]:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(floor_px, Vector2(edge.x, edge.y), Vector2(edge.z, edge.w))
		distance = minf(distance, floor_px.distance_to(closest))
	var aa: float = FILTER_HALF_PIXEL / paint["scale"]
	var widths: Vector3 = paint["widths"]
	var glows: Vector3 = paint["glows"]
	var weight: float = 0.0
	for i: int in 3: weight += (1.0 - smoothstep(widths[i] - aa, widths[i] + aa, distance)) * glows[i]
	if paint["keyline"]:
		var width: float = paint["keyline_width"]
		weight += (1.0 - smoothstep(width - aa, width + aa, distance)) * paint["keyline_alpha"]
	return weight * paint["alpha"]
