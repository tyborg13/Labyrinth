extends SceneTree

const Fixtures = preload("res://tools/fel83/fixtures.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const InitialGraph = preload("res://scripts/initial_run_graph.gd")
const Progression = preload("res://scripts/progression_store.gd")
const RunScene = preload("res://scenes/run_scene.tscn")
const Guided = preload("res://scripts/guided_combat_scenario.gd")
const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const DECK_OUTPUT := Vector2i(1280, 800)
const DECK_CANVAS := Vector2i(1669, 1043)
const DECK_UI_SCALE := 1.15
const DESKTOP_OUTPUT := Vector2i(1920, 1080)
const FIGHTS := ["early", "crowded", "dragon"]
const ZOOM_RANGES := {"early": Vector2(1.2499, 1.2501), "crowded": Vector2(1.08, 1.10), "dragon": Vector2(1.0, 1.0001)}
const RELEASE_SNAPSHOT := "res://tools/fel88/release_snapshots.json"
const SETTLE_SECONDS := 0.8
const FRAME_SETTLE_COUNT := 2

var failures: int = 0
var serial: int = 0

func mount(state: Dictionary, deck: bool, modality: String, reduced: bool = false, framing_probe: RefCounted = null) -> Control:
	serial += 1
	Settings.set_storage_path("user://fel88_settings.json")
	var settings := Settings.default_settings()
	settings["ui_scale"] = DECK_UI_SCALE if deck else 1.0
	settings["edge_smoothing"] = Settings.STEAM_DECK_EDGE_SMOOTHING_DEFAULT if deck else Settings.EDGE_SMOOTHING_HIGH
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["reduced_motion"] = reduced
	Settings.save_settings(settings)
	Settings.apply_settings(settings, root, false)
	Progression.set_storage_path("user://fel88_%d_profile.json" % serial)
	Progression.set_run_storage_path("user://fel88_%d_run.save" % serial)
	root.get_node("InputRouter").set_forced_state_for_test(modality, "steam_deck" if deck else "xbox")
	var viewport := SubViewport.new()
	viewport.size = DECK_OUTPUT if deck else DESKTOP_OUTPUT
	viewport.size_2d_override = DECK_CANVAS if deck else DESKTOP_OUTPUT
	viewport.size_2d_override_stretch = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	Settings.inherit_edge_smoothing(viewport, root)
	var scene: Control = RunScene.instantiate()
	if framing_probe != null: scene._compact_board_framing = framing_probe
	root.set_meta(InitialGraph.SEED_OVERRIDE, state["seed"])
	viewport.add_child(scene)
	root.remove_meta(InitialGraph.SEED_OVERRIDE)
	await process_frame
	scene._load_run_state(state.duplicate(true))
	scene._close_dialogue()
	await settle()
	check(scene.get_viewport_rect().size == Vector2(viewport.size_2d_override), "logical canvas")
	check(is_equal_approx(root.content_scale_factor, float(settings["ui_scale"])), "UI scale")
	check(not scene._animation_lock, "opening has settled")
	return scene

func unmount(scene: Control) -> void:
	scene.get_viewport().queue_free()
	await process_frame
	await process_frame

func settle(seconds: float = SETTLE_SECONDS) -> void:
	await create_timer(seconds).timeout
	for frame: int in range(FRAME_SETTLE_COUNT):
		await process_frame

func check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		printerr("FEL88 FAIL " + message)
	return condition

static func snapshot(scene: Control) -> String:
	var nav: Dictionary = scene.board_view.navigation_snapshot()
	return JSON.stringify({
		"navigation": {
			"zoom": nav["zoom"], "pan": _point(nav["pan"]),
			"min_zoom": nav["min_zoom"], "max_zoom": nav["max_zoom"],
			"pan_limits": _rect(nav["pan_limits"]), "content_rect": _rect(nav["content_rect"]),
		},
		"controller_region": scene._controller_region,
		"controller_tile": _point(Vector2(scene._controller_board_tile)),
		"controller_hand_focused": scene._controller_hand_focused,
		"controller_hand_index": scene._controller_hand_index,
		"pointer_hand_tucked": scene._pointer_hand_tucked,
		"hovered_card_index": scene._hovered_card_index,
		"hand_height": scene.hand_row.custom_minimum_size.y,
		"tooltips": scene._card_focus_tooltip_stack.visible,
	}, "", true, true)

static func _point(vector: Vector2) -> Array:
	return [vector.x, vector.y]

static func _rect(rect: Rect2) -> Array:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]

func check_zoom_ratio(scene: Control, name: String) -> void:
	var board: Control = scene.board_view
	var ratio: float = float(board.navigation_snapshot()["zoom"]) / board._default_navigation_zoom_for_viewport()
	var expected: Vector2 = ZOOM_RANGES[name]
	check(ratio >= expected.x and ratio <= expected.y, "%s expected zoom %s, got %.5f" % [name, expected, ratio])

static func tutorial_fight(early: Dictionary) -> Dictionary:
	var state: Dictionary = early.duplicate(true)
	state["seeded"] = false
	state[Guided.RUN_ELIGIBILITY_KEY] = true
	state["progression"] = Tutorial.restart_tutorial(state["progression"])
	state["combat_state"] = Guided.prepare_for_run(state, state["combat_state"])
	return state

static func camera_button(board: Control, button: MouseButton, double_click: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.double_click = double_click
	event.position = board.size * 0.5
	board._gui_input(event)

static func advance_turn(scene: Control) -> bool:
	# The headless renderer never emits frame_post_draw. Resolve the production
	# activation steps and feed the committed result into the real handoff.
	var state: Dictionary = scene._combat_state
	var engine: RefCounted = scene._combat_engine
	var scheduled: Dictionary = engine.finish_player_activation(state)
	var result: Dictionary = engine.advance_to_next_player_turn_with_steps(scheduled)
	var next: Dictionary = result["state"]
	if not engine.is_player_turn(next) or int(next["turn"]) <= int(state["turn"]): return false
	scene._run_state = scene._run_engine.set_combat_state(scene._run_state, next)
	scene._sync_combat_state_from_run()
	scene._board_presentation.clear()
	scene._finish_enemy_round_player_handoff()
	return true
