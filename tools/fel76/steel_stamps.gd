extends RefCounted
## The neutral floor contact is a retained atlas stamp, independent of StrikeTrailLight.
const Burst = preload("res://scripts/tile_burst_fx.gd")

static func active(board: Control, tile: Vector2i) -> Array[CanvasItem]:
	var result: Array[CanvasItem]
	var painter: RefCounted = board.get("_tile_bursts")
	if not is_instance_valid(painter): return result
	var rows: Dictionary = Burst.metadata()["rows"]
	for stamp: CanvasItem in painter.get("_stamps"):
		if not is_instance_valid(stamp) or not stamp.visible or stamp.tile != tile: continue
		if stamp.sample.y in [rows["steel_hit_rear"], rows["steel_hit_front"], rows["steel_floor_rear"], rows["steel_floor_front"]]:
			result.append(stamp)
	return result
