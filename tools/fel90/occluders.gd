extends RefCounted
## Use the production occlusion roster, body rectangles and alpha bounds.

const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const MOUND_REST_SCALE := 1.0

var _rows: Array[Dictionary]
var _rank: Dictionary
var _floor: Dictionary
var missing_bounds: Array[String]

func take(board: Control) -> void:
	_rows.clear()
	_rank.clear()
	missing_bounds.clear()
	_floor = board._scene_render_layers_by_tile
	var transform: Transform2D = board.get_global_transform_with_canvas()
	var rings: Node = board._occlusion_silhouettes
	var masks: RefCounted = rings.alpha_masks
	for source: Dictionary in rings.current_sources():
		var kind: String = source["kind"]
		var tile: Vector2i = source["tile"]
		if kind not in ["unit", "attack_body", "prop", "attack_prop", "terrain"] or not _floor.has(tile): continue
		var unit: bool = kind in ["unit", "attack_body"]
		var key: String = source.get("key", "")
		var rect: Rect2
		if unit:
			rect = board._action_caption_body_rect(source["data"])
		else:
			var geometry: Dictionary = Sources.static_content_geometry(board, source, masks)
			var mask: Dictionary = geometry.get("mask", {})
			if mask.is_empty(): mask = masks.mask_for(geometry)
			rect = Alpha.opaque_bounds(geometry.merged({"mask": mask}, true))
		if not rect.has_area():
			missing_bounds.append(key if not key.is_empty() else "%s@%s" % [source.get("prop_kind", kind), tile])
			continue
		_rows.append({"rect": transform * rect, "layer": _floor[tile].get_index(), "unit": unit, "key": key})
	# The outline privacy pass omits burrow mounds, but the body pass can draw
	# one for an actor that is still visible.
	for actor: Dictionary in board._visible_units():
		if not actor.get("burrowed", false): continue
		var tile: Vector2i = board._scene_render_tile_for_unit(actor)
		if not _floor.has(tile): continue
		var mound: CanvasTexture = board.BurrowView.mound_texture()
		if mound == null: continue
		var box: Rect2 = board.BurrowView.mound_draw_rect(board, actor["pos"], mound, MOUND_REST_SCALE)
		var rect: Rect2 = board._texture_used_draw_rect(mound.diffuse_texture, box)
		if rect.has_area():
			_rows.append({"rect": transform * rect, "layer": _floor[tile].get_index(), "unit": true, "key": actor["key"]})
	_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["layer"] < b["layer"] if a["layer"] != b["layer"] else int(a["unit"]) < int(b["unit"]))
	for i: int in _rows.size():
		if _rows[i]["unit"]: _rank[_rows[i]["key"]] = i

func in_front_of_layer(layer: int, same_tile: bool) -> Array[Rect2]:
	var result: Array[Rect2]
	for row: Dictionary in _rows:
		if row["layer"] > layer or (same_tile and row["layer"] == layer): result.append(row["rect"])
	return result

func at_floor(tile: Vector2i) -> Array[Rect2]:
	return in_front_of_layer(_floor[tile].get_index(), true)

func source_rect(key: String) -> Rect2:
	return _rows[_rank[key]]["rect"] if _rank.has(key) else Rect2()

func props_in_front_of_source(key: String) -> Array[Rect2]:
	var result: Array[Rect2]
	if not _rank.has(key): return result
	for i: int in range(int(_rank[key]) + 1, _rows.size()):
		if not _rows[i]["unit"]: result.append(_rows[i]["rect"])
	return result
