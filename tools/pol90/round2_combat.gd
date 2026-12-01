extends RefCounted

const CombatFixture = preload("res://tests/suites/board_surface_suite.gd")
const Surface = preload("res://scripts/board_surface_rules.gd")
const Schedule = preload("res://scripts/pass_forecast_red_tiles.gd")
const Forecast = preload("res://scripts/pass_forecast_focus_tooltip.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Rules = preload("res://scripts/battlefield_rules/dispatcher.gd")
const BattlefieldHud = preload("res://scripts/battlefield_rule_hud.gd")
const ICE_TILE := Vector2i(3, 3)
const DISTANT_ENEMY := Vector2i(7, 6)
const ILLUSION_TILE := Vector2i(4, 4)
const ILLUSION_ID := 10

static func run(probe: RefCounted, scene: Node, engine: RefCounted) -> void:
	var board: Control = scene.get("board_view")
	var battle: Dictionary = CombatFixture.fixture(engine)
	await _expose(probe, scene, engine, battle)
	await _meteorfall(probe, scene, board, CombatFixture.fixture(engine))
	_light(probe, board, engine, CombatFixture.fixture(engine))
	_frostbite(probe, CombatFixture.fixture(engine))

static func _expose(probe: RefCounted, scene: Node, engine: RefCounted, battle: Dictionary) -> void:
	battle["player"]["expose"] = 1
	battle["enemies"][0]["pos"] = DISTANT_ENEMY
	Surface.place(battle, ICE_TILE, "ice")
	await probe._submit_combat(scene, battle)
	scene.set("_player_movement_selected", true)
	scene.set("_player_movement_action", engine.player_movement_action(battle))
	scene.set("_player_movement_target_tiles", engine.player_movement_targets(battle))
	var walked: Dictionary = scene._build_pass_preview_source_state_for_tile(ICE_TILE, false)
	scene.set("_player_movement_selected", false)
	var phase: Dictionary = engine.preview_revealed_enemy_actions_before_player_turn_with_steps(Schedule.schedule(engine, walked), true)
	var summary: Dictionary = scene._pass_preview_summary_for_phase_result(walked, phase)
	var rows: Array[Dictionary] = Forecast.rows(summary, [], {"health": Palette.DANGER, "unknown": Palette.TEXT_3})
	var chip := Button.new()
	probe.proof._viewport.add_child(chip)
	Forecast.configure(chip, rows)
	var tip: String = ""
	for icon: TextureRect in chip.find_children("*", "TextureRect", true, false):
		if icon.tooltip_text.begins_with("Expose\n"): tip = icon.tooltip_text
	var gain: int = int(summary.get("status_gains", {}).get("expose", 0))
	var projected: int = int(walked.get("player", {}).get("expose", 0))
	var value: String = ""
	for row: Dictionary in rows:
		if row.get("status_gain") == "expose": value = row["parts"][0]["text"]
	probe.proof._round2("expose", projected == 2 and gain == 1 and value == "+1" and tip == Icons.tooltip("expose", 2),
		"before=1 projected=%d chip=%s popup=%s" % [projected, value, JSON.stringify(tip.get_slice("\n", 1))])
	chip.free()

static func _meteorfall(probe: RefCounted, scene: Node, board: Control, battle: Dictionary) -> void:
	var hero: Vector2i = battle["player"]["pos"]
	var single: Vector2i = hero + Vector2i.DOWN
	var shared: Vector2i = hero + Vector2i.RIGHT
	var cast: Dictionary = {"tiles": [hero, shared, single], "damage": 8, "surface": "fire"}
	battle["meteor_marks"] = [cast, {"tiles": [shared, shared + Vector2i.DOWN], "damage": 8, "surface": "fire"}]
	await probe._submit_combat(scene, battle)
	var shared_text: String = probe._marked_body(board, shared)
	var single_text: String = probe._marked_body(board, single)
	var shared_badge: String = probe._registered_text(board, "Marked", shared).trim_prefix("Marked\n")
	var single_badge: String = probe._registered_text(board, "Marked", single).trim_prefix("Marked\n")
	var expected_shared: String = "At the start of your next turn this tile takes 16 damage and becomes Fire."
	var expected_single: String = probe.proof.METEOR_EXPECTED
	var overlap_badges_match: bool = probe._marked_badges_match(board)
	battle["meteor_marks"] = [cast]
	await probe._submit_combat(scene, battle)
	var uniform := PackedStringArray()
	var uniform_matches: bool = true
	for tile: Vector2i in cast["tiles"]:
		var text: String = probe._marked_body(board, tile)
		var expected: String = expected_single + ("\n" + probe.proof.METEOR_STANDING if tile == hero else "")
		uniform.append(text)
		uniform_matches = uniform_matches and text == expected
	var uniform_badge: String = probe._registered_text(board, "Marked").trim_prefix("Marked\n")
	probe.proof._round2("meteorfall", shared_text == expected_shared and shared_badge == shared_text
		and single_text == expected_single and single_badge == single_text and overlap_badges_match
		and uniform_matches and probe._marked_badges_match(board),
		"shared=%s single=%s uniform=%s badges=%s/%s/%s" % [
			JSON.stringify(shared_text), JSON.stringify(single_text), JSON.stringify(uniform), JSON.stringify(shared_badge),
			JSON.stringify(single_badge), JSON.stringify(uniform_badge)])

static func _light(probe: RefCounted, board: Control, engine: RefCounted, battle: Dictionary) -> void:
	var enemy: Dictionary = battle["enemies"][0].duplicate()
	enemy["role"] = "enemy"
	var saved: Dictionary = board.presentation
	var shown: Dictionary = saved.duplicate()
	shown["enemy_threat_previews"] = [{"enemy_key": board._enemy_hud_actor_key(enemy), "light_start_expose": 2}]
	shown["umbra_light_sources"] = [
		{"id": "pol90-radius-1", "pos": enemy["pos"], "radius": 1},
		{"id": "pol90-radius-2", "pos": enemy["pos"], "radius": 2}]
	board.presentation = shown
	var multiple: String = _light_tip(probe, board, enemy)
	battle["skill_ids"] = ["witchlight"]
	battle["illusions"] = [{"id": ILLUSION_ID, "pos": ILLUSION_TILE, "hp": 2, "max_hp": 2}]
	var sources: Array[Dictionary] = engine.effective_light_sources(battle)
	shown["umbra_light_sources"] = sources
	var illusion: String = _light_tip(probe, board, enemy)
	board.presentation = saved
	var expected: String = Icons.tooltip("illuminate", 1).replace("for the rest of combat", "while that Illusion lasts")
	probe.proof._round2("light", multiple == Icons.tooltip("illuminate", 2) and sources.size() == 1 and illusion == expected,
		"radius_1_and_2=%s witchlight=%s" % [JSON.stringify(multiple.get_slice("\n", 1)), JSON.stringify(illusion.get_slice("\n", 1))])

static func _light_tip(probe: RefCounted, board: Control, enemy: Dictionary) -> String:
	var row: Array = probe._light_row(board, enemy)
	return "" if row.is_empty() else Icons.token_tooltip(row[0])

static func _frostbite(probe: RefCounted, battle: Dictionary) -> void:
	var enemy: Dictionary = battle["enemies"][0]
	enemy["type"] = "rimejaw"
	battle["battlefield_rule"] = Rules.instance_for("rimejaw", int(enemy["id"]))
	var hud := BattlefieldHud.new()
	probe.proof._viewport.add_child(hud)
	hud.set_combat_state(battle, null)
	var text: String = hud.tooltip_text.get_slice("\n", 1)
	probe.proof._round2("frostbite", text == "On each Frostbite beat, each unit on Ice is Staggered 6.", JSON.stringify(text))
	hud.free()
