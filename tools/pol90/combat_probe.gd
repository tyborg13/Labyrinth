extends RefCounted

const GameData = preload("res://scripts/game_data.gd")
const Palette = preload("res://scripts/ui_palette.gd")

const Round2 = preload("./round2_combat.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const CombatFixture = preload("res://tests/suites/board_surface_suite.gd")
const TileTooltip = preload("res://scripts/board_tile_tooltip.gd")
const LoopContext = preload("res://scripts/tooltip_loop_context.gd")
const BossFixture = preload("res://tests/suites/boss_area_rules_suite.gd")
const BossMarks = preload("res://scripts/boss_area_marks.gd")
const BattlefieldHud = preload("res://scripts/battlefield_rule_hud.gd")
const RuleFixture = preload("res://tests/suites/battlefield_rules_suite.gd")
const Forecast = preload("res://scripts/pass_forecast_focus_tooltip.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Tutorials = preload("res://scripts/contextual_combat_tutorial.gd")
const Previews = preload("res://scripts/item_preview_builders.gd")
const TooltipStack = preload("res://scripts/card_focus_tooltip_stack.gd")
const LIGHT_TILE := Vector2i(4, 4)
const LIGHT_RADIUS := 1
const SECOND_LIGHT_RADIUS := 4
const METEOR_DAMAGE := 8
const ALTERNATE_MARK_DAMAGE := 5
const BOSS_ID := "tharokh"
const BOSS_MOVE := "faultline"
const BOSS_OUTCROP_ID := "pol90-outcrop"
const BOSS_OUTCROP_HP := 4
const FORECAST_EXPOSE := 3
const BOSS_EXPOSE := 4
const BATTLEFIELD_DAMAGE := 4
const FORECAST_STAGGER := 6
const RELIC_HOVERS := {
	"static_soles": ["vision", 2],
	"eclipse_mantle": ["illusion", 2],
	"waxen_effigy": ["illusion", 2],
	"vaulting_sigil": ["stagger", 2],
	"breaking_wheel": ["stagger", null],
}

var proof: SceneTree

func run() -> void:
	var engine := Combat.new()
	var battle: Dictionary = CombatFixture.fixture(engine)
	var combat = await _mount_combat(battle)
	var board: Control = combat.get("board_view")
	battle["umbra"]["light_sources"] = [{"id": "pol90-light", "pos": LIGHT_TILE, "radius": LIGHT_RADIUS, "remaining_activations": -1}]
	await _submit_combat(combat, battle)
	var mouse: String = board._get_tooltip(board._tile_center(LIGHT_TILE))
	var light: String = _entry_text(mouse, "Light")
	var light_expected: String = Icons.description("illuminate", LIGHT_RADIUS)
	var light_first: bool = light == light_expected and board.controller_tooltip_for_tile(LIGHT_TILE) == mouse
	battle["umbra"]["light_sources"][0]["radius"] = SECOND_LIGHT_RADIUS
	await _submit_combat(combat, battle)
	var light_second: bool = _entry_text(board.controller_tooltip_for_tile(LIGHT_TILE), "Light") == Icons.description("illuminate", SECOND_LIGHT_RADIUS)
	var audit: Dictionary = _audit_hovers(combat, board, battle)
	proof._decision(1, light + " | " + str(audit["text"]), light_first and light_second and bool(audit["passed"]) and Icons.description("illuminate").contains("within X"))
	battle["umbra"]["light_sources"] = []
	var hero: Vector2i = battle["player"]["pos"]
	var enemy: Vector2i = battle["enemies"][0]["pos"]
	var meteor := {"tiles": [hero, hero + Vector2i.DOWN, enemy], "damage": METEOR_DAMAGE, "surface": "fire"}
	battle["meteor_marks"] = [meteor]
	await _submit_combat(combat, battle)
	var meteor_text: String = _marked_body(board, hero)
	var grouped: String = _registered_text(board, "Marked")
	var badges_match: bool = _marked_badges_match(board)
	var unoccupied: Vector2i = hero + Vector2i.DOWN
	var unoccupied_parity: bool = board._get_tooltip(board._tile_center(unoccupied)) == board.controller_tooltip_for_tile(unoccupied)
	var meteor_expected: String = proof.METEOR_EXPECTED
	var marked_standing: String = proof.METEOR_STANDING
	var resolved: Dictionary = engine.SurfaceCardRules.resolve_meteor_marks(engine, battle.duplicate(true))
	var resolved_correctly: bool = int(battle["player"]["hp"]) - int(resolved["player"]["hp"]) == METEOR_DAMAGE and int(battle["enemies"][0]["hp"]) - int(resolved["enemies"][0]["hp"]) == METEOR_DAMAGE
	var variants_ok: bool = true
	for surface: String in ["", "ice"]:
		meteor["surface"] = surface
		meteor["damage"] = ALTERNATE_MARK_DAMAGE
		await _submit_combat(combat, battle)
		var expected: String = "At the start of your next turn this tile takes 5 damage" + (" and becomes Ice." if surface == "ice" else ".")
		var detail: String = _marked_body(board, hero)
		var badge: String = _registered_text(board, "Marked")
		variants_ok = variants_ok and detail == expected + "\n" + marked_standing and badge.get_slice("\n", 1) == expected \
			and _marked_badges_match(board)
	proof._decision(2, meteor_text.replace("\n", " ") + " | badge: " + grouped.trim_prefix("Marked\n").replace("\n", " "),
		meteor_text == meteor_expected + "\n" + marked_standing
		and grouped.get_slice("\n", 1) == meteor_expected and badges_match
		and variants_ok and resolved_correctly and unoccupied_parity)

	var boss_battle: Dictionary = BossFixture.fixture(BOSS_ID)
	var outcrop: Vector2i = boss_battle["player"]["pos"] + Vector2i.RIGHT
	boss_battle["terrain"].append({"id": BOSS_OUTCROP_ID, "kind": "crag_outcrop", "owner_kind": "enemy", "owner_id": 1, "pos": outcrop, "hp": BOSS_OUTCROP_HP})
	BossFixture.declare(engine, boss_battle, BOSS_MOVE)
	var marks: Array[Vector2i] = BossMarks.tiles(boss_battle, boss_battle["enemies"][0])
	proof._expect(not marks.is_empty(), "Authored boss action declares a fixed area")
	hero = boss_battle["player"]["pos"]
	proof._expect(marks.has(hero), "The player stands in the declared area")
	await _submit_combat(combat, boss_battle)
	var boss_text: String = TileTooltip.plain_text(TileTooltip.decode(board.controller_tooltip_for_tile(hero)))
	var boss_line: String = boss_text.get_slice("\n", boss_text.get_slice_count("\n") - 1)
	var mouse_boss: String = _registered_text(board, "Faultline")
	proof._decision(3, boss_line, boss_line == "You are standing in the area." and mouse_boss.ends_with(boss_line))
	if not proof._capture_before: await Round2.run(self, combat, engine)
	combat.free()

func _mount_combat(battle: Dictionary) -> Node:
	var scene: Node = load("res://scenes/run_scene.tscn").instantiate()
	proof._viewport.add_child(scene)
	await proof._settle()
	var progression: Dictionary = scene.get("_progression")
	for prompt: String in Tutorials.prompt_ids(): progression = Tutorials.resolve_progression(progression, prompt)
	scene.set("_progression", progression)
	var run: Dictionary = scene.get("_run_state")
	run["mode"] = "combat"
	run["current_room"] = battle["room_coord"]
	run["current_room_layout"] = {"grid": battle["grid"], "coord": battle["room_coord"], "type": "combat", "name": battle["room_name"]}
	await _submit_combat(scene, battle)
	return scene

func _submit_combat(scene: Node, battle: Dictionary) -> void:
	(scene.get("_run_state") as Dictionary)["combat_state"] = battle
	scene.set("_combat_state", battle)
	scene.call("_mark_combat_preview_state_changed")
	scene.call("_refresh_ui")
	await proof._settle()

func _entry_text(encoded: String, title: String) -> String:
	for entry: Dictionary in TileTooltip.decode(encoded):
		if entry["title"] == title: return entry["description"]
	return ""

func _registered_text(board: Control, title: String, tile: Variant = null) -> String:
	for source: Control in LoopContext.tooltip_sources(board):
		for entry: Dictionary in source.get("_tile_tooltip_regions").values():
			if (tile == null or tile == entry.get("tile")) and str(entry["tooltip"]).begins_with(title + "\n"): return entry["tooltip"]
	return ""

func _marked_body(board: Control, tile: Vector2i) -> String:
	for entry: Dictionary in TileTooltip.decode(board.controller_tooltip_for_tile(tile)):
		if entry["title"] == "Marked" and entry["icon"] == "marked": return entry["description"]
	return ""

func _marked_badges_match(board: Control) -> bool:
	var found: bool = false
	for source: Control in LoopContext.tooltip_sources(board):
		for entry: Dictionary in source.get("_tile_tooltip_regions").values():
			var badge: String = entry["tooltip"]
			if not badge.begins_with("Marked\n"): continue
			found = true
			if badge != "Marked\n" + _marked_body(board, entry["tile"]): return false
	return found

func _audit_hovers(scene: Node, board: Control, battle: Dictionary) -> Dictionary:
	var tips := PackedStringArray()
	var passed: bool = true
	var hud := BattlefieldHud.new()
	proof._viewport.add_child(hud)
	for id: String in ["frostbite", "lightning_storm"]:
		hud.set_combat_state({"battlefield_rule": RuleFixture.rule(id, {"damage": BATTLEFIELD_DAMAGE})}, null)
		tips.append(hud.tooltip_text.get_slice("\n", 1))
		passed = passed and hud.tooltip_text.ends_with("%d damage." % BATTLEFIELD_DAMAGE)
	hud.free()
	var chip := Button.new()
	proof._viewport.add_child(chip)
	var rows: Array[Dictionary] = Forecast.rows(
		{"status_gains": {"expose": FORECAST_EXPOSE, "stagger": FORECAST_STAGGER},
			"status_amounts": {"expose": FORECAST_EXPOSE, "stagger": FORECAST_STAGGER}}, [], {"health": Palette.DANGER})
	Forecast.configure(chip, rows)
	var forecast_tips := PackedStringArray()
	for icon: TextureRect in chip.find_children("*", "TextureRect", true, false):
		if not icon.tooltip_text.is_empty():
			forecast_tips.append(icon.tooltip_text)
			tips.append(icon.tooltip_text.get_slice("\n", 1))
	passed = passed and forecast_tips.has(Icons.tooltip("expose", FORECAST_EXPOSE)) \
		and forecast_tips.has(Icons.tooltip("stagger", FORECAST_STAGGER))
	chip.free()
	scene.call("_refresh_boss_status_row", {"expose": BOSS_EXPOSE})
	var boss_expose: Control = scene.get("_boss_status_cells")["expose"]["cell"]
	tips.append(boss_expose.tooltip_text.get_slice("\n", 1))
	passed = passed and boss_expose.tooltip_text == Icons.tooltip("expose", BOSS_EXPOSE)
	var enemy: Dictionary = battle["enemies"][0].duplicate(true)
	enemy["role"] = "enemy"
	var saved_shown: Dictionary = board.presentation
	var shown: Dictionary = saved_shown.duplicate()
	shown["enemy_threat_previews"] = [{"enemy_key": board._enemy_hud_actor_key(enemy), "light_start_expose": 2}]
	board.presentation = shown
	var intent_tip: Array = _light_row(board, enemy)
	var lights: Array = (shown["umbra_light_sources"] as Array).duplicate()
	lights.append({"id": "pol90-competing-light", "pos": enemy["pos"], "radius": LIGHT_RADIUS})
	shown["umbra_light_sources"] = lights
	var competing_row: Array = _light_row(board, enemy)
	var competing_tip: String = Icons.token_tooltip(competing_row[0]) if not competing_row.is_empty() else ""
	board.presentation = saved_shown
	var expected_radius: Variant = null if proof._capture_before else SECOND_LIGHT_RADIUS
	proof._expect(competing_tip == Icons.tooltip("illuminate", expected_radius), "Intent Light uses the largest covering radius")
	for token: Dictionary in intent_tip:
		tips.append(Icons.token_tooltip(token).get_slice("\n", 1))
	passed = passed and intent_tip.size() == 2 and Icons.token_tooltip(intent_tip[0]) == Icons.tooltip("illuminate", SECOND_LIGHT_RADIUS) and Icons.token_tooltip(intent_tip[1]) == Icons.tooltip("expose", 2)
	var relic_hovers: Dictionary = _audit_relic_hovers()
	tips.append_array(relic_hovers["text"])
	passed = passed and bool(relic_hovers["passed"])
	return {"text": " | ".join(tips), "passed": passed}

func _audit_relic_hovers() -> Dictionary:
	var tips := PackedStringArray()
	var passed: bool = true
	var owner := Button.new()
	proof._viewport.add_child(owner)
	var stack := TooltipStack.new()
	proof._viewport.add_child(stack)
	for id: String in RELIC_HOVERS:
		var spec: Array = RELIC_HOVERS[id]
		var relic: Dictionary = GameData.relic_def(id)
		stack.show_relic(owner, relic)
		var body: String = ""
		var matches: int = 0
		for entry: Dictionary in stack.get("_entries"):
			if entry.get("semantic_key") == spec[0]:
				body = entry["description"]
				matches += 1
		var native: Control = Previews.relic_tooltip(id)
		var native_text: String = proof._labels_text(native)
		var expected: String = Icons.description(spec[0], spec[1])
		var matches_definition: bool = matches == 1 and body == expected and native_text.count(expected) == 1
		if id == "breaking_wheel":
			proof._expect(matches_definition, "Breaking Wheel keeps the generic Stagger definition")
		else:
			tips.append("%s: %s" % [id, body])
		passed = passed and matches_definition
		native.free()
	stack.free()
	owner.free()
	return {"text": tips, "passed": passed}

func _light_row(board: Control, enemy: Dictionary) -> Array:
	for row: Array in board._intent_rows_for_unit(enemy, {}):
		if row.size() == 2 and row[0].get("icon") == "illuminate": return row
	return []
