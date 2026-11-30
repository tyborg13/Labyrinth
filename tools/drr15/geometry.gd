extends "../drr07/fight.gd"

const Actor = preload("res://scripts/actor_presentation.gd")
const Geometry = preload("../drr05/geometry.gd")

func _capture() -> Dictionary:
	var board: Control = _scene.get("board_view")
	var actor: Dictionary = {}
	for unit: Dictionary in board.call("_visible_units"):
		if unit["type"] == "zekarion":
			actor = unit
			break
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var center: Vector2 = board.call("_unit_center", actor)
	var rect: Rect2 = board.call("_unit_draw_rect", actor)
	var source_scale: float = board.call("source_pixel_scale_for_type", "zekarion")
	var scale: float = transform.basis_xform(Vector2(source_scale, 0)).x
	var draw_scale: float = transform.basis_xform(Vector2(rect.size.x / Actor.SOURCE_SIZE, 0)).x
	var renderer: Node = board.call("unit_cutout_renderer", actor)
	var anchor: Vector2 = Actor.floor_anchor("zekarion", renderer.get("facing"), renderer.get("mirrored"))
	var registered_center: Vector2 = transform * (rect.position + anchor * rect.size / Actor.SOURCE_SIZE)
	return {"frames": 1, "center": Geometry.pair(transform * center),
		"scale": scale, "draw_scale": draw_scale, "centroid_error": registered_center.distance_to(transform * center),
		"diamond": Geometry.diamond(board, actor, actor["pos"], transform)}
