extends "res://tools/qa152/undo.gd"
## The review's departure cases share the real Crawler fixture and ID census.

const Witness = preload("res://tools/qa152/forecast_witness.gd")
const Committed = preload("res://scripts/battlefield_rules/committed.gd")
const PENDING_FRAMES := 120
const RETIRE_FRAMES := 12
const DEPARTURE_FRAMES := 600

func _run() -> void:
	var path: String = OS.get_environment("QA152_DEPARTURE")
	if path.is_empty(): path = "free"
	if path not in ["free", "save_quit", "window_close", "turn_warm_window_close"]:
		push_error("QA152 FORECAST unknown departure case " + path)
		quit(2)
		return
	if not await _setup_fixture():
		quit(2)
		return

	var warm: bool = path == "turn_warm_window_close"
	if warm and not await _prepare_next_turn():
		print("QA152 FORECAST next_turn_missing case=%s" % path)
		quit(2)
		return
	var engine_id: int = _scene._combat_engine.get_instance_id()
	Witness.hold_after_turn_setup(_scene._combat_engine)
	if warm:
		# Exercise the real handoff warmer with a cold forecast for the new turn.
		_scene._pass_preview_cache.clear()
		_scene._pass_preview_cache_order.clear()
		_scene._combat_forecast_cache.clear()
		_scene._schedule_pass_preview_cache_warm(true)
	else:
		_scene._on_board_tile_clicked(HERO)
		_scene._on_board_tile_clicked(FIRST_TILE)
	var ids: Array[int]
	for frame: int in range(PENDING_FRAMES):
		await process_frame
		ids = _pending_turn_ids(warm)
		if not ids.is_empty(): break
	if ids.is_empty():
		print("QA152 FORECAST pending_turn_missing case=%s" % path)
		quit(1)
		return
	print("QA152 FORECAST pending case=%s locked=%s" % [path, _scene._animation_lock])

	match path:
		"free":
			current_scene = null
			_scene.queue_free()
			for frame: int in range(RETIRE_FRAMES): await process_frame
		"save_quit":
			_scene._on_save_and_quit_pressed()
			for frame: int in range(DEPARTURE_FRAMES):
				if not is_instance_valid(_scene) and is_instance_valid(current_scene): break
				await process_frame
		_:
			if warm: process_frame.disconnect(_headless_frame)
			root.tree_exiting.connect(_on_window_exit.bind(path), CONNECT_ONE_SHOT)
			root.close_requested.emit()
			for frame: int in range(DEPARTURE_FRAMES): await process_frame
			print("QA152 FORECAST window_close_timeout case=%s" % path)
			quit(1)
			return
	var retired: bool = not is_instance_valid(_scene)
	var engine_live: bool = is_instance_id_valid(engine_id)
	var turn_live: bool = is_instance_id_valid(ids[0])
	var rng_live: bool = is_instance_id_valid(ids[1])
	print("QA152 FORECAST retired case=%s scene=%s engine=%s turn=%s rng=%s" % [
		path, retired, engine_live, turn_live, rng_live])
	var passed: bool = retired and not engine_live and not turn_live and not rng_live
	if path == "save_quit":
		var on_title: bool = is_instance_valid(current_scene) and current_scene.scene_file_path == "res://scenes/main_menu.tscn"
		print("QA152 FORECAST title_loaded=%s saved=%s" % [on_title, Store.has_saved_run()])
		passed = passed and on_title and Store.has_saved_run()
	print("QA152 FORECAST RESULT: %s case=%s" % ["PASS" if passed else "FAIL", path])
	quit(0 if passed else 1)

func _prepare_next_turn() -> bool:
	# Assemble the post-enemy-phase handoff with the production rules. The
	# original headless playback fixture never reached the warmer through Pass.
	var scheduled: Dictionary = Committed.finish_player_activation(_scene._combat_engine, _scene._combat_state)
	var next: Dictionary = Committed.advance_to_player(_scene._combat_engine, scheduled).get("state", {})
	if not _scene._combat_engine.is_player_turn(next) or int(next.get("turn", 0)) <= int(_scene._combat_state.get("turn", 0)):
		return false
	_scene._load_run_state(_scene._run_engine.set_combat_state(_scene._run_state, next))
	_scene._close_dialogue()
	return await _settle()

func _pending_turn_ids(warm: bool) -> Array[int]:
	var cursor: Dictionary = {}
	if warm:
		cursor = _scene._pass_preview_warm_cursor
	elif "_forecast_cursor" in _scene._stage_hover_refresh:
		cursor = _scene._stage_hover_refresh._forecast_cursor
	else:
		# The 2af5973f9 comparison exposes its coroutine-local IDs in the snapshot.
		var baseline_ids: Array[int]
		if _scene.has_meta("review_turn_id"):
			baseline_ids.assign([_scene.get_meta("review_turn_id"), _scene.get_meta("review_rng_id")])
		return baseline_ids
	var turn: RefCounted = cursor.get("enemy_turn", {}).get("turn")
	var ids: Array[int]
	if turn != null: ids.assign([turn.get_instance_id(), turn.rng.get_instance_id()])
	return ids

func _on_window_exit(path: String) -> void:
	print("QA152 FORECAST window_exit case=%s saved=%s" % [path, Store.has_saved_run()])
