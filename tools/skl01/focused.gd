extends "res://tests/run_tests.gd"

func _initialize() -> void:
	_initialize_test_storage()
	var selection: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	match selection:
		"--progression":
			SkillTreeSuite.run(_assert)
			SkillRunSuite.run(_assert)
			_test_progression_save_and_purchase(ProgressionStore.default_data())
		"--combat":
			preload("res://tests/suites/forced_movement_suite.gd").run(_assert)
			preload("res://tests/suites/chain_attack_suite.gd").run(_assert)
		"--retirement":
			preload("res://tests/suites/balance_pacing_suite.gd").run(_assert)
			preload("res://tests/suites/card_keywords_suite.gd").run(_assert)
			preload("res://tests/suites/inline_icon_description_suite.gd").run(_assert)
			preload("res://tests/suites/player_movement_suite.gd").run(_assert)
			preload("res://tests/suites/turn_clock_wait_suite.gd").run(_assert)
		"--removed-hooks":
			ItemPickupSuite.run(_assert)
			CardPlayabilitySummarySuite.run(_assert)
			preload("res://tests/suites/special_encounter_suite.gd")._test_deferred_special_rewards(_assert)
		"--review-rules":
			await process_frame
			preload("res://tests/suites/event_rules_suite.gd").run(_assert)
			preload("res://tests/suites/illusion_terrain_suite.gd").run(_assert)
			preload("res://tests/suites/en05_enemies_suite.gd").run(_assert)
			preload("res://tests/suites/relic_u3_suite.gd").run(_assert)
		"--review-hearth":
			await _test_run_scene_campfire_choices_use_relic_overlay()
			await preload("res://tests/suites/ember_hearth_suite.gd").run(self, _assert)
		_:
			push_error("Use --progression, --combat, --retirement, --removed-hooks, --review-rules or --review-hearth.")
			quit(1)
			return
	for failure: String in _failures:
		push_error(failure)
	print("SKL01 FOCUSED %s %s assertions=%d failures=%d" % [selection, "PASS" if _failures.is_empty() else "FAIL", _assertion_count, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
