extends RefCounted
## Diagnostic replays of the same fight. Canvas RID visibility changes only the
## diagnostic render. The case's initial take always renders every game layer.
const Steel = preload("res://tools/fel76/steel_stamps.gd")
const FULL := "full"
const CLEAN := "clean"
const FLOOR := "floor"
const FLOOR_TRAIL := "floor-trail"
const PASSES := [CLEAN, FLOOR, FLOOR_TRAIL]
const FLOOR_LAYERS := ["_ambient_render_layer", "_ground_render_layer", "_dynamic_render_layer"]

var _board: Control
var _mode: String
var _target_tile: Vector2i
var _hidden: Array[CanvasItem]

func begin(board: Control, mode: String, target_tile: Vector2i) -> void:
	_board = board
	_mode = mode
	_target_tile = target_tile
	RenderingServer.frame_pre_draw.connect(_before_draw)

func end() -> void:
	RenderingServer.frame_pre_draw.disconnect(_before_draw)
	# RunScene is freed before the next take. Restore the current frame's RIDs
	# first so teardown and its canvas visibility bookkeeping stay aligned.
	_restore()

func _restore() -> void:
	for node: CanvasItem in _hidden:
		if is_instance_valid(node):
			RenderingServer.canvas_item_set_visible(node.get_canvas_item(), node.is_visible_in_tree())
	_hidden.clear()

func _before_draw() -> void:
	_restore()
	var floor_only: bool = _mode != CLEAN
	var steel: Array[CanvasItem] = Steel.active(_board, _target_tile)
	if _mode != FLOOR_TRAIL:
		for stamp: CanvasItem in steel: _mask(stamp)
	var retain: Array[Control]
	for field: String in FLOOR_LAYERS:
		retain.append(_board.get(field))
	for layer: Control in _board.call("_retained_render_layers", false):
		var light: Node2D = layer.get("_strike_trail_layer")
		if not floor_only:
			_mask(light)
		elif not retain.has(layer):
			# Keep a trail's parent transform. Clear the parent's self draw and
			# mask siblings, while preserving the trail child's own canvas.
			var keep_light: bool = is_instance_valid(light) and not (light.get("_batches") as Array).is_empty()
			var keep_steel: bool = steel.any(func(stamp: CanvasItem) -> bool: return stamp.get_parent() == layer)
			if _mode == FLOOR_TRAIL and (keep_light or keep_steel):
				RenderingServer.canvas_item_clear(layer.get_canvas_item())
				for child: Node in layer.get_children():
					if child != light and child is CanvasItem and not steel.has(child): _mask(child)
			else:
				_mask(layer)
	if floor_only:
		# Root board draws the static floor. Keep the static cache and suppress
		# other direct children (including the separate occlusion reveal).
		var allowed: Array = _board.call("_retained_render_layers", false)
		allowed.append(_board.get("_static_render_cache_texture"))
		allowed.append(_board.get("_pixel_ground"))
		for child: Node in _board.get_children():
			if child is CanvasItem and not allowed.has(child): _mask(child)

func _mask(node: CanvasItem) -> void:
	if not is_instance_valid(node) or not node.is_visible_in_tree(): return
	var item: RID = node.get_canvas_item()
	RenderingServer.canvas_item_set_visible(item, false)
	_hidden.append(node)
