extends "res://tests/run_tests.gd"

func _initialize() -> void:
	_initialize_test_storage()
	await process_frame
	var check := Callable(self, "_assert")
	var selection: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "combat"
	match selection:
		"combat":
			ForcedMovementSuite.run(check)
			preload("res://tests/suites/chain_attack_suite.gd").run(check)
			CardKeywordsSuite.run(check)
			CardKeywordsW3Suite.run(check)
			IllusionTerrainSuite.run(check)
			CardMechanicsSurfacesSuite.run(check)
			InitiativeOrderSuite.run(check)
			SkillTreeSuite.run(check)
			SkillRunSuite.run(check)
			_test_two_card_turn_draw_flow()
			_test_hand_draw_caps_at_seven()
			_test_fatigue_draws_cost_health_and_burn_removes_card()
			_test_ice_expose_and_shock_control_turn_flow()
			_test_immobilize_control_turn_flow()
			_test_illusion_action_creates_decoy_and_redirects_enemy()
		"relics":
			RelicSuite.run(check)
			preload("res://tests/suites/relic_u1_suite.gd").run(check)
			preload("res://tests/suites/relic_u2_suite.gd").run(check)
			preload("res://tests/suites/relic_u3_suite.gd").run(check)
			preload("res://tests/suites/relic_u4_suite.gd").run(check)
			preload("res://tests/suites/relic_u5_suite.gd").run(check)
			preload("res://tests/suites/relic_u6_suite.gd").run(check)
			preload("res://tests/suites/relic_u7_suite.gd").run(check)
			preload("res://tests/suites/relic_u8_suite.gd").run(check)
			_test_relic_effect_hooks()
		"preview":
			LethalPreviewSuite.run(check)
			EnemyIntentPreviewSuite.run(check)
			await preload("res://tests/suites/destruction_preview_suite.gd").run(check)
			await preload("res://tests/suites/destruction_preview_privacy_suite.gd").run(check)
			await _test_run_scene_terrain_damage_previews_use_terrain_keys()
			await _test_run_scene_pass_preview_chip_updates()
			await _test_run_scene_illusion_hover_surfaces_preview_unit()
			await _test_run_scene_umbra_preview_effects_do_not_reveal_hidden_state()
		_:
			_assert(false, "Expected combat, relics or preview.")
	for failure: String in _failures:
		printerr("SKL02 FOCUSED FAILURE ", failure)
	print("SKL02 FOCUSED %s %s assertions=%d failures=%d" % [selection, "PASS" if _failures.is_empty() else "FAIL", _assertion_count, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
