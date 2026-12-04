extends "res://tests/run_tests.gd"
## Runs the neighbouring inline assertions with their original implementation.
## The extracted forced-movement and maneuver suites run in fel78/focused.gd.

func _initialize() -> void:
	call_deferred("_run_neighbors")

func _run_neighbors() -> void:
	_initialize_test_storage(true)
	_test_forced_movement_uses_selected_straight_line()
	_test_tailwind_fletching_modifies_existing_forced_movement()
	_test_hidden_enemy_movement_collision_does_not_leak_position()
	preload("res://tests/suites/boss_area_rules_suite.gd").run(_assert)
	print("QA169 NEIGHBORS: %d checks, %d failures" % [_assertion_count, _failures.size()])
	_finish_test_result()
