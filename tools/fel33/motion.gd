extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const FRAME_SIZE := Vector2i(1920, 1080)
const BOARD_SIZE := 9
const FIXTURE_HP := 20
const HOLD_FRAMES := 30
const WALK_FRAMES_PER_TILE := 12
const ENEMY_KEY := "enemy_1"
const ENEMY_START := Vector2i(4, 5)
const ENEMY_CROSS := Vector2i(4, 4)
const ENEMY_END := Vector2i(4, 3)
const HERO_TILE := Vector2i(6, 4)
const THREAT_LINE := [Vector2i(1, 4), Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4),
	Vector2i(5, 4), HERO_TILE, Vector2i(3, 3), Vector2i(4, 2), Vector2i(3, 5)]
var board: Control
var state: Dictionary
var showing: Dictionary
var layer: Node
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
		"enemies": [{"id": 1, "type": "warden", "pos": ENEMY_START, "hp": FIXTURE_HP, "max_hp": FIXTURE_HP}]}
	showing = {"threats_at_rest": {"hero_tile": HERO_TILE,
		"threats": [{"key": ENEMY_KEY, "tiles": THREAT_LINE}]}}
	_submit(showing)
	layer = board.get_node("UnitAttackShowThrough")
	var silhouettes: Node = board.get_node("OcclusionSilhouettes")
	if (layer.get_index() <= silhouettes.get_index() or layer.get_index() >= board._effects_render_layer.get_index()
			or layer.get_index() >= board._hud_render_layer.get_index()):
		_fail("overlay is outside the body-to-HUD draw slots")
		return
	for frame: int in HOLD_FRAMES: await _next_frame()
	var before: float = _enemy_ink()
	if before < 1.0 or not _owns_clear_tile(ENEMY_START):
		_fail("expected settled ink over walking actor")
		return
	# fel-35 r1 (b74481d01) made the live attack clip, not effect metadata, hide the actor;
	# tools/qa155/fel33_action.gd checks that the actor hides while the prop checkers are kept.
	_submit(showing)
	for frame: int in HOLD_FRAMES: await _next_frame()
	if _enemy_ink() < 1.0:
		_fail("expected settled ink after action")
		return
	if not _save("motion-rest-before"): return
	if not await _walk(ENEMY_START, ENEMY_CROSS): return
	if not await _walk(ENEMY_CROSS, ENEMY_END): return
	var arrived: Dictionary = state.duplicate(true)
	arrived["enemies"][0]["pos"] = ENEMY_END
	state = arrived
	_submit(showing)
	var saw_fade: bool = false
	for frame: int in HOLD_FRAMES:
		await _next_frame()
		var strength: float = _enemy_ink()
		saw_fade = saw_fade or (strength > 0.0 and strength < 1.0)
	if not saw_fade or _enemy_ink() < 1.0 or not _owns_clear_tile(ENEMY_END):
		_fail("expected progressive fade and settled ink after walking")
		return
	if not _save("motion-rest-after"): return
	_submit({})
	var saw_fade_out: bool = false
	for frame: int in HOLD_FRAMES:
		await _next_frame()
		var strength: float = _enemy_ink()
		saw_fade_out = saw_fade_out or (strength > 0.0 and strength < 1.0)
	if not saw_fade_out or not layer.tiles.is_empty() or layer.is_processing():
		_fail("expected intent clear to fade out and stop processing")
		return
	print("FEL33 MOTION hidden_frames=%d fade_in=1 fade_out=1 own_tile_excluded=1 depth=1 PASS" %
		(2 * WALK_FRAMES_PER_TILE))
	quit()

func _walk(from: Vector2i, to: Vector2i) -> bool:
	var actor: Dictionary = board._visible_units().filter(func(unit: Dictionary) -> bool: return unit["key"] == ENEMY_KEY)[0]
	var start: Vector2 = board.world_position_for_unit_origin(actor, from)
	var end: Vector2 = board.world_position_for_unit_origin(actor, to)
	for frame: int in WALK_FRAMES_PER_TILE:
		var t: float = float(frame + 1) / WALK_FRAMES_PER_TILE
		var position: Vector2 = start.lerp(end, t)
		var shown: Dictionary = showing.merged({
			"unit_world_positions": {ENEMY_KEY: position},
			"unit_footprint_world_positions": {ENEMY_KEY: position},
			"unit_draw_tiles": {ENEMY_KEY: from if t < 0.5 else to},
			"warden_motion": {ENEMY_KEY: {"clip": "walk", "direction": to - from, "phase": t}}})
		_submit(shown)
		await _next_frame()
		if _enemy_ink() > 0.0:
			_fail("walking actor still has checker ink")
			return false
		if to == ENEMY_CROSS and frame == (WALK_FRAMES_PER_TILE >> 1) and not _save("motion-crossing"):
			return false
	return true

func _submit(shown: Dictionary) -> void:
	var none: Array[Vector2i]
	board.set_combat_state(state, none, none, Vector2i(-1, -1), "", "", {}, {}, shown)

func _enemy_ink() -> float:
	var strength: float = 0.0
	for tile: Vector2i in layer.tiles:
		var entry: Dictionary = layer.tiles[tile]
		if not entry["canvas"].is_visible_in_tree(): continue
		strength = maxf(strength, float(entry["alpha"]) * float(entry["strengths"].get(ENEMY_KEY, 0.0)))
	return strength

func _owns_clear_tile(tile: Vector2i) -> bool:
	var entry: Dictionary = layer.tiles.get(tile, {})
	return not entry.get("strengths", {}).has(ENEMY_KEY)

func _next_frame() -> void:
	if dry: await process_frame
	else: await RenderingServer.frame_post_draw

func _save(name: String) -> bool:
	if dry: return true
	var path: String = OS.get_environment("FEL33_MOTION_OUT").path_join(name + ".png")
	var frame: Image = root.get_texture().get_image()
	if frame == null or frame.get_size() != FRAME_SIZE or frame.save_png(path) != OK:
		_fail("cannot save " + path)
		return false
	print(path)
	return true

func _fail(reason: String) -> void:
	push_error("FEL33 MOTION " + reason)
	quit(1)
