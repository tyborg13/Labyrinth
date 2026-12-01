extends Node2D

## Retain a single world-texture draw until the tile geometry changes.
const SurfaceArt = preload("res://scripts/board_surface_presentation.gd")

var texture: Texture2D
var _tile: Vector2i
var _center: Vector2
var _width: float = -1.0

func configure(tile: Vector2i, center: Vector2, width: float) -> void:
	if tile == _tile and center == _center and width == _width:
		return
	if texture == null or tile != _tile:
		texture = SurfaceArt.rubble_texture(tile)
	_tile = tile
	_center = center
	_width = width
	queue_redraw()

func _draw() -> void:
	# The world treatment samples board-local coordinates.
	SurfaceArt.draw_rubble_texture(self, texture, _center, _width)
