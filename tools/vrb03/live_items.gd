extends SceneTree
const Combat = preload("res://scripts/combat_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const Display = preload("res://scripts/card_display_overrides.gd")
const EnemyFixture = preload("res://tests/suites/enemy_surface_acceptance_suite.gd")
const Hover = preload("res://scripts/card_keyword_hover.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const ItemFixture = preload("res://tests/suites/relic_u8_suite.gd")
const Maneuver = preload("res://scripts/maneuver_rules.gd")
const RunScene = preload("res://scripts/run_scene.gd")
const LIVE_SAND_AMOUNT := 9
const TEST_STATUS_AMOUNT := 1
const BULWARK_ALLY_TILE := Vector2i(3, 3)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var engine := Combat.new()
	var state: Dictionary = ItemFixture.state(engine, ["alchemists_retort"], ["whetstone"])
	var card: Dictionary = engine.card_def("whetstone", state)
	var display: Dictionary = Display.for_card("whetstone", state, card)
	print("LIVE Whetstone Retort amount=", card["actions"][0]["damage"],
		" text=", Display.rules_text("whetstone", card, display["summary_rows"]))
	var sand: Dictionary = Data.card_def("hourglass_sand")
	for action: Dictionary in sand["actions"]:
		if action["type"] == "quicken": action["amount"] = LIVE_SAND_AMOUNT
	print("LIVE Hourglass Sand amount=", LIVE_SAND_AMOUNT,
		" text=", Display.rules_text("hourglass_sand", sand, Icons.rows_for_card(sand)))

	for id: String in ["empty_husk", "whetstone", "capacitor"]:
		var entries: Array[Dictionary] = Hover.entries_for_card(id, Icons.rows_for_card(Data.card_def(id)))
		print("CHECK HOVER ", id, " ", JSON.stringify(entries.map(func(entry: Dictionary) -> String:
			return entry["title"] + " / " + entry["description"])))

	var scene := RunScene.new()
	for tracker_action: Dictionary in [
		Data.card_def("smelling_salts")["actions"][0],
		{"type": "surface_relocate"},
		sand["actions"][0],
		card["actions"][0],
	]:
		print("TRACKER ", tracker_action["type"], " text=", scene._action_step_action_name(tracker_action))
	scene.free()

	for statuses: Array in [["shock"], ["immobilize", "shock"], []]:
		var starter: Dictionary = ItemFixture.state(engine, [], ["smelling_salts"])
		for status: String in statuses:
			starter["player"][status] = TEST_STATUS_AMOUNT
		var before: Dictionary = engine.prepare_player_card(starter, 0)
		var cleanse: Dictionary = engine.card_play_actions("smelling_salts", before)[0]
		var after: Dictionary = engine.apply_player_action(before, cleanse)
		print("LIVE Smelling Salts statuses=", JSON.stringify(statuses),
			" float=", Maneuver.presentation_entry(before, after, cleanse, Vector2i.ZERO)["text"])

	var before: Dictionary = EnemyFixture._state(engine, "warden")
	before["enemies"].append(EnemyFixture.Base.enemy(2, BULWARK_ALLY_TILE))
	var action: Dictionary = EnemyFixture._intent(engine, "warden", "bulwark")["actions"][0]
	var after: Dictionary = engine._resolve_enemy_action(before.duplicate(true), 0, action)
	var step: Dictionary = engine._enemy_action_step(before, after, 0, action)
	var icon_script: Script = Icons
	var banner: String = str(icon_script.call("enemy_step_label", step)) if icon_script.has_method("enemy_step_label") else str(step["label"])
	print("GUARD bulwark receipt=", step["label"], " banner=", banner, " amount=", step["amount"])
	quit()
