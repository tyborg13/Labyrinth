extends "res://scripts/combat_board_view.gd"
## Switch only actor clearance so all other production geometry and solver inputs match.

var release_clearance: bool = false

func _enemy_hud_actor_clear_rect(unit: Dictionary, center: Vector2) -> Rect2:
	if release_clearance:
		return _release_actor_clear_rect(unit, center)
	return super._enemy_hud_actor_clear_rect(unit, center)

# Verbatim from 4936e0cae, apart from the function name.
func _release_actor_clear_rect(unit: Dictionary, center: Vector2) -> Rect2:
	# A stable rest texture keeps clearance independent of animation phase.
	var zekarion: Node = _zekarion_rear_hud_renderer(unit)
	if zekarion != null:
		return _enemy_hud_texture_clear_rect(_unit_rear_textures["zekarion"],
			_unit_draw_rect_for_center(unit, center), zekarion.get("mirrored"))
	var rear: Node = _enemy_hud_rear_renderer(unit)
	if rear != null:
		var unit_type: String = unit["type"]
		var texture: Texture2D = _unit_rear_textures.get(unit_type)
		if texture != null:
			var draw_rect: Rect2 = _unit_draw_rect_for_texture(unit, center, texture)
			draw_rect.size *= _tharokh_board_scale(unit)
			var mirrored: bool = rear.get("mirrored")
			var anchor: Vector2 = ActorPresentation.floor_anchor(unit_type, "rear", mirrored)
			draw_rect.position = center - anchor * draw_rect.size / ActorPresentation.SOURCE_SIZE
			return _enemy_hud_texture_clear_rect(texture, draw_rect, mirrored)
	var texture: Texture2D = _unit_hud_anchor_texture(unit)
	if unit.get("type") == "tharokh":
		return _enemy_hud_texture_clear_rect(texture, _unit_draw_rect_for_center(unit, center))
	return _enemy_hud_texture_clear_rect(texture, _unit_draw_rect_for_texture(unit, center, texture))
