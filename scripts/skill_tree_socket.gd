extends "res://scripts/ui_socket.gd"

# Skill states keep the shared medallion's painted ring, focus glow and pin.
# The legacy demo socket carries a darkened icon, lock badge and Full game caption.
const FOCUS_RING_OFFSET := 17.0
const FOCUS_RING_WIDTH := 1.5
const FOCUS_DASH := 3.0
const FOCUS_GAP := 4.0
const LOCKED_RING_SATURATION := 0.15
const LOCKED_RING_BRIGHTNESS := 0.55

var _demo_caption: Label

var radius: float
var color: Color
var has_ranks: bool
var cold: bool
var demo_locked: bool
var _rank: int
var _light: float
var _icon_saturation: float
var _dim: float = 1.0
var _next_arc: float = 0.0
var _skill_icon_material: ShaderMaterial
var _muted_ring: bool
var navigation_focus: bool:
	set(value):
		if navigation_focus == value: return
		navigation_focus = value
		if has_focus(): queue_redraw()

func shows_navigation_focus() -> bool:
	return navigation_focus and interactive and has_focus()

func fade_next_arc(amount: float) -> void:
	_next_arc = amount
	queue_redraw()

func present_rank(rank: int, light: float, gone_cold: bool, confirming: bool, lock_reason: String, muted_ring: bool = false) -> void:
	_next_arc = 0.0
	_rank = rank
	_light = light
	cold = gone_cold
	demo_locked = not lock_reason.is_empty()
	if demo_locked and _demo_caption == null:
		_demo_caption = Label.new()
		_demo_caption.name = "DemoKeystoneCaption"
		_demo_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_demo_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Typography.apply_spaced_eyebrow(_demo_caption, 14, 3.0, Palette.TEXT_3)
		add_child(_demo_caption)
		_demo_caption.position = Vector2(-40.0, radius * 2.0 + 6.0)
		_demo_caption.size = Vector2(radius * 2.0 + 80.0, 20.0)
	if _demo_caption != null:
		_demo_caption.text = lock_reason
		_demo_caption.visible = demo_locked
	_dim = 0.45 if confirming and rank == 0 else 1.0
	self_modulate = Color.WHITE.darkened(1.0 - _dim)
	_muted_ring = muted_ring
	_ring.material = Surface.socket_material(LOCKED_RING_SATURATION) if muted_ring else null
	var ring_brightness: float = _dim * (LOCKED_RING_BRIGHTNESS if muted_ring else 1.0)
	_ring.self_modulate = Color.WHITE.darkened(1.0 - ring_brightness)
	_icon_saturation = lerpf(0.15, 1.0, light)
	var opacity: float = lerpf(0.18 if cold or demo_locked else 0.42, 1.0, light)
	var brightness: float = lerpf(0.8, 1.0, light) * _dim
	_icon.modulate = Color(Color.WHITE.darkened(1.0 - brightness), opacity)
	queue_redraw()

func _update_icon_material() -> void:
	if _skill_icon_material == null:
		_skill_icon_material = Surface.socket_material().duplicate()
		_icon.material = _skill_icon_material
	_skill_icon_material.set_shader_parameter("saturation", _icon_saturation)

func _draw() -> void:
	super._draw()
	if _muted_ring:
		_ring.modulate = Color(Color.WHITE, _ring.modulate.a)
	var center: Vector2 = size * 0.5
	if shows_navigation_focus(): _draw_navigation_focus(center)
	if _light > 0.0:
		draw_arc(center, radius, 0.0, TAU, 64, Color(color, _light), 2.5, true)
	if demo_locked:
		_draw_lock_badge(center + Vector2.from_angle(PI * 0.25) * radius)
	if not has_ranks: return
	for index: int in range(3):
		var start: float = deg_to_rad(-141.0 + index * 36.0)
		var end: float = start + deg_to_rad(30.0)
		var arc_radius: float = radius + 11.0
		var active: float = _light if index < _rank else 0.0
		if index == _rank: active = _next_arc
		var tint: Color = Palette.LINE.lerp(color, active)
		draw_arc(center, arc_radius, start, end, 12, tint, 4.0, true)
		draw_circle(center + Vector2.from_angle(start) * arc_radius, 2.0, tint, true, -1.0, true)
		draw_circle(center + Vector2.from_angle(end) * arc_radius, 2.0, tint, true, -1.0, true)


func _draw_navigation_focus(center: Vector2) -> void:
	var ring_radius: float = radius + FOCUS_RING_OFFSET
	var length: float = TAU * ring_radius
	for dash: int in floori(length / (FOCUS_DASH + FOCUS_GAP)):
		var start: float = dash * (FOCUS_DASH + FOCUS_GAP) / ring_radius
		draw_arc(center, ring_radius, start, start + FOCUS_DASH / ring_radius, 3, Palette.GOLD_BRIGHT, FOCUS_RING_WIDTH, true)

func _draw_lock_badge(center: Vector2) -> void:
	draw_circle(center, 7.2, Palette.INK_0, true, -1.0, true)
	draw_arc(center, 7.0, 0.0, TAU, 20, Palette.TEXT_3, 1.8, true)
	var corner: Vector2 = center + Vector2(-3.5, -0.5)
	draw_polyline(PackedVector2Array([
		corner, corner + Vector2(7, 0), corner + Vector2(7, 5),
		corner + Vector2(0, 5), corner,
	]), Palette.TEXT_3, 1.7, true)
	draw_arc(center + Vector2(0.0, -0.5), 3.5, PI, TAU, 14, Palette.TEXT_3, 1.7, true)
