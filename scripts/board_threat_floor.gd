extends RefCounted
## Retained floor paint. The slot occupies the tile's scene depth between its
## elemental surface and its paths/props/bodies. Positions can pan without
## changing the projected geometry or the phase of the hatching.
const Geometry = preload("res://scripts/threat_zone_geometry.gd")
const Style = preload("res://scripts/threat_zone_style.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const RuleView = preload("res://scripts/battlefield_rule_view.gd")
const Rules = preload("res://scripts/battlefield_rules/dispatcher.gd")
const Threats = preload("res://scripts/threat_tiles.gd")
const Clock = preload("res://scripts/presentation_clock.gd")
const PassRed = preload("res://scripts/pass_forecast_red_tiles.gd")
const ZoneShader = preload("res://scripts/threat_zone.gdshader")
const SocketShader = preload("res://scripts/threat_rule_socket.gdshader")
const BASE_CONTOUR_CAPACITY := 36
const HATCH_NORMAL := Vector2(-1.0, -2.0) / sqrt(5.0)

var rebuilds: int
var slots: Dictionary
var groups: Array[Dictionary]
var sockets: Dictionary
var _coverage: Dictionary
var _rules_input: Array
var _pixel_scale: float
var _width: float
var _layer_revision: int = -1
var _origin: Vector2
var _by_key: Dictionary
var _alpha: Dictionary
var _tweens: Dictionary
var _selected: Array
var _reduced_motion: bool
var _lift_tile := Vector2i(-1, -1)
var _zone_shaders: Dictionary
var _rule_pulse: RuleHeroPulse

class RuleHeroPulse extends Node2D:
	var inner: PackedVector2Array
	var alpha: float
	var reduced: bool

	func _draw() -> void:
		var fill: float = Threats.hero_fill_alpha(float(Clock.ticks_msec()) / 1000.0, reduced)
		draw_colored_polygon(inner, Color(Palette.BATTLEFIELD_RULE, fill * alpha))

func sync(board: Control) -> void:
	var coverage: Dictionary = board._floor_threat_coverage
	var floor: Dictionary = board._scene_render_layers_by_tile
	var revision: int = board._retained_base_layers_revision
	var floor_changed: bool = revision != _layer_revision
	var coverage_changed: bool = not is_same(coverage, _coverage)
	var next_groups: Array[Dictionary] = groups
	if coverage_changed or floor_changed: next_groups = Geometry.groups(coverage, floor)
	var shown: Dictionary = board.presentation
	var state: Dictionary = board.combat_state
	var rest: Dictionary = shown.get("threats_at_rest", {})
	var instance: Dictionary = Rules.active(state)
	var beats: Array = rest.get(PassRed.BATTLEFIELD_BEAT_FIRED, [])
	var due: bool = beats.any(func(beat: Dictionary) -> bool:
		return beat.get("rule") == instance.get("rule") and beat.get("source") == instance.get("source"))
	var marks: Array = _later_upheaval_marks(state, instance, due)
	var rule_input: Array = [instance.get("rule"), shown.get("umbra_visible_tiles"), due, marks]
	var next_sockets: Dictionary = sockets
	if coverage_changed or floor_changed or _rules_input != rule_input:
		_rules_input = rule_input.duplicate(true)
		next_sockets = _socket_inputs(board, coverage, floor, due, marks)

	_coverage = coverage
	_layer_revision = revision
	var selected: Array = shown.get("isolated_enemy_actor_keys", [])
	var reduced: bool = shown.get("reduced_motion", false)
	if next_groups.is_empty() and next_sockets.is_empty() and slots.is_empty(): return
	var width: float = board._tile_width()
	var pixel_scale: float = board._navigation_zoom / board._default_navigation_zoom_for_viewport()
	var origin: Vector2 = board._board_origin()
	var changed: bool = next_groups != groups or next_sockets != sockets or width != _width or pixel_scale != _pixel_scale or floor_changed
	if changed:
		groups = next_groups
		sockets = next_sockets
		_width = width
		_pixel_scale = pixel_scale
		_origin = origin
		_rebuild(board, floor)
	elif origin != _origin:
		_origin = origin
		for tile: Vector2i in slots: slots[tile].position = _position(tile)
	var pulse_changed: bool = _sync_rule_pulse(board, reduced)
	if selected != _selected or reduced != _reduced_motion or changed or pulse_changed:
		_sync_isolation(board, selected, reduced)
	set_lift_tile(board, board._threat_lift_tile)

# Upheaval's locked marks already exist before the beat is due. Paint
# those authored marks while Pass coverage and hit tests retain their receipts.
static func _later_upheaval_marks(state: Dictionary, instance: Dictionary, due: bool) -> Array:
	if due or instance.get("rule") != "upheaval" or state.get("current_actor", {}).get("kind") != "player": return []
	var marks: Array = instance.get("marks", [])
	if marks.is_empty() or state.get("objective", {}).get("special_type") == "umbral_snare": return []
	return marks if RuleView._engine().combat_outcome(state).is_empty() else []

static func _socket_inputs(board: Control, coverage: Dictionary, floor: Dictionary, due: bool, marks: Array) -> Dictionary:
	var panel: Dictionary = Rules.panel(board.combat_state)
	var rule: String = panel.get("rule", "")
	var icon: String = panel.get("icon", coverage.get("rule_icon", ""))
	if rule.is_empty(): rule = icon
	var result: Dictionary
	for tile: Vector2i in coverage.get("rules", {}):
		if not floor.has(tile): continue
		var alpha: float = 0.0
		for key: String in coverage["owners"][tile]:
			if coverage["layered_keys"].has(key): alpha = maxf(alpha, coverage["key_alphas"][tile][key])
		result[tile] = [rule, icon, due, alpha]
	for tile: Vector2i in marks:
		if floor.has(tile) and board._board_tile_is_visible_to_player(tile) and not result.has(tile):
			result[tile] = [rule, icon, false, 1.0]
	return result

func _position(tile: Vector2i) -> Vector2:
	return _origin + Geometry.center(tile, _width)

func _rebuild(board: Control, floor: Dictionary) -> void:
	rebuilds += 1
	_clear_rule_pulse()
	var previous: Dictionary = slots
	slots = {}
	_by_key.clear()
	var diamond: PackedVector2Array = Geometry.quad(_width)
	var ref_width: float = _width / _pixel_scale
	var zone_materials: Dictionary
	for group: Dictionary in groups:
		var key: String = group["key"]
		var fill: float = Style.fill_alpha(group["tiles"].size())
		var fragments: Dictionary = Geometry.fragments(group, floor, ref_width)
		var stamps: Dictionary
		for tile: Vector2i in fragments:
			var fragment: Dictionary = fragments[tile]
			var inside: bool = fragment.get("inside", false)
			var phase: float = fposmod(Geometry.center(tile, ref_width).dot(HATCH_NORMAL), Style.HATCH_PERIOD_PX)
			var lines: PackedVector4Array = fragment["edges"]
			var signature: Array = [lines, inside, group["keyline"], fill, phase]
			if not zone_materials.has(signature):
				zone_materials[signature] = _zone_material(lines, inside, group["keyline"], fill, phase)
			var paint := Polygon2D.new()
			if inside:
				paint.polygon = diamond
			else:
				var spill: Dictionary = Geometry.clip_spill(diamond, lines, _pixel_scale, group["keyline"])
				var faces: Array[PackedInt32Array] = spill["faces"]
				if faces.is_empty():
					paint.free()
					continue
				paint.polygon = spill["vertices"]
				paint.polygons = faces
			paint.material = zone_materials[signature]
			paint.color.a = fragment["alpha"]
			paint.self_modulate.a = _alpha.get(key, 1.0)
			_slot(floor[tile], previous).add_child(paint)
			stamps[tile] = paint
		_by_key[key] = stamps
	var socket_materials: Dictionary
	for tile: Vector2i in sockets:
		var input: Array = sockets[tile]
		if not socket_materials.has(input): socket_materials[input] = _socket_material(input)
		var slot: Node2D = _slot(floor[tile], previous)
		_add_socket(slot, input, socket_materials[input])
	for tile: Vector2i in previous:
		var retired: Node2D = previous[tile]
		if is_instance_valid(retired):
			retired.hide()
			retired.queue_free()
		if floor.has(tile): board._queue_scene_paint_redraw(tile)
	for tile: Vector2i in slots: place_floor(floor[tile], floor[tile]._layer_slices.canvases)
	# On a coverage-only update the layer plan may have been settled already.
	# Add the dedicated surface boundary on each newly occupied tile.
	for tile: Vector2i in slots:
		if not slots[tile].get_meta("surface_boundary", false): board._queue_scene_paint_redraw(tile)

func _slot(layer: Control, previous: Dictionary) -> Node2D:
	var tile: Vector2i = layer._render_layer_tile
	if slots.has(tile): return slots[tile]
	var slot: Node2D = previous.get(tile)
	previous.erase(tile)
	if not is_instance_valid(slot) or (slot.get_parent() != layer and tile != _lift_tile):
		if is_instance_valid(slot):
			slot.hide()
			slot.queue_free()
		slot = Node2D.new()
		slot.name = "ThreatFloorPaint"
		slot.show_behind_parent = true
		layer.add_child(slot)
	else:
		for child: Node in slot.get_children():
			slot.remove_child(child)
			child.queue_free()
	slot.position = _position(tile)
	slots[tile] = slot
	return slot

func place_floor(layer: Control, slices: Array[Control]) -> void:
	var slot: Node2D = slots.get(layer._render_layer_tile)
	if not is_instance_valid(slot): return
	var painter: Node2D = slot
	if layer._render_layer_tile == _lift_tile and slot.get_parent() != layer:
		painter = slot.get_parent() as Node2D
	if not is_instance_valid(painter) or painter.get_parent() != layer: return
	slot.set_meta("surface_boundary", false)
	for slice: Control in slices:
		if slice._render_slice_ops.size() != 1 or slice._render_slice_ops[0][0] != "_draw_board_surface": continue
		var index: int = slice.get_index() + int(slice.get_index() < painter.get_index())
		if painter.get_index() != index: layer.move_child(painter, index)
		slot.set_meta("surface_boundary", true)
		return

# Move the existing painter, including neighboring spill and rule sockets.
# Its children keep their order, shader coordinates, and isolation state.
func set_lift_tile(board: Control, tile: Vector2i) -> void:
	var target: Node2D = board._targeted_tile_threat
	if not is_instance_valid(target): return
	var former: Node2D = slots.get(_lift_tile)
	if tile != _lift_tile and is_instance_valid(former):
		var old_layer: Control = board._scene_render_layers_by_tile.get(_lift_tile)
		if is_instance_valid(old_layer) and former.get_parent() != old_layer:
			former.reparent(old_layer, false)
			place_floor(old_layer, old_layer._layer_slices.canvases)
	_lift_tile = tile
	var slot: Node2D = slots.get(tile)
	var layer: Control = board._scene_render_layers_by_tile.get(tile)
	if not is_instance_valid(slot) or not is_instance_valid(layer):
		if target.show_behind_parent:
			target.show_behind_parent = false
			board._place_targeted_tile_floor_layer()
		return
	if target.get_parent() == layer and slot.get_parent() == target: return
	# The lift retains the receiving tile's painter depth. It still needs
	# the elemental surface underneath and paths, props, and units above.
	if target.get_parent() != layer: target.reparent(layer, false)
	target.show_behind_parent = true
	if slot.get_parent() != target: slot.reparent(target, false)
	place_floor(layer, layer._layer_slices.canvases)

func _sync_rule_pulse(board: Control, reduced: bool) -> bool:
	var hero: Vector2i = Threats.hero_tile(board.presentation)
	var slot: Node2D = slots.get(hero)
	var owners: Array = _coverage.get("owners", {}).get(hero, [])
	# The parent's rule-only hero pulse depended on the actual coverage.
	# A pending mark alone has a socket. An earlier rule hit can still be
	# in the coverage even when the upcoming beat itself is not yet due.
	var rule_only: bool = owners.has(Threats.RULE_KEY) and owners.all(func(key: String) -> bool:
		return _coverage["layered_keys"].has(key))
	if not is_instance_valid(slot) or not rule_only:
		var removed: bool = is_instance_valid(_rule_pulse)
		_clear_rule_pulse()
		return removed
	var created: bool = not is_instance_valid(_rule_pulse) or _rule_pulse.get_parent() != slot
	if created:
		_clear_rule_pulse()
		_rule_pulse = RuleHeroPulse.new()
		_rule_pulse.name = "RuleHeroPulse"
		_rule_pulse.inner = Threats.geometry(Vector2.ZERO, Geometry.quad(_width))["inner"]
		_rule_pulse.self_modulate.a = _alpha.get(Threats.RULE_KEY, 1.0)
		slot.add_child(_rule_pulse)
	var alpha: float = _coverage["key_alphas"][hero][Threats.RULE_KEY]
	if _rule_pulse.alpha != alpha or _rule_pulse.reduced != reduced:
		_rule_pulse.alpha = alpha
		_rule_pulse.reduced = reduced
		_rule_pulse.queue_redraw()
	return created

func _clear_rule_pulse() -> void:
	if is_instance_valid(_rule_pulse):
		_rule_pulse.hide()
		if _rule_pulse.get_parent() != null: _rule_pulse.get_parent().remove_child(_rule_pulse)
		_rule_pulse.queue_free()
	_rule_pulse = null

func redraw_rule_pulse() -> void:
	if is_instance_valid(_rule_pulse) and not _rule_pulse.reduced:
		_rule_pulse.queue_redraw()

func _sync_isolation(board: Control, selected: Array, reduced: bool) -> void:
	var previous_selection: Array = _selected
	_selected = selected.duplicate()
	_reduced_motion = reduced
	var active: Array = _by_key.keys()
	if is_instance_valid(_rule_pulse): active.append(Threats.RULE_KEY)
	for key: String in _alpha.keys():
		if active.has(key): continue
		_stop_tween(key)
		_alpha.erase(key)
	for key: String in active:
		var target: float = _target_alpha(key, selected)
		if reduced or not _alpha.has(key):
			_stop_tween(key)
			_set_alpha(target, key)
		elif target != _target_alpha(key, previous_selection):
			_stop_tween(key)
			var tween: Tween = board.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tween.tween_method(_set_alpha.bind(key), _alpha[key], target, Style.ISOLATION_SECONDS)
			_tweens[key] = weakref(tween)
			tween.finished.connect(func() -> void: _tweens.erase(key))

static func _target_alpha(key: String, selected: Array) -> float:
	return 1.0 if selected.is_empty() or selected.has(key) else Style.DIM_ALPHA

func _stop_tween(key: String) -> void:
	var reference: WeakRef = _tweens.get(key)
	var tween: Tween = reference.get_ref() if reference != null else null
	if tween != null and tween.is_valid(): tween.kill()
	_tweens.erase(key)

func _set_alpha(value: float, key: String) -> void:
	_alpha[key] = value
	if key == Threats.RULE_KEY and is_instance_valid(_rule_pulse):
		_rule_pulse.self_modulate.a = value
	for stamp: Polygon2D in _by_key.get(key, {}).values():
		if is_instance_valid(stamp): stamp.self_modulate.a = value

func _zone_material(lines: PackedVector4Array, inside: bool, keyline: bool, fill: float, phase: float) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = ZoneShader
	var capacity: int = maxi(BASE_CONTOUR_CAPACITY, lines.size())
	# At very small board fits more than the immediate neighbors can reach a
	# tile. Preserve the full contour even in that projection.
	if capacity > BASE_CONTOUR_CAPACITY:
		if not _zone_shaders.has(capacity):
			var shader := Shader.new()
			shader.code = ZoneShader.code.replace("contour[36]", "contour[%d]" % capacity)
			_zone_shaders[capacity] = shader
		paint.shader = _zone_shaders[capacity]
	var edge_count: int = lines.size()
	lines.resize(capacity)
	var inputs: Dictionary = {
		"contour": lines, "edge_count": edge_count, "inside_zone": inside, "keyline": keyline,
		"hatch_normal": HATCH_NORMAL, "hatch_phase": phase, "pixel_scale": _pixel_scale,
		"fill_alpha": fill, "darken": Style.DARKEN, "hatch_period": Style.HATCH_PERIOD_PX,
		"hatch_duty": Style.HATCH_DUTY, "hatch_alpha_offset": Style.HATCH_ALPHA_OFFSET,
		"inner_depth": Style.INNER_BAND_DEPTH_PX, "inner_alpha": Style.INNER_BAND_ALPHA,
		"rim_width": Style.RIM_WIDTH_PX, "rim_alpha": Style.RIM_ALPHA,
		"keyline_width": Style.KEYLINE_WIDTH_PX, "keyline_alpha": Style.KEYLINE_ALPHA,
		"glow_widths": Style.GLOW_WIDTHS_PX, "glow_alphas": Style.GLOW_ALPHAS,
		"ink_color": Palette.THREAT_INK, "fill_color": Palette.THREAT_FILL,
		"rim_color": Palette.THREAT_RIM, "glow_color": Palette.THREAT_GLOW,
	}
	for parameter: String in inputs: paint.set_shader_parameter(parameter, inputs[parameter])
	return paint

func _socket_material(input: Array) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = SocketShader
	var strength: float = input[3] * (1.0 if input[2] else Style.SOCKET_NOT_DUE_ALPHA)
	paint.set_shader_parameter("half_size", Vector2(_width * 0.5, _width * 0.25) * Style.SOCKET_SCALE)
	paint.set_shader_parameter("soft_edge", Style.SOCKET_SOFT_EDGE_PX * _pixel_scale)
	paint.set_shader_parameter("ring_width", Style.SOCKET_RING_WIDTH_PX * _pixel_scale)
	paint.set_shader_parameter("socket_alpha", Style.SOCKET_ALPHA * strength)
	paint.set_shader_parameter("ring_alpha", Style.SOCKET_RING_ALPHA * strength)
	paint.set_shader_parameter("ink_color", Palette.THREAT_INK)
	paint.set_shader_parameter("ring_color", Style.rule_tint(input[0]))
	return paint

func _add_socket(slot: Node2D, input: Array, paint: ShaderMaterial) -> void:
	var socket := Polygon2D.new()
	socket.name = "RuleSocket"
	# The containing floor quad clips even the feathered socket edge.
	socket.polygon = Geometry.quad(_width)
	socket.material = paint
	slot.add_child(socket)
	var icon: Texture2D = Icons.icon_texture(input[1])
	if icon == null: return
	var sprite := Sprite2D.new()
	sprite.name = "RuleSocketIcon"
	sprite.texture = icon
	sprite.scale = Vector2.ONE * (Style.SOCKET_ICON_PX * _pixel_scale) / icon.get_size()
	sprite.self_modulate.a = input[3] * (1.0 if input[2] else Style.ICON_NOT_DUE_ALPHA)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	slot.add_child(sprite)
