extends "res://tools/fel71/check.gd"

const DETACH_PHASE: float = 0.10
const REPLACEMENT_SEED: int = 84
const REPLACEMENT_SETTLE_SECONDS: float = 1.25
const WAIT_DEADLINE_MSEC: int = 8000

func _run() -> void:
	var detached: bool = await _test_board_departure(false)
	var freed: bool = await _test_board_departure(true)
	var reset: bool = await _test_reset()
	var ok: bool = detached and freed and reset
	print("FEL71 DEFEAT LIFECYCLE: %s" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)

func _start_fire() -> Node:
	Progression.clear_saved_run()
	Progression.save_data(Progression.default_data())
	var instance: Node = load("res://scenes/run_scene.tscn").instantiate()
	root.add_child(instance)
	current_scene = instance
	await process_frame
	var fixture: Dictionary = Cases.build("fire_start")
	Cases.install(instance, fixture)
	await process_frame
	await process_frame
	Cases.start(instance, fixture)
	return instance

func _test_board_departure(free_board: bool) -> bool:
	var instance: Node = await _start_fire()
	var board: Control = instance.get("board_view")
	var recap: Control = instance.get("_run_end_recap")
	var deadline: int = Time.get_ticks_msec() + WAIT_DEADLINE_MSEC
	var departed: bool = false
	while Time.get_ticks_msec() < deadline and not recap.visible:
		await process_frame
		if departed: continue
		var pose: Dictionary = board.call("protagonist_animation_snapshot")
		if pose.get("clip") == "death" and float(pose.get("phase", 0.0)) >= DETACH_PHASE:
			departed = true
			board.get_parent().remove_child(board)
			if free_board: board.queue_free()
	var ok: bool = departed and recap.visible and (instance.get("_run_state") as Dictionary).get("mode") == "defeat"
	print("FEL71 BOARD %s %s recap=%s" % ["FREED" if free_board else "DETACHED", "PASS" if ok else "FAIL", recap.visible])
	if departed and not free_board: board.queue_free()
	await _release(instance)
	return ok

func _test_reset() -> bool:
	var instance: Node = await _start_fire()
	var recap: Control = instance.get("_run_end_recap")
	var deadline: int = Time.get_ticks_msec() + WAIT_DEADLINE_MSEC
	var replaced: bool = false
	var refresh_respected_hold: bool = false
	while Time.get_ticks_msec() < deadline and not recap.visible:
		await process_frame
		if (instance.get("_run_state") as Dictionary).get("mode") != "defeat" or recap.visible:
			continue
		instance.call("_refresh_ui")
		refresh_respected_hold = not recap.visible
		var engine: RefCounted = instance.get("_run_engine")
		instance.call("_load_run_state", engine.create_new_run(REPLACEMENT_SEED, Progression.default_data()))
		replaced = true
		break
	if replaced: await create_timer(REPLACEMENT_SETTLE_SECONDS).timeout
	var run: Dictionary = instance.get("_run_state")
	var ok: bool = replaced and refresh_respected_hold and int(run.get("seed", 0)) == REPLACEMENT_SEED and run.get("mode") != "defeat" and not recap.visible and not bool(instance.get("_animation_lock"))
	print("FEL71 DEFEAT RESET %s replaced=%s refresh_respected_hold=%s seed=%d recap=%s" % ["PASS" if ok else "FAIL", replaced, refresh_respected_hold, run.get("seed", 0), recap.visible])
	await _release(instance)
	return ok
