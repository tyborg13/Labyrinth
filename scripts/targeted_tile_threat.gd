extends Node2D

## atk-09 target outline and input-transparent lift host. A target with
## retained floor paint keeps its original scene depth, including sockets
## and spill from other tiles. The standalone outline follows the border.
const Slices = preload("res://scripts/board_layer_slices.gd")
const Isolation = preload("res://scripts/board_threat_isolation.gd")
const Threats = preload("res://scripts/threat_tiles.gd")

var tile := Vector2i(-1, -1)
var _paint: Dictionary = {}
var _isolated: Array = []

func _init() -> void:
	name = "TargetedTileThreat"
	visible = false

# shown: the targeted-tile border is on this tile.
func present(board: Control, next_tile: Vector2i, shown: bool) -> void:
	var paint: Dictionary = Slices.threat_paint(board, next_tile, {}, PackedVector2Array(), true) if shown and next_tile.x >= 0 else {}
	var isolated: Array = board.presentation.get("isolated_enemy_actor_keys", [])
	var changed: bool = paint != _paint or next_tile != tile or isolated != _isolated
	_isolated = isolated
	tile = next_tile
	_paint = paint
	visible = not paint.is_empty() or (shown and board._threat_floor != null and board._threat_floor.slots.has(next_tile))
	if changed: queue_redraw()

func has_pulsing_fill() -> bool:
	return bool(_paint.get("hero", false))

func _draw() -> void:
	if _paint.is_empty(): return
	Threats.draw_tile_outline(self, _paint, _isolated, Isolation.DIM_ALPHA)
