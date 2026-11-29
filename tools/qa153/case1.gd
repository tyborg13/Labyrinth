extends "res://tools/qa153/probe.gd"

const Board = preload("res://scripts/combat_board_view.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Fixtures = preload("res://tests/suites/en03_enemies_suite.gd")
const MIMIC_POS := Vector2i(5, 4)
const MIMIC_ID: int = 1
const MIMIC_KEY: String = "enemy_1"
const RETALIATE_COUNT: int = 3

func _prove() -> void:
	var combat := Combat.new()
	var state: Dictionary = Fixtures.state([Fixtures.enemy("hollow_mimic", MIMIC_ID, MIMIC_POS, "echo")])
	var turn: Dictionary = combat.resolve_enemy_turn_with_steps(state, 0, true, false)
	var actions: Array[Dictionary]
	for step: Dictionary in turn["steps"]:
		if step.get("boundary") == "enemy_action": actions.append(step["state"])
	if actions.size() < 2:
		await _finish(1, false, false, "Echo did not produce both action snapshots")
		return
	var before: Dictionary = actions[0]
	var granted: Dictionary = actions[1]
	var cleared: Dictionary = combat._resolve_enemy_start_of_turn(granted.duplicate(true), 0)["state"]
	var board: Control = _board()
	_submit(board, before)
	var old: int = _retaliate(board)
	_submit(board, granted)
	var gain: int = _retaliate(board)
	await _settle()
	await _capture("case1-granted")
	board.free()

	# Seed a fresh board with the grant so the release can exhibit the clear
	# failure independently of whether it missed the grant in the first board.
	board = _board()
	_submit(board, granted)
	var seeded: int = _retaliate(board)
	_submit(board, cleared)
	var clear: int = _retaliate(board)
	await _settle()
	await _capture("case1-cleared")
	var resolved: Array = [_amount(before), _amount(granted), _amount(cleared)]
	await _finish(1, resolved == [0, RETALIATE_COUNT, 0] and seeded == RETALIATE_COUNT,
		old == 0 and gain == RETALIATE_COUNT and clear == 0,
		"resolver=%s prepared=%d->%d seeded_clear=%d->%d" % [resolved, old, gain, seeded, clear])

func _board() -> Control:
	var board := Board.new()
	board.size = Vector2(VIEWPORT)
	viewport.add_child(board)
	return board

func _submit(board: Control, state: Dictionary) -> void:
	board.set_combat_state(state, [], [], Vector2i(-1, -1), "", "", {}, {}, {"reduced_motion": true})

func _retaliate(board: Control) -> int:
	var group: Dictionary = board._status_plate_layout.cached_group(MIMIC_KEY)
	for entry: Dictionary in group.get("statuses", []):
		if entry.get("icon") == "retaliate": return int(entry["label"])
	return 0

func _amount(state: Dictionary) -> int:
	return int(state["enemies"][0].get("retaliate", {}).get("amount", 0))
