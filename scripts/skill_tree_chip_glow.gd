extends Control

const Palette = preload("res://scripts/ui_palette.gd")
const Frame = preload("res://scripts/ui_gilded_frame.gd")
const Typography = preload("res://scripts/ui_typography.gd")

var _strength: float

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func present(strength: float) -> void:
	if is_equal_approx(_strength, strength): return
	_strength = strength
	visible = strength > 0.0
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	Frame.draw_glow(self, rect, Color(Palette.EMBER, 0.6 * _strength), 14.0, size.y * 0.5)
	var r: float = (size.y - 2.0) * 0.5
	var left := Vector2(r + 1.0, size.y * 0.5)
	var right := Vector2(size.x - left.x, left.y)
	var width: float = Typography.scaled_value(self, 2.0)
	var tint := Color(Palette.EMBER, _strength)
	draw_arc(left, r, PI * 0.5, PI * 1.5, 32, tint, width, true)
	draw_arc(right, r, -PI * 0.5, PI * 0.5, 32, tint, width, true)
	for direction: float in [-1.0, 1.0]:
		draw_line(left + Vector2(0, r * direction), right + Vector2(0, r * direction), tint, width, true)
