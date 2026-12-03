extends "res://tools/fel81/capture.gd"
## Shared production-scene staging for the focused test, stills and movie.

const CASES := [
	{"card": "sidestep_slash", "near": Vector2i(4, 4)},
	{"card": "shield_charge", "near": Vector2i(4, 4)},
	{"card": "gust_step", "near": Vector2i(4, 5)},
	{"card": "spur_vault", "near": Vector2i(4, 4)},
]
const ILLEGAL_TILE := Vector2i(7, 6)

func _configure() -> bool:
	Settings.set_storage_path("user://fel82-settings.json")
	Store.set_storage_path("user://fel82-profile.json")
	Store.set_run_storage_path("user://fel82-run.save")
	Analytics.set_storage_dir("user://fel82-analytics")
	var settings: Dictionary = Settings.default_settings()
	settings["display_mode"] = Settings.DISPLAY_WINDOWED
	settings["ui_scale"] = UI_SCALE
	if not Settings.save_settings(settings) or not Store.save_data(Fixture.profile()): return false
	Settings.apply_settings(settings, root, false)
	root.size = SIZE
	canvas = SubViewport.new()
	canvas.size = SIZE
	canvas.disable_3d = true
	canvas.msaa_2d = root.msaa_2d
	canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED if dry else SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	if dry:
		var draw := HeadlessDraw.new()
		draw.process_priority = 1000
		canvas.add_child(draw)
	return true

func _start() -> Dictionary:
	dry = DisplayServer.get_name() == "headless"
	if not _configure(): return {}
	var base: Dictionary = Fixture.ordinary_fight()
	if base.is_empty() or not await _mount(base): return {}
	return base

func _select(base: Dictionary, card: String) -> bool:
	if not await _load(base, card): return false
	await scene._on_card_pressed(0)
	await _settle()
	return _check(scene._selected_card_index == 0, card + " selected")

func _enemy_hp(board_state: Dictionary) -> int:
	return int(board_state["enemies"][0]["hp"])

func _hint() -> Control:
	var feedback: CanvasLayer = scene.get("_target_click_feedback")
	return feedback.get_node_or_null("NoFollowupTargetHint") as Control if is_instance_valid(feedback) else null

func _hint_visible() -> bool:
	var hint: Control = _hint()
	return is_instance_valid(hint) and hint.visible

func _hint_faded_in() -> bool:
	return _hint_visible() and _hint().modulate.a == 1.0

func _board_point(tile: Vector2i) -> Vector2:
	return scene.board_view.get_global_transform_with_canvas() * scene.board_view.world_position_for_tile(tile)

func _published(tile: Vector2i, before_hp: int, strike: bool) -> bool:
	var shown: Dictionary = scene.board_view.combat_state
	return shown["player"]["pos"] == tile and (
		_enemy_hp(shown) < before_hp if strike else _enemy_hp(shown) == before_hp
	)

func _finish(error: String) -> void:
	if is_instance_valid(scene):
		scene.queue_free()
		await _settle()
	if is_instance_valid(canvas):
		canvas.queue_free()
		await _settle()
	preload("res://scripts/presentation_clock.gd").release_shutdown_callables()
	if not error.is_empty(): printerr("FEL82 FAILED " + error)
	quit(0 if error.is_empty() else 1)

func _check(ok: bool, description: String) -> bool:
	if not ok: printerr("FEL82 FAILED " + description)
	return ok
