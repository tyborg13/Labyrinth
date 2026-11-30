extends "res://tools/fel36/native_probe.gd"

const LANCER := "frostglass_lancer"
const LUNGE_PHASE := 0.30

func _gallery(path: String) -> bool:
	if not await super._gallery(path): return false
	var board: Control = Board.new()
	_surface.add_child(board)
	board.size = Case.SIZE
	var unit: Dictionary = Case.submit(board, LANCER, "front")
	var presentation: Dictionary = board.presentation.duplicate(true)
	presentation["reduced_motion"] = false
	presentation[LANCER + "_motion"] = {unit["key"]: {"clip": "lunge", "phase": LUNGE_PHASE,
		"direction": Vector2i.DOWN}}
	var none: Array[Vector2i]
	board.set_combat_state(board.combat_state, none, none, Vector2i(-1, -1), "", "", {}, {}, presentation)
	var renderer: Node = board.unit_cutout_renderer(unit)
	if renderer == null or renderer._shown_clip() != "lunge" or renderer.facing != "front": return false
	await _next_frame()
	await _next_frame()
	return _capture("frostglass_lancer-front-lunge", board, unit, "front", true)
