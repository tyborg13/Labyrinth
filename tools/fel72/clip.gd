extends "res://tests/fix18/real_fight_capture_probe.gd"
## Same production Continue and Pass recipe as the director's real-fight clip.
## Associate contact with the recording's own draw index.
const Lob = preload("res://scripts/enemy_mechanics/lob_view.gd")
const PRE_ROUND_IDLE_SECONDS: float = 0.8
const BETWEEN_ROUNDS_IDLE_FRAMES: int = 30
const ROUND_FRAME_LIMIT: int = 60 * 25

var _contact_frame: int = -1
var _trace_headless: bool

func _parse_capture_args(args: PackedStringArray) -> Dictionary:
	var supplied: PackedStringArray = args.duplicate()
	var trace: int = supplied.find("--trace-headless")
	if trace >= 0:
		_trace_headless = DisplayServer.get_name() == "headless"
		supplied.remove_at(trace)
		if _trace_headless and not supplied.has("--validate-only"): supplied.append("--validate-only")
	return super._parse_capture_args(supplied)

func _build_run_state(scenario: String, progression: Dictionary) -> Dictionary:
	var run: Dictionary = super._build_run_state(scenario, progression)
	if _failed or OS.get_environment("FEL72_CLIP_IMPACT") == "icefall": return run
	var battle: Dictionary = run["combat_state"]
	var fixed_tiles: Array[Vector2i]
	for entry: String in (str(_options.get("enemy_positions", "")) + "," + str(_options.get("player_position", ""))).split(",", false):
		var pair: PackedStringArray = entry.split(":")
		var tile := Vector2i(int(pair[0]), int(pair[1]))
		battle["grid"][tile.y][tile.x] = "stone"
		fixed_tiles.append(tile)
	run["combat_state"] = _clear_fixture_occupant_tiles(battle, fixed_tiles)
	return run

func _sample_frames() -> void:
	await super._sample_frames()
	if _validate_only and not _trace_headless: return
	await create_timer(PRE_ROUND_IDLE_SECONDS).timeout
	if not _trace_headless: RenderingServer.frame_post_draw.connect(_observe_contact)
	print("FEL72 CLIP START_FRAME=%d" % _frame_id())
	for round_index: int in OS.get_environment("FEL72_CLIP_ROUNDS").to_int():
		await create_timer(PRE_ROUND_IDLE_SECONDS).timeout
		if not is_instance_valid(_capture_scene): break
		_capture_scene.call("_on_pass_turn_pressed")
		await process_frame
		var idle: int = 0
		for frame: int in ROUND_FRAME_LIMIT:
			await process_frame
			if _trace_headless:
				RenderingServer.frame_post_draw.emit()
				_observe_contact()
			if not is_instance_valid(_capture_scene): break
			idle = 0 if bool(_capture_scene.get("_animation_lock")) else idle + 1
			if idle == BETWEEN_ROUNDS_IDLE_FRAMES: break
		print("FEL72 CLIP ROUND=%d" % round_index)
	await create_timer(PRE_ROUND_IDLE_SECONDS).timeout
	if not _trace_headless: RenderingServer.frame_post_draw.disconnect(_observe_contact)
	print("FEL72 CLIP END_FRAME=%d" % _frame_id())
	_check(_contact_frame >= 0, "Recorded a displayed enemy surface contact")

func _observe_contact() -> void:
	if _contact_frame >= 0 or not is_instance_valid(_capture_board): return
	var shown: Dictionary = _capture_board.get("presentation")
	var effect: Dictionary = shown.get("effect", {})
	var kind: String = OS.get_environment("FEL72_CLIP_IMPACT")
	if kind == "lob":
		if effect.get("en04_mechanic") != "lob_land" or float(shown.get("effect_progress", 0.0)) < Lob.CONTACT_PROGRESS: return
	elif effect.get("en02_mechanic") != "icefall_land" or effect.get("icefall_phase") != "puff":
		return
	_contact_frame = _frame_id()
	var tile: Vector2i = effect.get("to", _capture_board.get("selected_tile"))
	if kind == "icefall": _check_icefall_clearance(tile)
	var point: Vector2 = _capture_board.get_global_transform_with_canvas() * _capture_board.call("_tile_center", tile)
	print("FEL72 CLIP CONTACT_FRAME=%d x=%d y=%d" % [_contact_frame, roundi(point.x), roundi(point.y)])

func _check_icefall_clearance(center: Vector2i) -> void:
	var tiles: Array[Vector2i]
	tiles.append(center)
	for direction: Vector2i in CapturePaths.DIRS_4:
		tiles.append(center + direction)
	var state: Dictionary = _capture_board.get("combat_state")
	var props: Array = _capture_board.call("_foreground_obstruction_candidates")
	var occluders: Array[String]
	for tile: Vector2i in tiles:
		if not CapturePaths.is_passable(state["grid"], tile):
			occluders.append("%s blocks the impact cross" % tile)
			continue
		var diamond: PackedVector2Array = _capture_board.call("_tile_polygon", tile)
		diamond.resize(4)
		for prop: Dictionary in props:
			if prop["tile_id"] not in ["pillar", "wall", "door", "terrain"]: continue
			if _capture_board.call("_tile_draws_before", prop["tile"], tile): continue
			var rect: Rect2 = prop["rect"]
			var footprint := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
			if not Geometry2D.intersect_polygons(diamond, footprint).is_empty():
				occluders.append("%s at %s overlaps %s" % [prop["tile_id"], prop["tile"], tile])
	_check(occluders.is_empty(), "Icefall camera clearance: " + ", ".join(occluders))
	print("FEL72 ICEFALL CLEARANCE: %s centre=%s tiles=%d occluders=%s" % [
		"PASS" if occluders.is_empty() else "FAIL", center, tiles.size(), occluders])

func _frame_id() -> int:
	return Engine.get_process_frames() if _trace_headless else Engine.get_frames_drawn()
