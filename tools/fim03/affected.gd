extends "res://tests/run_tests.gd"
## Focused existing assertion bodies, with the standard legacy-scene fixture.

func _initialize() -> void:
	_initialize_test_storage(true)
	_run_focused.call_deferred()

func _run_focused() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--character"):
		await _test_run_scene_character_stats_overlay_opens()
		print("FIM03 EXISTING CHARACTER assertions=%d failures=%d" % [_assertion_count, _failures.size()])
	else:
		_test_combat_finish_generates_reward_state()
		await _test_run_scene_reward_heal_choice_sits_below_cards()
		await _test_run_scene_reward_acquisition_is_single_choice()
		await _test_run_scene_reward_decision_support_matches_claims()
		await EmberRewardFeedbackSuite.run(self, Callable(self, "_assert"))
		print("FIM03 EXISTING POST-COMBAT assertions=%d failures=%d" % [_assertion_count, _failures.size()])
	_finish_test_result()
