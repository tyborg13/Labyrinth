extends "res://tests/pre_battle_fixture.gd"
## Exact-size comparisons use identical controls and fixture data on both revisions.
const Combat = preload("res://scripts/combat_engine.gd")
const Inspection = preload("res://scripts/pre_battle_inspection_view.gd")
const Preview = preload("res://scripts/item_preview_builders.gd")
const Warband = preload("res://scripts/warband_combat_rules.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Skills = preload("res://scripts/skill_tree_library.gd")
const Typed = preload("res://scripts/typed_arrays.gd")

const OUTPUT := "user://probes/vrb02_round1/"
const SEED := 41027
const HERO := Vector2i(4, 5)
const ENEMY_TILE := Vector2i(3, 3)
const ALLY_TILE := Vector2i(4, 3)
const METEOR_TILE := Vector2i(2, 4)
const METEOR_DAMAGE := 5
const PROBE_HP := 24
const GRID_SIZE := 9
const PROBE_HAND := 3
const PROBE_LAYER := 100
const SHELL_ORIGIN := Vector2(320, 160)
const HOVER_ORIGIN := Vector2(1060, 140)
const EXPECTED_FRAMES := 10

var _plan_only: bool
var _captures: int
var _stage: Control
var _stage_layer: CanvasLayer


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_plan_only = "--plan-only" in OS.get_cmdline_user_args()
	_setup()
	if _plan_only:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.gui_embed_subwindows = true
	if not _plan_only: _expect(OS.get_environment("LABYRINTH_CEL_LOOK") == "all", "Cel look is enabled")
	var scene: Node = await _new_scene(_state("grave_surgeon", "field_brace"))
	var board: Control = scene.board_view
	var actor_key: String = _expand(scene)
	await _snapshot("01_field_brace_row")
	var tip: String = board.enemy_intent_tooltip(actor_key)
	_expect(tip.contains("guarded unit"), "Field Brace tooltip describes ground removal")
	var popup: Control = board._make_custom_tooltip(tip)
	_place(popup, HOVER_ORIGIN)
	await _snapshot("02_field_brace_tooltip")
	_clear()

	var unit: Dictionary = board.combat_state["enemies"][0]
	_place(Inspection.build(scene, unit, true), SHELL_ORIGIN)
	await _snapshot("03_field_brace_bestiary")
	_clear()

	_install(scene, _state("gust_shrike", "hover"))
	_expand(scene)
	await _snapshot("04_gust_shrike_hover")
	scene.queue_free()
	await _settle()

	var preview := Preview.new()
	for pair: Array in [["05_geode_outcrop", "geode"], ["06_reprise_health", "reprise"], ["07_bitter_tonic_merchant", "bitter_tonic"]]:
		# RunScene's merchant hover shares this card-and-keyword builder.
		_place(preview.card_tooltip(pair[1]), SHELL_ORIGIN)
		await _snapshot(pair[0])
		_clear()
	var relic: Control = Preview.relic_tooltip("quartermasters_ledger")
	var skill: Control = Preview.text_tooltip("Makeshift Tool\n" + Skills.description("makeshift_tool"))
	var comparison := HBoxContainer.new()
	comparison.add_child(relic)
	comparison.add_child(skill)
	_place(comparison, SHELL_ORIGIN)
	await _snapshot("08_quartermaster_and_makeshift")
	_clear()

	scene = await _new_scene(_state("gust_shrike", "hover", true))
	board = scene.board_view
	var tile_tip: String = board.controller_tooltip_for_tile(METEOR_TILE)
	_expect(not tile_tip.is_empty(), "Meteorfall tile has a tooltip")
	_place(board._make_custom_tooltip(tile_tip), HOVER_ORIGIN)
	await _snapshot("09_meteorfall_mark_and_tooltip")
	_clear()
	var objective: Dictionary = {"special_type": "warband", "special_variant": "lightning"}
	var order: String = Warband.order_line(objective)
	_expect(not order.is_empty(), "Dynamo order is present")
	scene.set("_pre_battle_preview_run_state", {"combat_state": {"objective": objective}})
	var captain: Dictionary = {"id": 1, "type": "storm_capacitor", "is_leader": true, "hp": int(GameData.enemy_def("storm_capacitor")["max_hp"])}
	var dynamo: Control = Inspection.build(scene, captain, true)
	_expect(dynamo.find_child("WarbandCaptainOrder", true, false) != null, "Dynamo uses the real pre-battle order row")
	_place(dynamo, SHELL_ORIGIN)
	await _snapshot("10_dynamo_order")
	_clear()
	scene.queue_free()
	_expect(_captures == EXPECTED_FRAMES, "Every requested proof state was reached")
	print("VRB02 CAPTURE %s: %d states at 1920x1080, UI scale 1.0" % ["PLAN" if _plan_only else "PASS", _captures])
	if not _plan_only: print("VRB02_PROOF_DIR=" + ProjectSettings.globalize_path(OUTPUT))
	quit(1 if _failed else 0)


func _state(enemy_type: String, intent_id: String, meteor: bool = false) -> Dictionary:
	var grid: Array = []
	for y: int in GRID_SIZE:
		var row: Array = []
		row.resize(GRID_SIZE)
		row.fill("floor")
		grid.append(row)
	var enemy_hp: int = int(GameData.enemy_def(enemy_type)["max_hp"])
	var ally_hp: int = int(GameData.enemy_def("crawler")["max_hp"])
	var layout: Dictionary = {"name": "VRB02", "coord": Vector2i.ZERO, "type": "combat", "depth": 1,
		"grid": grid, "player_start": HERO, "umbra_stage": "clear", "terrain": [], "traps": [], "loot": [],
		"enemies": [{"id": 1, "type": enemy_type, "pos": ENEMY_TILE, "hp": enemy_hp, "max_hp": enemy_hp},
			{"id": 2, "type": "crawler", "pos": ALLY_TILE, "hp": ally_hp, "max_hp": ally_hp}]}
	var deck: Array[String] = Typed.strings(["geode", "reprise", "bitter_tonic"])
	var combat_state: Dictionary = Combat.new().create_combat(SEED, layout, {
		"hp": PROBE_HP, "max_hp": PROBE_HP, "deck_cards": deck,
		"relics": [], "hand_size": PROBE_HAND, "heal_bonus": 0})
	for intent: Dictionary in GameData.enemy_def(enemy_type)["intents"]:
		if intent["id"] == intent_id:
			combat_state["enemies"][0]["intent"] = intent
			break
	combat_state["current_actor"] = {"kind": "player", "key": "player"}
	if meteor:
		var tiles: Array[Vector2i] = Typed.vector2i([METEOR_TILE])
		combat_state["meteor_marks"] = [{"tiles": tiles, "surface": "fire", "damage": METEOR_DAMAGE}]
	var profile: Dictionary = ProgressionStore.default_data()
	var run_state: Dictionary = RunEngine.new().create_new_run(SEED, profile)
	run_state["mode"] = "combat"
	run_state["current_room_layout"] = layout
	run_state["combat_state"] = combat_state
	return run_state


func _new_scene(state: Dictionary) -> Node:
	var scene: Node = load("res://scenes/run_scene.tscn").instantiate()
	_viewport.add_child(scene)
	await _settle()
	_install(scene, state)
	return scene


func _install(scene: Node, state: Dictionary) -> void:
	scene.call("_close_dialogue")
	var progression: Dictionary = scene.get("_progression")
	for id: String in Tutorial.prompt_ids():
		progression = Tutorial.resolve_progression(progression, id)
	scene.set("_progression", progression)
	scene.set("_run_state", state)
	scene.set("_combat_state", state["combat_state"])
	scene.set("_animation_lock", false)
	scene.call("_mark_combat_preview_state_changed")
	scene.call("_refresh_ui")
	scene.call("_refresh_contextual_combat_tutorial")
	_expect(is_equal_approx(float(scene.get("_settings").get("ui_scale", 0)), 1.0), "Capture uses 100% UI scale")


func _expand(scene: Node) -> String:
	var enemy: Dictionary = scene.get("_combat_state")["enemies"][0]
	var actor_key: String = "enemy_%d" % int(enemy["id"])
	scene.set("_turn_order_hovered_enemy_key", actor_key)
	scene.call("_refresh_ui")
	var board: Control = scene.board_view
	var expanded: bool = board._visible_units().any(func(unit: Dictionary) -> bool:
		return unit.get("key") == actor_key and board._enemy_intent_expanded(unit))
	_expect(expanded, "Hover expands the selected enemy intent row")
	return actor_key


func _place(panel: Control, at: Vector2) -> void:
	_expect(panel != null, "Requested native panel was constructed")
	if panel == null: return
	if not is_instance_valid(_stage):
		_stage_layer = CanvasLayer.new()
		_stage_layer.layer = PROBE_LAYER
		_viewport.add_child(_stage_layer)
		_stage = Control.new()
		_stage_layer.add_child(_stage)
	panel.position = at
	_stage.add_child(panel)


func _clear() -> void:
	if is_instance_valid(_stage_layer):
		_stage_layer.free()
	_stage_layer = null
	_stage = null


func _snapshot(name: String) -> void:
	await _settle()
	_captures += 1
	if not _plan_only:
		var path: String = OUTPUT + name + ".png"
		await _capture(path)
		print(ProjectSettings.globalize_path(path))
