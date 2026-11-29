extends "res://tools/qa153/probe.gd"

const Inspection = preload("res://tools/dragon_boss_inspection.gd")
const OPTIONS: Dictionary = {"dragon_id": "vyraketh", "dragon_depth": 4, "dragon_case": "encounter"}

func _prove() -> void:
	var scene: Control = await _new_run(Inspection.seed_for_options(OPTIONS))
	var run: Dictionary = Inspection.build(scene._run_engine, scene._combat_engine, scene._run_state, OPTIONS)
	scene._load_run_state(run)
	await _settle()
	scene._set_show_all_enemy_intents(true)
	await _settle()
	var board: Control = scene.board_view
	var meteorfall: bool = _has_meteorfall_damage_row(board)
	var resting: bool = scene._selected_card_index < 0 and not scene._animation_lock and not board.presentation.get("board_targeting", false)
	var details: bool = board.presentation.get("show_all_enemy_intents", false)
	var passed: bool = resting and details and meteorfall
	await _capture("meteorfall-at-rest")
	viewport.queue_free()
	await process_frame
	passed = passed and _capture_ok
	print("QA153 METEORFALL %s resting=%s details=%s ranged_damage=%s" % ["PASS" if passed else "FAIL", resting, details, meteorfall])
	quit(0 if passed else 1)

func _has_meteorfall_damage_row(board: Control) -> bool:
	if board._keyword_icon_textures.get("ranged") == null: return false
	for entry: Dictionary in board._hud_layout_entries_cache:
		var layout: Dictionary = entry.get("layout", {})
		if layout.get("intent_name") != "Meteorfall": continue
		for row: Array in layout.get("rows", []):
			var marks: bool = false
			var damage: bool = false
			for token: Dictionary in row:
				marks = marks or token.get("icon") == "cinder_marks"
				damage = damage or (token.get("icon") == "ranged" and int(token.get("value", 0)) > 0)
			if marks and damage: return true
	return false
