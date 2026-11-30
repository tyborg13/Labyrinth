extends "res://tests/forced_movement_preview_probe.gd"

const Proof = preload("res://tools/fel58/marker_proof.gd")
const PREVIEW_SEED: int = 30091
const UNIT_STOP := Vector2i(6, 5)
const WALL_STOP := Vector2i(4, 7)

var _proof := Proof.new()

func _capture_force_states() -> void:
	_capture_viewport = SubViewport.new()
	_capture_viewport.size = VIEWPORT_SIZE
	_capture_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_capture_viewport)
	var instance: Node = load("res://scenes/run_scene.tscn").instantiate()
	_capture_viewport.add_child(instance)
	await _settle()
	var settings: Dictionary = SettingsStore.default_settings()
	settings["ui_scale"] = 1.0
	instance.set("_settings", settings)
	await _install_combat_fixture(instance, "updraft", PREVIEW_SEED)
	var state: Dictionary = (instance.get("_combat_state") as Dictionary).duplicate(true)
	state["enemies"] = [
		{"id": 1, "type": "crawler", "pos": FORCE_TARGET, "hp": 100, "max_hp": 100, "block": 0, "intent": {}},
		{"id": 2, "type": "crawler", "pos": UNIT_STOP, "hp": 100, "max_hp": 100, "block": 0, "intent": {}}
	]
	var run_state: Dictionary = (instance.get("_run_state") as Dictionary).duplicate(true)
	run_state["combat_state"] = state
	instance.set("_run_state", run_state)
	instance.set("_combat_state", state)
	instance.call("_mark_combat_preview_state_changed")
	instance.call("_refresh_ui")
	await _settle()
	await _arm_printed_card(instance)
	var board: Control = instance.get("board_view") as Control
	_hover_tile(instance, FORCE_TARGET)
	await _settle()
	await _capture_case(instance, board, "01_unit_collision", Vector2i(5, 5), UNIT_STOP)
	_proof.sample(board, "unit", 1)
	await _proof.check_cost(self, board, "card-unit")
	instance.call("_on_rotate_action_context_pressed")
	_hover_tile(instance, FORCE_TARGET)
	await _settle()
	await _capture_case(instance, board, "02_wall_collision", Vector2i(4, 6), WALL_STOP)
	_proof.sample(board, "wall", 2)
	await _proof.check_cost(self, board, "card-wall")
	_expect(_proof.marker_count == 2, "Both Push previews paint a collision marker")
	_proof.check_fallbacks(board, FORCE_TARGET)
	_proof.finish("card")
	_failures.append_array(_proof.failures)
	instance.queue_free()
	await _settle()
	_capture_viewport.queue_free()

func _save_screenshot(output_path: String) -> void:
	if DisplayServer.get_name() != "headless": await super._save_screenshot(output_path)
