extends Node2D
## Keep Rubble paint in the ground stack between the field and its depth passes.

const Field = preload("res://scripts/board_pixel_surface_field.gd")
const Art = preload("res://scripts/board_surface_presentation.gd")
const Painting = preload("res://scripts/board_surface_rubble_layer.gd")

var paintings: Dictionary = {}

func present(board: Control, field: Field) -> void:
	var shown: Dictionary = board.get("presentation")
	var events: Array = shown.get("surface_feedback_events", [])
	var frames: Dictionary = shown.get("throw_surface_frames", shown.get("combat_feel_surface_frames", {}))
	var alphas: Dictionary = {}
	if field.has_rubble:
		for tile: Vector2i in field.tiles:
			if Field.tile_kind(field.tiles[tile], Field.RUBBLE):
				alphas[tile] = 1.0
	var leaving: Dictionary = {}
	for event: Variant in events:
		if event is Dictionary and event.get("break_surface", "") == "rubble":
			var tile: Vector2i = event.get("tile", Vector2i(-1, -1))
			if tile.x >= 0 and tile.y >= 0: leaving[tile] = true
	for tile: Vector2i in frames:
		leaving[tile] = true
	for tile: Vector2i in leaving:
		# A break frame can outlive a smaller board; never fade a painting off its edge.
		if alphas.has(tile) or not board._rendered_tiles_in_draw_order().has(tile): continue
		if not board._board_tile_is_visible_to_player(tile): continue
		var frame: Dictionary = frames.get(tile, {})
		var alpha: float = Art.leaving_alpha(tile, "rubble", frame.get("events", events),
			float(frame.get("progress", shown.get("surface_feedback_progress", 0.0))))
		if alpha > 0.0: alphas[tile] = alpha

	for tile: Vector2i in paintings.keys():
		if alphas.has(tile): continue
		var painting: Painting = paintings[tile]
		painting.hide()
		painting.queue_free()
		paintings.erase(tile)
	if alphas.is_empty(): return
	var width: float = board._tile_width()
	for tile: Vector2i in alphas:
		var painting: Painting = paintings.get(tile)
		if painting == null:
			painting = Painting.new()
			painting.name = "SurfaceRubble"
			painting.material = board.material
			add_child(painting, true)
			paintings[tile] = painting
		painting.configure(tile, board._tile_center(tile), width)
		painting.modulate.a = alphas[tile]
