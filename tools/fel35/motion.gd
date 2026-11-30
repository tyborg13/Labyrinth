extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const FRAME_SIZE := Vector2i(1920, 1080)
const FPS := 60
const MOVIE_SECONDS := 4
const WALK_FRAMES := 12
const HOLD_BEFORE := 90
const BOARD_SIZE := 9
const FIXTURE_HP := 20
const WALKER := "enemy_2"
const COVER := "enemy_1"
const FRONT_TILE := Vector2i(5, 5)
const REAR_TILE := Vector2i(4, 4)
const EXIT_TILE := Vector2i(5, 4)
const HERO_TILE := Vector2i(7, 5)
const DEATH_PHASE := 0.5
const COVER_TRAVEL_FRACTION := 0.08

var board: Control
var overlay: Node
var state: Dictionary
var dry: bool

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	dry = DisplayServer.get_name() == "headless"
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size = FRAME_SIZE
	root.size = FRAME_SIZE
	board = Board.new()
	root.add_child(board)
	board.size = FRAME_SIZE
	var grid: Array = []
	for y: int in BOARD_SIZE:
		var row: Array = []
		for x: int in BOARD_SIZE:
			var boundary: bool = x == 0 or y == 0 or x == BOARD_SIZE - 1 or y == BOARD_SIZE - 1
			row.append("wall" if boundary else "floor")
		grid.append(row)
	state = {"grid": grid, "room_coord": Vector2i.ZERO, "turn": 1,
		"player": {"pos": HERO_TILE, "hp": FIXTURE_HP, "max_hp": FIXTURE_HP},
		"enemies": [{"id": 1, "type": "chainbound_gaoler", "pos": FRONT_TILE, "hp": FIXTURE_HP, "max_hp": FIXTURE_HP},
			{"id": 2, "type": "crawler", "pos": REAR_TILE, "hp": FIXTURE_HP, "max_hp": FIXTURE_HP}]}
	_submit({})
	overlay = board.get_node("OcclusionSilhouettes")
	var attacks: Node = board.get_node("UnitAttackShowThrough")
	if (overlay.get_index() <= board._foreground_render_layer.get_index() or overlay.get_index() >= attacks.get_index()
			or attacks.get_index() >= board._effects_render_layer.get_index() or attacks.get_index() >= board._hud_render_layer.get_index()):
		_fail("rim and outline outside body-to-HUD draw slots")
		return
	for frame: int in HOLD_BEFORE: await _next_frame()
	var hidden: Dictionary = overlay.entries.get(WALKER, {})
	if hidden.get("alpha", 0.0) < 1.0 or not COVER in hidden.get("body_blockers", []) or WALKER in hidden.get("body_blockers", []):
		_fail("walker did not settle behind the front body: %.3f" % _coverage())
		return
	if not _save("motion-rest-before"): return
	var unit: Dictionary = _walker()
	var from: Vector2 = board.world_position_for_unit_origin(unit, REAR_TILE)
	var to: Vector2 = board.world_position_for_unit_origin(unit, EXIT_TILE)
	var last_rect: Rect2 = board._unit_texture_draw_rect(unit, from)
	var follow_frames: int = 0
	var fade_frames: int = 0
	for frame: int in WALK_FRAMES:
		var phase: float = float(frame + 1) / WALK_FRAMES
		var point: Vector2 = from.lerp(to, phase)
		_submit({"unit_world_positions": {WALKER: point}, "unit_footprint_world_positions": {WALKER: point},
			"unit_draw_tiles": {WALKER: REAR_TILE if phase < 0.5 else EXIT_TILE},
			"crawler_motion": {WALKER: {"clip": "walk", "direction": EXIT_TILE - REAR_TILE, "phase": phase}}})
		await _next_frame()
		var entry: Dictionary = overlay.entries.get(WALKER, {})
		if not entry.is_empty():
			var sprite: Sprite2D = entry["sprite"]
			var latest: Dictionary = preload("res://scripts/board_occlusion_sources.gd").drawing(board, entry["source"])
			var rect: Rect2 = latest["rect"]
			if not sprite.position.is_equal_approx(rect.get_center()) or sprite.texture != latest["texture"]:
				_fail("rim lost the live walking pose")
				return
			follow_frames += int(rect != last_rect)
			last_rect = rect
			fade_frames += int(entry["alpha"] > 0.0 and entry["alpha"] < 1.0)
		if frame == WALK_FRAMES / 2 and not _save("motion-crossing"): return
	var arrived: Dictionary = state.duplicate(true)
	arrived["enemies"][1]["pos"] = EXIT_TILE
	var resting: Dictionary = state
	state = arrived
	_submit({})
	var hold_after: int = FPS * MOVIE_SECONDS - HOLD_BEFORE - WALK_FRAMES
	for frame: int in hold_after:
		await _next_frame()
		var alpha: float = overlay.entries.get(WALKER, {}).get("alpha", 0.0)
		fade_frames += int(alpha > 0.0 and alpha < 1.0)
	if follow_frames == 0 or fade_frames == 0 or overlay.entries.has(WALKER):
		_fail("walk did not follow and fade out: live=%d fade=%d coverage=%.3f" % [follow_frames, fade_frames, _coverage()])
		return
	if not _save("motion-rest-after"): return
	var death: bool = true
	if dry:
		if not await _verify_live_cover(resting):
			_fail("checker did not track the cover's drawn pose")
			return
		death = await _verify_death(resting)
	if not death:
		_fail("dying rim did not use the normal rim fade")
		return
	print("FEL35 MOTION clip_frames=%d live_frames=%d fade_frames=%d depth=1 self_excluded=1 moving_cover=%s death=%s PASS" %
		[FPS * MOVIE_SECONDS, follow_frames, fade_frames, "pass" if dry else "headless", "pass" if dry else "headless"])
	quit()

func _verify_live_cover(resting: Dictionary) -> bool:
	state = resting
	_submit({})
	for frame: int in WALK_FRAMES: await _next_frame()
	var original: Dictionary = overlay._rim_body_draws.get(COVER, {})
	if original.is_empty(): return false
	var front: Dictionary = {}
	for unit: Dictionary in board._visible_units():
		if unit["key"] == COVER: front = unit
	var at: Vector2 = board.world_position_for_unit_origin(front, FRONT_TILE)
	var shift: Vector2 = Vector2.RIGHT * board._tile_width() * COVER_TRAVEL_FRACTION
	_submit({"unit_texture_origins": {COVER: at + shift}})
	await _next_frame()
	await _next_frame()
	var moved: Dictionary = overlay._rim_body_draws.get(COVER, {})
	if moved.is_empty() or original["rect"] == moved["rect"]: return false
	var entry: Dictionary = overlay.entries[WALKER]
	var row: int = entry["body_blockers"].find(COVER) * 12
	var binding: PackedFloat32Array = entry["body_binding"]
	return row >= 0 and Vector2(binding[row], binding[row + 1]).is_equal_approx(moved["rect"].position)

func _verify_death(resting: Dictionary) -> bool:
	state = resting
	_submit({})
	for frame: int in WALK_FRAMES: await _next_frame()
	var unit: Dictionary = _walker().duplicate()
	var shown: Dictionary = {"death_animation_units": [unit]}
	var before: float = overlay.xray_opacity(WALKER)
	state = state.duplicate(true)
	state["enemies"].pop_back()
	unit["death_progress"] = DEATH_PHASE
	_submit(shown)
	await _next_frame()
	await _next_frame()
	var middle: float = overlay.xray_opacity(WALKER)
	var fading: bool = not overlay.entries.get(WALKER, {}).get("on", true)
	_submit({})
	await _next_frame()
	await _next_frame()
	return before > middle and middle > 0.0 and fading and not overlay.entries.has(WALKER)

func _coverage() -> float:
	var sources: Array[Dictionary] = overlay.current_sources()
	for index: int in sources.size():
		if sources[index].get("key") == WALKER: return overlay.alpha_masks.coverage_for(sources, index)
	return 0.0

func _walker() -> Dictionary:
	for unit: Dictionary in board._visible_units():
		if unit["key"] == WALKER: return unit
	return {}

func _submit(shown: Dictionary) -> void:
	var none: Array[Vector2i]
	board.set_combat_state(state, none, none, Vector2i(-1, -1), "", "", {}, {}, shown)

func _next_frame() -> void:
	if dry: await process_frame
	else: await RenderingServer.frame_post_draw

func _save(name: String) -> bool:
	if dry: return true
	var path: String = OS.get_environment("FEL35_MOTION_OUT").path_join(name + ".png")
	var frame: Image = root.get_texture().get_image()
	if frame == null or frame.get_size() != FRAME_SIZE or frame.save_png(path) != OK:
		_fail("cannot save " + path)
		return false
	print(path)
	return true

func _fail(reason: String) -> void:
	push_error("FEL35 MOTION " + reason)
	quit(1)
