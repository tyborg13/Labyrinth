extends "res://tools/scn01/census.gd"
## Reuse the release census Continue/settle/capture path. All overrides are
## tool-only inputs or reads of the running board.

const Ownership = preload("ownership.gd")
const CROP_PADDING_PX: int = 32
const REPLAY_TOLERANCE_PX: float = 4.0
const POINTER_AWAY := Vector2(960, 78)
const INVALID_TILE := Vector2i(-1, -1)

func _settle(input: RefCounted, dialogue: Control) -> Image:
	var image: Image = await super._settle(input, dialogue)
	var board: Control = _screen.get("board_view")
	if board == null or not board.is_visible_in_tree():
		_result["fel44_error"] = "The combat board is missing."
		return image
	var request: Dictionary = JSON.parse_string(OS.get_environment("FEL44_CAPTURE")) if OS.has_environment("FEL44_CAPTURE") else {}
	var wanted: String = request.get("state", "")
	var native_capture: bool = not request.is_empty()
	var scene_hover: Vector2i = INVALID_TILE
	if native_capture and request.has("tile"): scene_hover = Vector2i(int(request.tile[0]), int(request.tile[1]))
	if wanted.is_empty() or wanted == "rest":
		await input._move(POINTER_AWAY)
	if not paused:
		_screen._set_show_all_enemy_intents(true)
		await process_frame
	enable_details(board)
	var samples: Array[Dictionary]
	var targets: Dictionary = enemies(board)
	if not native_capture or wanted == "rest":
		if scene_hover.x >= 0: await hover(input, board, scene_hover)
		samples.append(sample(board, "rest", scene_hover))
	if not native_capture and not paused:
		for key: String in targets:
			var tile: Vector2i = targets[key]
			var delivery: String = await hover(input, board, tile)
			if board._hover_tile != tile:
				_result["fel44_error"] = "Hover for %s did not reach board tile %s." % [key, tile]
				return image
			samples.append(sample(board, "hover:" + key, tile, delivery))
	elif wanted.begins_with("hover:"):
		var key: String = wanted.trim_prefix("hover:")
		if not targets.has(key):
			_result["fel44_error"] = "Missing replay hover owner " + key
			return image
		var tile: Vector2i = scene_hover if scene_hover.x >= 0 else targets[key]
		var delivery: String = await hover(input, board, tile)
		samples.append(sample(board, wanted, tile, delivery))
	for measured: Dictionary in samples:
		if measured.has("error"):
			_result["fel44_error"] = measured.error
			return image
	if native_capture:
		var block: Dictionary = {}
		for item: Dictionary in samples[0].blocks:
			if item.owner == request.owner: block = item
		if block.is_empty() or not close_rect(block.final_rect, request.final_rect) or not close_rect(block.body_rect, request.body_rect):
			_result["fel44_error"] = "Replay geometry for %s differs from headless evidence: %s (expected %s)." % [request.owner, block.get("final_rect", []), request.final_rect]
			return image
		var region: Rect2i = crop_rect(block, Vector2i(_viewport.get_visible_rect().size))
		if not region.has_area():
			_result["fel44_error"] = "The measured owner and block produce an empty crop."
			return image
		_result["fel44_crop"] = [region.position.x, region.position.y, region.size.x, region.size.y]
		if not _headless:
			board.queue_redraw()
			image = await super._settle(input, dialogue)
			if image != null:
				if image.get_region(region).save_png(request.crop) != OK:
					_result["fel44_error"] = "Could not write crop " + str(request.crop)
				else:
					print(request.crop)
	var output := FileAccess.open(OS.get_environment("FEL44_METRICS"), FileAccess.WRITE)
	if output == null:
		_result["fel44_error"] = "Could not open the metrics output."
	else:
		output.store_string(JSON.stringify(samples))
		output.close()
	return image

func _finish(error: String) -> void:
	super._finish(_result.get("fel44_error", error) if error.is_empty() else error)

static func enable_details(board: Control) -> void:
	if not board.presentation.get("show_all_enemy_intents", false):
		# Enemy-turn playback and the tutorial confirmation lesson own their
		# input. Measure an explicit Details presentation for those boundaries.
		board.presentation["show_all_enemy_intents"] = true
		board._rebuild_hud_health_rects_cache()
		if is_instance_valid(board._hud_render_layer): board._hud_render_layer.queue_redraw()

static func enemies(board: Control) -> Dictionary:
	var targets: Dictionary = {}
	for unit: Dictionary in board._hud_layout_units():
		if unit.role != "enemy" or unit.get("death_animation", false): continue
		if not (board._umbra_actor_clip_for_unit(unit) as Dictionary).is_empty(): continue
		targets[unit.key] = unit.pos
	return targets

func hover(input: RefCounted, board: Control, tile: Vector2i) -> String:
	var local: Vector2 = board.world_position_for_tile(tile)
	await input._move(board.get_global_transform_with_canvas() * local)
	if board._hover_tile == tile:
		await process_frame
		return "pointer"
	# The guided prompt or a GUI rail can sit over a floor target. Reuse the
	# board's ordinary pointer handler at that tile for a controlled sample.
	board._update_hover_at(local)
	await process_frame
	return "board_pointer"

func sample(board: Control, name: String, tile: Vector2i, delivery: String = "none") -> Dictionary:
	enable_details(board)
	board._rebuild_hud_health_rects_cache()
	var measured: Dictionary = Ownership.inspect(_screen, board, name, true)
	measured["hover_tile"] = [tile.x, tile.y]
	measured["hover_delivery"] = delivery
	return measured

static func close_rect(a: Array, b: Array) -> bool:
	for index: int in range(4):
		if absf(float(a[index]) - float(b[index])) > REPLAY_TOLERANCE_PX: return false
	return true

static func crop_rect(block: Dictionary, size: Vector2i) -> Rect2i:
	var body: Rect2 = unpack_rect(block.body_rect)
	var label: Rect2 = unpack_rect(block.final_rect)
	var both: Rect2 = body.merge(label).grow(CROP_PADDING_PX)
	var region := Rect2i(Vector2i(both.position.floor()), Vector2i(both.end.ceil() - both.position.floor()))
	return region.intersection(Rect2i(Vector2i.ZERO, size))

static func unpack_rect(values: Array) -> Rect2:
	return Rect2(float(values[0]), float(values[1]), float(values[2]), float(values[3]))
