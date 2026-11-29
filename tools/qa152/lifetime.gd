extends "res://tools/run_hunt.gd"
## The dossier Continue boundary from qa-151's second seed 151101 descent.

const Tutorial = preload("res://scripts/contextual_combat_tutorial.gd")
const Witness = preload("res://tools/qa152/forecast_witness.gd")
const REPLAY_ROOM := Vector2i(1, 1)
const INTRO_CLICKS := 6
const WAIT_FRAMES := 1500
const PENDING_TURN_FRAMES := 120
const LEGACY_WITNESS := &"qa152_legacy_forecast_witness"

var _retired_objects: Array[int]
var _retired_counts: Array[int]

func _start() -> void:
	Store.save_data(Tutorial.dismiss_tutorial(Store.default_data()))
	for index: int in range(profile_runs):
		if not await _replay_reload(index + 1):
			push_error("QA152 LEAK replay did not reach the dossier Continue boundary")
			quit(2)
			return
		var live: int = _retired_objects.filter(is_instance_id_valid).size()
		_retired_counts.append(live)
		print("QA152 LEAK sample=%d retired_objects_live=%d objects=%d" % [
			index + 1, live, int(Performance.get_monitor(Performance.OBJECT_COUNT))])
	if profile_runs > 1:
		print("QA152 LEAK_GROWTH runs=%d delta=%d" % [profile_runs, _retired_counts.back() - _retired_counts.front()])
	print("QA152 LEAK replay_complete runs=%d" % profile_runs)
	quit()

func _replay_reload(run_number: int) -> bool:
	_enter_scene(false)
	var ready: bool = false
	for frame: int in range(WAIT_FRAMES):
		if scene.initial_presentation_is_ready() and not scene._animation_lock:
			ready = true
			break
		await process_frame
	if not ready: return false
	_apply_hunt_health()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	for index: int in range(INTRO_CLICKS):
		scene._on_dialogue_overlay_gui_input(click)
		for frame: int in range(SETTLE_FRAMES): await process_frame
	scene._on_large_map_room_selected(REPLAY_ROOM)
	for frame: int in range(SETTLE_FRAMES): await process_frame
	for frame: int in range(WAIT_FRAMES):
		if not scene._animation_lock: break
		await process_frame
	if scene._animation_lock or scene._run_state.get("mode") != "pre_battle": return false

	if not await _prepare_teardown(run_number, "before_resume"): return false
	await _demo_reload("mid_run")
	if not findings.is_empty() or scene._run_state.get("mode") != "pre_battle":
		return false
	if not await _prepare_teardown(run_number, "after_resume"): return false
	scene.queue_free()
	for frame: int in range(SETTLE_FRAMES): await process_frame
	return not is_instance_valid(scene)

func _prepare_teardown(run_number: int, stage: String) -> bool:
	var preparation: RefCounted = scene._opening_query_preparation
	var legacy: bool = not "_forecast_cursor" in preparation
	if legacy and OS.get_environment("QA152_PATCH6_CONTROL") != "1":
		print("QA152 LEAK pending_turn_missing run=%d stage=%s reason=cursor_unavailable" % [run_number, stage])
		return false
	var turn_id: int = await _wait_for_pending_turn(preparation, legacy, stage)
	if not is_instance_id_valid(turn_id):
		print("QA152 LEAK pending_turn_missing run=%d stage=%s frames=%d" % [run_number, stage, PENDING_TURN_FRAMES])
		return false
	if legacy:
		print("QA152 LEAK legacy_cursor_local run=%d stage=%s turn_id=%d" % [run_number, stage, turn_id])
		_retired_objects.append(turn_id)
	else:
		print("QA152 LEAK pending_turn run=%d stage=%s turn_pending=true" % [run_number, stage])
	_watch_retired_objects()
	return true

func _wait_for_pending_turn(preparation: RefCounted, legacy: bool, stage: String) -> int:
	# Reuse the dossier's real forecast. Restart it so a fast build
	# cannot finish the cursor before the proof reaches this boundary.
	preparation.cancel(scene)
	if legacy and scene.has_meta(LEGACY_WITNESS): scene.remove_meta(LEGACY_WITNESS)
	var forced_miss: bool = stage == "after_resume" and OS.get_environment("QA152_FORCE_MISS") == "1"
	if not forced_miss:
		Witness.hold_after_turn_setup(scene._combat_engine)
		preparation.schedule(scene)
	for frame: int in range(PENDING_TURN_FRAMES):
		await process_frame
		if legacy:
			var witness: Dictionary = scene.get_meta(LEGACY_WITNESS, {})
			var turn_id: int = witness.get("turn_id", 0)
			if witness.get("generation", -1) == scene._committed_hand_query_generation and is_instance_id_valid(turn_id):
				return turn_id
		else:
			var turn: RefCounted = preparation._forecast_cursor.get("enemy_turn", {}).get("turn")
			if turn != null: return turn.get_instance_id()
	return 0

func _watch_retired_objects() -> void:
	var engine: RefCounted = scene._combat_engine
	var preparation: RefCounted = scene._opening_query_preparation
	var queries: RefCounted = engine._enemy_future_queries
	var owned: Array[RefCounted] = [preparation, engine, queries, queries.route_heap,
		engine._threat_coverage_memo, engine._threat_geometry_memo, engine._standard_plan_memo]
	# The fixed preparation exposes the cursor it owns. If it is mid-turn at
	# teardown, include the exact turn and RNG in the same lifetime census.
	if "_forecast_cursor" in preparation:
		var turn: RefCounted = preparation._forecast_cursor.get("enemy_turn", {}).get("turn")
		if turn != null:
			owned.append(turn)
			owned.append(turn.rng)
			owned.append(turn.intent_roll)
	for object: RefCounted in owned:
		if object != null: _retired_objects.append(object.get_instance_id())
