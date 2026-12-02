extends RefCounted

const Data = preload("res://scripts/game_data.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Inspection = preload("res://scripts/pre_battle_inspection_view.gd")
const Known = preload("res://scripts/known_move_text.gd")
const Rules = preload("res://scripts/battlefield_rules/dispatcher.gd")
const Loop = preload("res://scripts/tooltip_loop_context.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Ground = preload("res://scripts/board_surface_presentation.gd")
const Maneuvers = preload("res://scripts/maneuver_rules.gd")
const Guardian = preload("res://scripts/guardian_library.gd")

const ROOM_DEPTH: int = 1
const PLAYER_STATUS_AMOUNT: int = 2
const ENEMY_ID: int = 1
const ENEMY_TILE := Vector2i(2, 1)
const PLAYER_TILE := Vector2i.ONE
const BOARD_SIDE: int = 9

var out: RefCounted
var host: Node


func _init(collector: RefCounted, parent: Node) -> void:
	out = collector
	host = parent


func collect() -> void:
	var board := Board.new()
	var engine := Combat.new()
	var grid: Array = []
	for row: int in range(BOARD_SIDE):
		var tiles: Array = []
		tiles.resize(BOARD_SIDE)
		tiles.fill("floor")
		grid.append(tiles)
	for type: String in Data.enemies():
		var def: Dictionary = Data.enemy_def(type)
		var unit: Dictionary = {"type": type, "role": "enemy", "id": ENEMY_ID, "hp": def.get("max_hp", 1), "pos": ENEMY_TILE}
		var state: Dictionary = {"room_depth": ROOM_DEPTH, "grid": grid, "player": {"pos": PLAYER_TILE}, "enemies": [unit]}
		board.set("combat_state", state)
		out.add("Pre-battle Known Moves", type, Guardian.inspection_summary(unit))
		var rule: Dictionary = Rules.instance_for(type, unit["id"])
		if not rule.is_empty():
			out.add("Battlefield rule", type, rule["sentence"])
			out.add("Battlefield rule", type + "/half_health", str(rule.get("at_half_health", {}).get("sentence", "")))
		_badges(board, type, unit)
		var intents: Array = def.get("intents", [])
		var scaled: Array = engine.call("_scaled_enemy_intents", intents, ROOM_DEPTH, state, unit)
		for intent: Dictionary in scaled:
			var id: String = "%s/%s" % [type, intent["id"]]
			var catalog_intent: Dictionary = Known.base_intent(intent, scaled)
			unit["intent"] = catalog_intent
			var plate: Control = Inspection.build_move(host, catalog_intent, Loop.enemy_unit(unit), unit, state)
			out.controls("Pre-battle Known Moves", id, plate)
			out.add("Pre-battle move pop-up", id, plate.tooltip_text)
			plate.free()
			out.intent_rows("Enemy move rows", id, board.call("_move_rows_for_unit", unit, catalog_intent))
			var rows: Array = board.call("_intent_rows_for_unit", unit, catalog_intent)
			out.intent_rows("Enemy intent rows", id, rows)
			out.add("Enemy intent pop-up", id, board.enemy_intent_tooltip("enemy_%d" % ENEMY_ID))
	_badges(board, "player", {"role": "player", "expose": PLAYER_STATUS_AMOUNT, "shock": 1, "immobilize": true})
	out.add("Status tooltip", "petrified", Maneuvers.petrified_tooltip())
	out.add("Status tooltip", "petrified/queued", Maneuvers.petrified_tooltip(true))
	for kind: String in ["fire", "ice", "electrified", "rubble"]:
		var layers: Dictionary = {"rubble": true} if kind == "rubble" else {"elemental": kind}
		var state: Dictionary = {"surfaces": {"1,1": layers}}
		out.entries("Status tooltip", "ground", Ground.tooltip_entries(state, PLAYER_TILE))
	board.free()


func _badges(board: Control, id: String, unit: Dictionary) -> void:
	for badge: Dictionary in board.call("_unit_status_presentation_badges", unit):
		var icon: String = badge["icon"]
		var text: String = str(badge.get("tooltip", Icons.tooltip(icon, badge.get("count"))))
		out.tooltip("Status tooltip", id + "/" + icon, text)
