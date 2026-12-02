extends "res://tests/run_tests.gd"
## Run just the existing Rite and reward regressions from the main harness.

const Wave3 = preload("res://tests/suites/card_keywords_w3_suite.gd")

func _initialize() -> void:
	_initialize_test_storage(true)
	run_focused.call_deferred()

func run_focused() -> void:
	if DisplayServer.get_name() == "headless":
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	var progression: Dictionary = ProgressionStore.default_data()
	var before: int = _failures.size()
	Wave3.run(_assert)
	report("existing Wave 3 and Rite suite", before)
	before = _failures.size()
	_test_combat_finish_generates_reward_state()
	_test_equipment_run_state_and_reward_cards(progression)
	_test_equipment_collection_to_equip_deck_flow(progression)
	_test_missed_equipment_resolution_and_persistence(progression)
	report("existing card and gear rules", before)
	before = _failures.size()
	await _test_run_scene_reward_heal_choice_sits_below_cards()
	await _test_run_scene_reward_acquisition_is_single_choice()
	await _test_run_scene_reward_decision_support_matches_claims()
	report("existing RunScene card reward regressions", before)
	_finish_test_result()

func report(label: String, previous_failures: int) -> void:
	print("POL-94 %s: %s" % [label, "PASS" if _failures.size() == previous_failures else "FAIL"])
