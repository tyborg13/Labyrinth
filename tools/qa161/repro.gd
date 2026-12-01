extends "res://tests/save_failure_recovery_test.gd"

var _release_writer := Semaphore.new()

func _capture(label: String, hover: Button = null) -> void:
	await super._capture(label, hover)
	if label != "02-reward-save-succeeded": return
	# The preceding reward is already durable. Hold another checkpoint for
	# the same reward at the precise point where its temporary file exists.
	var scene: RunScene = current_scene
	var path := Store._run_storage_path
	Store._run_writer.submit_prepared(Store._prepare_run_state_at.bind(
		path, scene._committed_run_state(), _hold_temporary), true)
	var temporary_exists := await _wait_for(func() -> bool:
		return FileAccess.file_exists(path + ".tmp"))
	var held: bool = temporary_exists and Store._run_writer.busy()
	_check(held, "hold an active checkpoint with its temporary file present")
	print("QA161 HANDOFF newer_write_active=%s temp_file=%s" % [held, temporary_exists])
	if not _proving_departure(): _release_writer.post.call_deferred()

func _hold_temporary(phase: String) -> bool:
	if phase == "temporary_started": _release_writer.wait()
	return true

func _proving_departure() -> bool:
	return OS.get_cmdline_user_args().has("--save-and-quit")

func _test_departure(scene: RunScene) -> bool:
	if not _proving_departure(): return await super._test_departure(scene)

	# Post a distinct boundary while the worker owns .tmp, then give Save and
	# Quit newer state. The actual button and save guard drive the transition.
	scene._run_state = scene._run_engine.add_held_embers(scene._run_state, RETRY_EMBERS)
	var boundary_embers: int = scene._run_state["held_embers"]
	Persistence._queue_checkpoint(scene, scene._committed_run_state())
	scene._run_state = scene._run_engine.add_held_embers(scene._run_state, RETRY_EMBERS)
	var newest_embers: int = scene._run_state["held_embers"]
	scene._open_menu_overlay()
	var previous_embers: int = _disk_state().get("held_embers", -1)
	_save_quit_button(scene).pressed.emit()
	var waited: bool = Shutdown.title_save_pending(self) and current_scene == scene \
		and Store._run_writer.busy() and FileAccess.file_exists(Store._run_storage_path + ".tmp") \
		and _disk_state().get("held_embers") == previous_embers
	_release_writer.post()

	var left := await _wait_for(_at_title)
	var disk_embers: int = _disk_state().get("held_embers", -1)
	var idle: bool = not Store._run_writer.busy() and not FileAccess.file_exists(Store._run_storage_path + ".tmp")
	var passed := waited and left and idle and disk_embers == newest_embers \
		and previous_embers < boundary_embers and boundary_embers < newest_embers
	print("QA161 GAME_ORDER waited=%s title=%s idle=%s previous=%d boundary=%d newest=%d disk=%d %s" % [
		waited, left, idle, previous_embers, boundary_embers, newest_embers, disk_embers,
		"PASS" if passed else "FAIL",
	])
	return _check(passed, "Save and Quit waits for the in-flight checkpoint and keeps the newest state")
