extends "res://scripts/combat_board_view.gd"
## Inspect the live body painter without requiring a window server.

var record_texture: bool = false
var paint: Array[Dictionary]

func _draw_texture_rect_with_umbra_clip(texture: Texture2D, rect: Rect2, tint: Color, clip: Dictionary, profile: int = 0) -> void:
	if record_texture:
		paint.append({"texture": texture, "rect": rect, "tint": tint, "clip": clip, "profile": profile})
		return
	super._draw_texture_rect_with_umbra_clip(texture, rect, tint, clip, profile)
