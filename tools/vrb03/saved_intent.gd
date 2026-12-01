extends SceneTree
const Combat = preload("res://scripts/combat_engine.gd")
const Fixture = preload("res://tests/suites/enemy_surface_acceptance_suite.gd")
const Inspection = preload("res://scripts/pre_battle_inspection_view.gd")
const Moves = preload("res://scripts/known_move_text.gd")
const Run = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const RUN_SEED := 9040
const STORAGE_PATH := "user://old_eye.save"
const EYE_HELP := "Vaeloryx moves away before Eye of the Storm. Leave the area or move closer to take less damage."

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var path: String = arguments[0]
	var run: Dictionary
	if arguments.size() == 2 and arguments[1] == "write":
		run = Run.new().create_new_run(RUN_SEED, Store.default_data())
		run["mode"] = "combat"
		var engine := Combat.new()
		var state: Dictionary = Fixture._state(engine, "vaeloryx")
		state["enemies"][0]["intent"] = Fixture._intent(engine, "vaeloryx", "eye_of_storm")
		run["combat_state"] = state
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_var(run)
		file.close()
	else:
		var file := FileAccess.open(path, FileAccess.READ)
		run = file.get_var()
		file.close()
	Store.set_run_storage_path(STORAGE_PATH)
	var saved: bool = Store.save_run_state(run)
	var restored: Dictionary = Store.load_saved_run()
	var state: Dictionary = restored["combat_state"]
	var enemy: Dictionary = state["enemies"][0]
	var intent: Dictionary = enemy["intent"]
	var restored_bytes: PackedByteArray = var_to_bytes(intent)
	var rows: Array = Moves.rows(intent, enemy, state)
	var host: Node = load("res://scripts/run_scene.gd").new()
	var row: Control = Inspection.build_move(host, intent, enemy, {}, state)
	var row_text: String = row.find_child("PreBattleMoveEffect", true, false).text
	var board: Node = load("res://scripts/combat_board_view.gd").new()
	board.combat_state = state
	var board_help: String = Inspection.move_tooltip(board._own_move_rows_for_unit(enemy, intent))
	print("RESTORED EYE saved=", saved, " presentation_preserved_intent=", var_to_bytes(intent) == restored_bytes,
		" stored_intent=", restored_bytes.hex_encode().sha256_text(),
		" summary=", Moves.summary(intent, rows), " decided_help=", row.tooltip_text.contains(EYE_HELP),
		" board_help=", board_help.contains(EYE_HELP), " row=", row_text)
	row.free()
	host.free()
	board.free()
	quit()
