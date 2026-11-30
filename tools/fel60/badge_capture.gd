extends "res://scripts/combat_board_view.gd"

## Draw the production badge painters on a canvas with the live board's layout.
## Retain each submitted badge's actual numeral and both tooltip hit regions.
signal sampled(badges: Array[Dictionary])

var mark_kind: String = ""
var source_index: int = 0
var _badges: Array[Dictionary]
var _badge_index: Dictionary

func _ready() -> void:
	set_process(false)
	set_physics_process(false)

func _draw() -> void:
	if mark_kind.is_empty(): return
	var badges: Array[Dictionary]
	_badges = badges
	_badge_index = {}
	_tooltip_regions.clear()
	_tile_tooltip_regions.clear()
	if mark_kind == "meteorfall":
		_draw_meteor_mark_badges(false)
	else:
		_draw_isolated_mechanic_badges(mark_kind, combat_state["enemies"][source_index])
	mark_kind = ""
	sampled.emit.call_deferred(_badges)

func _register_tile_tooltip(rect: Rect2, tooltip: String, tile: Vector2i, detail_key: String = "", display_tooltip: String = "") -> void:
	super._register_tile_tooltip(rect, tooltip, tile, detail_key, display_tooltip)
	if not _badge_index.has(tile):
		_badge_index[tile] = _badges.size()
		_badges.append({"anchor": [tile.x, tile.y], "number": "", "tooltip": tooltip, "hover_regions": 0})
	_badges[_badge_index[tile]]["hover_regions"] += 1

func _draw_tile_damage_numeral(font: Font, baseline: Vector2, value: String, width: float, font_size: int, fill: Color, outline: Color, outline_size: float, centered: bool = false) -> void:
	super._draw_tile_damage_numeral(font, baseline, value, width, font_size, fill, outline, outline_size, centered)
	_badges.back()["number"] = value
