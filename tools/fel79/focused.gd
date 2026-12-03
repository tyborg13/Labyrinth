extends "res://tests/run_tests.gd"
## Existing live input and Pass checks, without running the merge suite.
const DragSuite = preload("res://tests/suites/card_drag_play_suite.gd")

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	call_deferred("_run_focused")

func _run_focused() -> void:
	DragSuite.run(_assert)
	await DragSuite.run_live(self, _assert)
	await _test_run_scene_targetless_card_click_requires_confirmation()
	await _test_run_scene_direct_card_and_player_movement_selection()
	await _test_run_scene_animation_lock_preserves_board_animation_presentation()
	await _test_run_scene_offers_pass_during_combat()
	await _test_run_scene_offers_pass_when_hand_dead()
	await _test_run_scene_pass_preview_chip_updates()
	for failure: String in _failures: printerr(failure)
	print("FEL80 FOCUSED CARD PLAY, INPUT LOCK, PASS: %s (%d checks, %d failures)" % [
		"PASS" if _failures.is_empty() else "FAIL", _assertion_count, _failures.size(),
	])
	quit(0 if _failures.is_empty() else 1)
