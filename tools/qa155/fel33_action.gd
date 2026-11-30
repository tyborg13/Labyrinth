extends "res://tools/fel33/motion.gd"
## Release successor to the legacy effect-only action assertion.

const CHECKER_PILLAR_TILE := Vector2i(4, 3)
const ACTION_PHASE := 0.5
const ACTION_SETTLE_FRAMES := 2
const NATIVE_CAPTURE_FPS := 60
const ACTION_CAPTURE_DIR := "user://probes/qa155_fel33_action"

func _run() -> void:
	dry = DisplayServer.get_name() == "headless"
	if not dry:
		root.mode = Window.MODE_WINDOWED
		Engine.max_fps = NATIVE_CAPTURE_FPS
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size = FRAME_SIZE
	root.content_scale_factor = 1.0
	root.size = FRAME_SIZE
	if not dry:
		var folder: String = ProjectSettings.globalize_path(ACTION_CAPTURE_DIR)
		if DirAccess.make_dir_recursive_absolute(folder) != OK:
			_fail("cannot create " + folder)
			return
		OS.set_environment("FEL33_MOTION_OUT", folder)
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
	grid[CHECKER_PILLAR_TILE.y][CHECKER_PILLAR_TILE.x] = "pillar"
	state = {"grid": grid, "room_coord": Vector2i.ZERO, "turn": 1,
		"player": {"pos": HERO_TILE, "hp": FIXTURE_HP, "max_hp": FIXTURE_HP},
		"enemies": [{"id": 1, "type": "warden", "pos": ENEMY_START, "hp": FIXTURE_HP, "max_hp": FIXTURE_HP}]}
	showing = {"threats_at_rest": {"hero_tile": HERO_TILE,
		"threats": [{"key": ENEMY_KEY, "tiles": THREAT_LINE}]}}
	_submit(showing)
	layer = board.get_node("UnitAttackShowThrough")
	var silhouettes: Node = board.get_node("OcclusionSilhouettes")
	for frame: int in HOLD_FRAMES: await _next_frame()
	var prop_checkers: Dictionary = _visible_prop_checkers(silhouettes)
	if _enemy_ink() < 1.0 or prop_checkers.is_empty():
		_fail("fixture requires settled checker ink over both the Warden and the pillar")
		return
	if not _save("action-before"): return
	# b74481d01 keys suppression to the live clip. A bare effect actor key
	# no longer describes a moving body.
	_submit(showing.merged({
		"effect": {"actor_key": ENEMY_KEY, "kind": "melee", "intent_id": "marching_blow", "from": ENEMY_START, "to": HERO_TILE},
		"effect_progress": ACTION_PHASE,
		"warden_motion": {ENEMY_KEY: {"clip": "attack", "phase": ACTION_PHASE, "direction": HERO_TILE - ENEMY_START}}}))
	for frame: int in ACTION_SETTLE_FRAMES:
		await _next_frame()
		if _visible_prop_checkers(silhouettes) != prop_checkers:
			_fail("the visible pillar checker was removed, replaced or rebound during the action")
			return
	if board.warden_animation_snapshot(ENEMY_KEY).get("clip") != "attack" or _enemy_ink() > 0.0:
		_fail("the Warden attack clip must suppress its outline checker")
		return
	if not _save("action-during"): return
	_submit(showing)
	for frame: int in HOLD_FRAMES: await _next_frame()
	if _enemy_ink() < 1.0 or _visible_prop_checkers(silhouettes) != prop_checkers:
		_fail("the Warden checker must return after the action with the pillar checker still in place")
		return
	if not _save("action-after"): return
	print("QA155 FEL33 ACTION PASS actor_hidden=1 actor_restored=1 prop_checkers_retained=%d" % prop_checkers.size())
	quit()

func _visible_prop_checkers(silhouettes: Node) -> Dictionary:
	var result: Dictionary = {}
	var screens: Dictionary = silhouettes.get("_content_tiles")
	for tile: Vector2i in screens:
		var attack: CanvasItem = screens[tile].get("attack")
		if not is_instance_valid(attack) or not attack.is_visible_in_tree(): continue
		var ink: ShaderMaterial = attack.material
		var mask: Texture2DArray = ink.get_shader_parameter("hidden_mask")
		if mask == null: continue
		result[tile] = [attack, attack.get_parent(), ink, mask, ink.get_shader_parameter("grid")]
	return result
