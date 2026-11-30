extends RefCounted

const Data = preload("res://scripts/game_data.gd")
const SIZE := Vector2i(1920, 1080)
const BOARD_SIZE := 9
const SUBJECT_TILE := Vector2i(4, 4)
const FRONT_HERO := Vector2i(4, 7)
const REAR_HERO := Vector2i(4, 2)
const HP := 20

static func submit(board: Control, type: String, view: String) -> Dictionary:
	var grid: Array = []
	for y: int in BOARD_SIZE:
		var row: Array = []
		for x: int in BOARD_SIZE:
			row.append("wall" if x in [0, BOARD_SIZE - 1] or y in [0, BOARD_SIZE - 1] else "floor")
		grid.append(row)
	var player_tile: Vector2i = SUBJECT_TILE if type == "player" else FRONT_HERO if view == "front" else REAR_HERO
	var enemies: Array[Dictionary]
	if type != "player":
		enemies.append({"id": 1, "type": type, "pos": SUBJECT_TILE, "hp": HP, "max_hp": HP})
	var state: Dictionary = {"grid": grid, "room_coord": Vector2i.ZERO, "turn": 1,
		"player": {"pos": player_tile, "hp": HP, "max_hp": HP}, "enemies": enemies}
	var direction := {"facing": view, "mirrored": false}
	var none: Array[Vector2i]
	board.set_combat_state(state, none, none, Vector2i(-1, -1), "", "", {}, {}, {
		"reduced_motion": true, "static_enemy_facings": {"enemy_1": direction}})
	for unit: Dictionary in board._visible_units():
		if unit["type"] != type: continue
		var renderer: Node = board.unit_cutout_renderer(unit)
		if is_instance_valid(renderer):
			renderer.facing = view
			renderer.mirrored = false
			renderer._apply_pose()
		return unit
	return {}
