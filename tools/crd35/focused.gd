extends "res://tests/run_tests.gd"

const Keywords = preload("res://tests/suites/card_keywords_suite.gd")
const Snare = preload("res://tests/suites/snare_suite.gd")

func _initialize() -> void:
	_initialize_test_storage(true)
	_run.call_deferred()

func _run() -> void:
	Keywords.run(_assert)
	await Keywords.run_live(self, _assert, false)
	Snare._first_turn_card_scope(_assert)
	_test_fatigue_draws_cost_health_and_burn_removes_card()
	_test_card_time_scale_changes_player_reentry_order()
	_test_starting_deck_uses_hamstring_shot_over_bone_dart()
	await _test_run_scene_targetless_card_click_requires_confirmation()
	await _test_card_widget_debossed_role_emblems()
	print("CRD35 FOCUSED: %d checks, %d failures" % [_assertion_count, _failures.size()])
	_finish_test_result()
