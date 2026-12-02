extends Control

signal socket_hovered(id: String)
signal socket_exited(id: String)
signal socket_focused(id: String)
signal socket_pressed(id: String)

const Skills = preload("res://scripts/skill_tree_library.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Surface = preload("res://scripts/ui_component_surface.gd")
const SkillSocket = preload("res://scripts/skill_tree_socket.gd")
const InputRouter = preload("res://scripts/input_router.gd")
const VIEW_BOX := Vector2(960, 860)
const CENTER := VIEW_BOX * 0.5
const EDGE := "reavers_edge"
const KINDS = ["dial", "twist", "mastery"]
const ORBIT = {"dial": 140.0, "twist": 232.0, "mastery": 318.0}
const SOCKET_RADIUS = {"edge": 46.0, "dial": 31.0, "twist": 31.0, "mastery": 39.0}
const PLATE_RADIUS := 380.0
const LABEL_ANCHOR_RADIUS := PLATE_RADIUS + 14.0
const PLATE_TEXTURE: Texture2D = preload("res://assets/art/ui/skill_tree/plate.png")
const COLORS = {
	"fire": 0xd9623fff, "lightning": 0xcfb347ff, "air": 0x72bea5ff,
	"earth": 0x89a15bff, "light": 0xe6c56cff, "ice": 0x5fa7d8ff,
	"plate_edge": 0x0c0907ff, "engraving": 0x2e251dff,
	"groove": 0x2f261eff, "channel": 0x0d0a08ff,
}
const CORE_SHADER := """
shader_type canvas_item;
uniform float flare = 1.0;
void fragment() {
	COLOR.a *= flare;
}
"""
const MOTION_MOTE: Texture2D = preload("res://assets/art/effects/relic_acquisition_mote.png")
const MOTE_SIZE := 18.0 # Existing relic acquisition mote size.
const BREATH_SECONDS := 2.4
const DIM := 0.45

var sockets: Dictionary = {}
var centers: Dictionary = {EDGE: CENTER}
var _segments: Dictionary = {}
var _paths: Array = Skills.paths()
var _stage := Control.new()
var _core_layer := Control.new()
var _lines := Control.new()
var _rims := Control.new()
var _flight := Control.new()
var _labels := Control.new()
var _core: GradientTexture2D
var _halos: Dictionary = {}
var _learned: Dictionary = {}
var _available: Dictionary = {}
var _locked: Dictionary = {}
var _navigation_focus: bool
var _lit: Dictionary = {}
var _confirming := false
var _reduced := false
var _breath := 0.0
var _travels: Dictionary = {}
var _core_material := ShaderMaterial.new()

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer: Control in [_stage, _core_layer, _lines, _rims, _flight, _labels]:
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.size = VIEW_BOX
	add_child(_stage)
	_stage.draw.connect(_draw_plate)
	_stage.add_child(_core_layer)
	_core_layer.draw.connect(_draw_core)
	var shader := Shader.new()
	shader.code = CORE_SHADER
	_core_material.shader = shader
	_core_layer.material = _core_material
	_stage.add_child(_lines)
	_lines.draw.connect(_draw_channels)
	_core = _radial([Color(Palette.GOLD_BRIGHT, 0.55), Color(Palette.EMBER, 0.0)], [0.0, 1.0])
	_add_socket(EDGE, "edge")
	for path: Dictionary in _paths:
		var direction := Vector2.from_angle(deg_to_rad(float(path["angle"])))
		var inner: float = SOCKET_RADIUS.edge + 8.0
		for kind: String in KINDS:
			var id: String = _path_skill(path["id"], kind)
			var orbit: float = ORBIT[kind]
			var radius: float = SOCKET_RADIUS[kind]
			centers[id] = CENTER + direction * orbit
			_segments[id] = [CENTER + direction * inner, CENTER + direction * (orbit - radius)]
			_add_socket(id, kind)
			inner = orbit + radius
		_add_path_label(path, direction)
	_stage.add_child(_labels)
	_stage.add_child(_rims)
	_rims.draw.connect(_draw_available_rims)
	_stage.add_child(_flight)
	_flight.draw.connect(_draw_travels)
	resized.connect(_fit)
	resized.connect(queue_redraw)
	visibility_changed.connect(_update_rim_processing)
	set_process(false)

static func skill_color(id: String) -> Color:
	var path: Variant = Skills.definitions()[id]["path"]
	return Palette.GOLD if path == null else Color.hex(COLORS[path])

static func _path_skill(path: String, kind: String) -> String:
	for id: String in Skills.definitions():
		var definition: Dictionary = Skills.definitions()[id]
		if definition["path"] == path and definition["kind"] == kind:
			return id
	return ""

func _add_socket(id: String, kind: String) -> void:
	var socket := SkillSocket.new()
	socket.name = "Skill_%s" % id
	socket.radius = SOCKET_RADIUS[kind]
	socket.socket_size = socket.radius * 2.0
	socket.color = skill_color(id)
	socket.has_ranks = kind == "dial" or kind == "edge"
	socket.setup(Icons.icon_texture(Skills.icon_key(id)), Skills.display_name(id))
	socket.mouse_entered.connect(socket_hovered.emit.bind(id))
	socket.mouse_exited.connect(socket_exited.emit.bind(id))
	socket.focus_entered.connect(socket_focused.emit.bind(id))
	socket.pressed.connect(socket_pressed.emit.bind(id))
	_stage.add_child(socket)
	sockets[id] = socket
	_halos[id] = Surface.radial_texture(Color(socket.color, 0.32))

func _add_path_label(path: Dictionary, direction: Vector2) -> void:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = str(path["name"]).to_upper()
	Typography.apply_spaced_eyebrow(label, 17, 3.0, Color(Color.hex(COLORS[path["id"]]), 0.9))
	label.resized.connect(_place_path_label.bind(label, direction))
	_labels.add_child(label)
	_place_path_label(label, direction)

func _place_path_label(label: Label, direction: Vector2) -> void:
	# SVG y is the baseline, and x is the start, end or middle anchor.
	var anchor: Vector2 = CENTER + direction * LABEL_ANCHOR_RADIUS
	if absf(direction.x) <= 0.3:
		anchor.x -= label.size.x * 0.5
		if direction.y > 0.0: anchor.y += 12.0
	else:
		anchor.y += 6.0
		if direction.x < 0.0: anchor.x -= label.size.x
	anchor.y -= label.get_theme_font("font").get_ascent(17)
	label.position = anchor

func _fit() -> void:
	var scale_to_fit: float = minf(size.x / VIEW_BOX.x, size.y / VIEW_BOX.y)
	_stage.scale = Vector2.ONE * scale_to_fit
	_stage.position = (size - VIEW_BOX * scale_to_fit) * 0.5
	for id: String in sockets:
		var socket: Control = sockets[id]
		# Socket is laid out in viewBox units before the parent fit transform.
		socket.socket_size = socket.radius * 2.0 / Typography.ui_scale(socket)
		socket.size = Vector2.ONE * socket.radius * 2.0
		socket.position = centers[id] - socket.size * 0.5

func _input(event: InputEvent) -> void:
	var navigation: bool = _navigation_focus
	if event is InputEventKey or event is InputEventAction:
		if event.is_pressed(): navigation = true
	elif InputRouter.is_controller_event(event):
		if InputRouter.default_controller_activity(event): navigation = true
	elif event is InputEventMouseMotion:
		if not event.relative.is_zero_approx(): navigation = false
	elif event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.is_pressed(): navigation = false
	if navigation == _navigation_focus: return
	_navigation_focus = navigation
	for socket: Button in sockets.values():
		socket.navigation_focus = navigation

func present(ranks: Dictionary, available: Dictionary, locked: Dictionary, confirming: bool, reduced: bool, pinned: String) -> void:
	_learned = ranks
	_available = available
	_locked = locked
	if _confirming != confirming:
		_confirming = confirming
		_stage.queue_redraw()
		queue_redraw()
	_reduced = reduced
	_labels.modulate = Color.WHITE.darkened(1.0 - DIM) if confirming else Color.WHITE
	var mastery: String = Skills.chosen_mastery(ranks)
	_lit.clear()
	for id: String in sockets:
		var rank: int = Skills.rank(ranks, id)
		_lit[id] = 1.0 if rank > 0 else 0.0
		var socket: Button = sockets[id]
		socket.interactive = not confirming
		socket.selected = pinned == id
		socket.present_rank(rank, _lit[id], not mastery.is_empty() and id != mastery and Skills.definitions()[id]["kind"] == "mastery", confirming, str(_locked.get(id, "")), id != EDGE and rank == 0 and not available.has(id))
	_lines.queue_redraw()
	_rims.queue_redraw()
	_update_rim_processing()

func _update_rim_processing() -> void:
	set_process(is_visible_in_tree() and not _reduced and not _available.is_empty())

func set_motion(fades: Dictionary, travels: Dictionary, flare: float) -> void:
	_travels = travels
	_core_material.set_shader_parameter("flare", flare)
	for id: String in fades:
		_lit[id] = fades[id]
		var socket: Button = sockets[id]
		var before_rank: int = Skills.rank(_learned, id)
		socket.present_rank(before_rank, _lit[id], socket.cold, _confirming, str(_locked.get(id, "")))
	_lines.queue_redraw()
	_flight.queue_redraw()

func fade_learned_rank(id: String, amount: float) -> void:
	var socket: Button = sockets[id]
	var old_rank: int = Skills.rank(_learned, id)
	_lit[id] = 1.0 if old_rank > 0 else amount
	socket.present_rank(old_rank, _lit[id], false, false, "")
	socket.fade_next_arc(amount)
	_lines.queue_redraw()

func clear_motion() -> void:
	_travels.clear()
	_core_material.set_shader_parameter("flare", 1.0)
	_flight.queue_redraw()

func pin(id: String) -> void:
	for key: String in sockets:
		var socket: Button = sockets[key]
		if socket.selected != (key == id):
			socket.selected = key == id

func nearest(id: String, direction: Vector2) -> String:
	var origin: Vector2 = centers[id]
	var best_distance: float = INF
	var target: String = ""
	for candidate: String in sockets:
		if candidate == id: continue
		var offset: Vector2 = centers[candidate] - origin
		var forward: float = offset.dot(direction)
		if forward <= 0.0 or forward + 0.001 < absf(offset.cross(direction)): continue
		var distance: float = offset.length_squared()
		if distance < best_distance - 0.001:
			best_distance = distance
			target = candidate
	return target

func _process(delta: float) -> void:
	_breath = fposmod(_breath + delta, BREATH_SECONDS)
	_rims.queue_redraw()

func _draw() -> void:
	var tint: Color = Color.WHITE.darkened(1.0 - DIM) if _confirming else Color.WHITE
	Surface.draw_plate(self, Rect2(Vector2.ZERO, size), Palette.INK_1 * tint, Color.hex(COLORS.plate_edge) * tint, 2.0, Color(Palette.GOLD_DIM, 0.42) * tint)

func _draw_plate() -> void:
	var tint := Color.WHITE if not _confirming else Color.WHITE.darkened(1.0 - DIM)
	_disc(_stage, PLATE_TEXTURE, CENTER, PLATE_RADIUS, tint)
	var engraving: Color = Color.hex(COLORS.engraving) * tint
	for radius: float in [ORBIT.dial, ORBIT.twist]:
		_stage.draw_arc(CENTER, radius, 0, TAU, 128, engraving, 1.2, true)
	var radius: float = ORBIT.mastery
	for step: int in range(ceili(TAU * radius / 8.0)):
		var start: float = step * 8.0 / radius
		_stage.draw_arc(CENTER, radius, start, minf(start + 2.0 / radius, TAU), 3, engraving, 1.2, true)

func _draw_core() -> void:
	_disc(_core_layer, _core, CENTER, 110.0, Color.WHITE)

func _draw_channels() -> void:
	var tint := Color.WHITE if not _confirming else Color.WHITE.darkened(1.0 - DIM)
	for id: String in _segments:
		var segment: Array = _segments[id]
		var lit: float = _lit.get(id, 0.0)
		_round_line(_lines, segment[0], segment[1], Color.hex(COLORS.groove) * tint, 9.0)
		_round_line(_lines, segment[0], segment[1], Color.hex(COLORS.channel) * tint, 3.0)
		if lit > 0.0:
			var color: Color = skill_color(id)
			_soft_line(_lines, segment[0], segment[1], color, lit)
	for id: String in sockets:
		var lit: float = _lit.get(id, 0.0)
		if lit > 0.0:
			_disc(_lines, _halos[id], centers[id], sockets[id].radius + 16.0, Color(1.0, 1.0, 1.0, lit))

func _draw_available_rims() -> void:
	var alpha: float = 0.7 if _reduced else 0.65 + 0.30 * sin(_breath / BREATH_SECONDS * TAU)
	if _confirming: alpha *= DIM
	for id: String in _available:
		_rims.draw_arc(centers[id], sockets[id].radius + 4.0, 0, TAU, 48, Color(skill_color(id), alpha), 2.0, true)

func _draw_travels() -> void:
	for id: String in _travels:
		var amount: float = _travels[id]
		var point: Vector2 = CENTER.lerp(centers[id], absf(amount))
		if amount < 0.0:
			_disc(_flight, MOTION_MOTE, point, MOTE_SIZE * 0.5, Color.WHITE)
		else:
			var start: Vector2 = CENTER.lerp(centers[id], maxf(0.0, amount - 0.18))
			_soft_line(_flight, start, point, skill_color(id), 1.0)

static func _radial(colors: PackedColorArray, offsets: PackedFloat32Array) -> Texture2D:
	var gradient := Gradient.new()
	gradient.colors = colors
	gradient.offsets = offsets
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	if colors[0].a == 1.0:
		var image := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
		var origin := Vector2(128, 128)
		for y: int in image.get_height():
			for x: int in image.get_width():
				var distance: float = Vector2(x + 0.5, y + 0.5).distance_to(origin)
				var alpha: float = clampf(128.5 - distance, 0.0, 1.0)
				image.set_pixel(x, y, Color(gradient.sample(minf(distance / 128.0, 1.0)), alpha))
		return ImageTexture.create_from_image(image)
	return texture

static func _disc(canvas: CanvasItem, texture: Texture2D, center: Vector2, radius: float, tint: Color) -> void:
	canvas.draw_texture_rect(texture, Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, tint)

static func _round_line(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color, width: float) -> void:
	canvas.draw_line(from, to, color, width, true)
	canvas.draw_circle(from, width * 0.5, color, true, -1.0, true)
	canvas.draw_circle(to, width * 0.5, color, true, -1.0, true)

static func _soft_line(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color, alpha: float) -> void:
	_round_line(canvas, from, to, Color(color, 0.09 * alpha), 15.5)
	_round_line(canvas, from, to, Color(color, 0.18 * alpha), 9.5)
	_round_line(canvas, from, to, Color(color, alpha), 3.5)
