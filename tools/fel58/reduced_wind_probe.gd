extends "res://tools/fel58/forced_movement_preview_probe.gd"

const Wind = preload("res://scripts/enemy_mechanics/wind_view.gd")
const Data = preload("res://scripts/game_data.gd")
const PLAYBACK_FPS: int = 60
const ROUNDS: int = 3
const MAX_FRAME_DELTA: float = 0.02

var _board: Control
var _effect_frames: Dictionary = {}

func _capture_force_states() -> void:
	Engine.max_fps = PLAYBACK_FPS
	process_frame.connect(_sample_effects_frame)
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	_capture_viewport = SubViewport.new()
	_capture_viewport.size = VIEWPORT_SIZE
	_capture_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_capture_viewport)
	var instance: Node = load("res://scenes/run_scene.tscn").instantiate()
	_capture_viewport.add_child(instance)
	await _settle()
	var settings: Dictionary = SettingsStore.default_settings()
	settings["ui_scale"] = 1.0
	settings["reduced_motion"] = true
	instance.set("_settings", settings)
	await _install_combat_fixture(instance, "updraft", PREVIEW_SEED)
	var state: Dictionary = (instance.get("_combat_state") as Dictionary).duplicate(true)
	var crawler: Dictionary = state.enemies[0]
	var gale: Dictionary = crawler.duplicate(true)
	gale.merge({"id": 2, "type": "gale_herald", "pos": Vector2i(7, 5), "hp": 100, "max_hp": 100, "base_initiative": 13, "intent": Data.enemies()["gale_herald"]["intents"][0].duplicate(true)}, true)
	gale.intent.actions[0]["_wind_direction"] = Vector2i.RIGHT
	crawler.hp = 100
	crawler.max_hp = 100
	crawler.pos = Vector2i(5, 5)
	state.enemies = [crawler, gale]
	state.player.pos = Vector2i(4, 5)
	state.player.hp = 100
	state.player.max_hp = 100
	state.grid[5][6] = "wall"
	for x: int in [4, 5, 7]: state.grid[5][x] = "stone"
	state.wind = {"direction": Vector2i.RIGHT, "source_id": 2, "rounds_left": ROUNDS, "push": 1}
	var run: Dictionary = instance.get("_run_state")
	run["combat_state"] = state
	instance.set("_combat_state", state)
	instance.call("_mark_combat_preview_state_changed")
	instance.call("_refresh_ui")
	await _settle()
	_board = instance.get("board_view")
	_board.set_submission_performance_instrumentation_enabled(true)
	for round_index: int in range(1, ROUNDS + 1):
		var start: int = _effect_frames.size()
		var markers: int = Wind.collision_markers(_board).size()
		await instance.call("_on_pass_turn_pressed")
		await _settle()
		state = instance.get("_combat_state")
		_expect(instance._combat_engine.is_player_turn(state), "Reduced-motion round must return to player rest")
		print("FEL58 REDUCED WIND round=%d effects_frames=%d markers=%d->%d hp=%d" % [round_index, _effect_frames.size() - start, markers, Wind.collision_markers(_board).size(), state.player.hp])
	var measured: int = _effect_frames.size()
	var release: int = int(OS.get_environment("FEL58_R2_RELEASE_FRAMES"))
	if release > 0:
		var delta: float = absf(float(measured - release)) / release
		print("FEL58 REDUCED WIND total_frames=%d release_frames=%d delta_pct=%.2f" % [measured, release, delta * 100.0])
		_expect(delta <= MAX_FRAME_DELTA, "Effects redraws differ from release by more than 2%")
	else:
		print("FEL58 REDUCED WIND total_frames=%d" % measured)
	_board = null
	instance.queue_free()
	await _settle()
	_capture_viewport.queue_free()

func _sample_effects_frame() -> void:
	if not is_instance_valid(_board): return
	if _board._retained_draw_frame_layer_usec.has("effects"):
		_effect_frames[int(_board._retained_draw_frame_id)] = true
