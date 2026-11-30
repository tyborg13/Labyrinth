extends "res://tests/run_tests.gd"
## Run the existing HUD assertions without entering the full suite.

func _initialize() -> void:
	_initialize_test_storage()
	call_deferred("_run_hud_checks")

func _run_hud_checks() -> void:
	_test_unit_hud_stacks_above_sprite_art()
	_test_enemy_intent_name_reserves_header_line()
	_test_enemy_intent_contour_expands_on_hover_or_toggle()
	_test_enemy_intent_action_rows_use_readable_scale()
	_test_enemy_intent_shortcut_and_threat_union()
	_test_enemy_intent_contour_uses_right_shoulder()
	_test_enemy_hud_small_top_correction_stays_centered()
	_test_enemy_hud_ignores_subpixel_obstacle_slivers()
	_test_enemy_hud_does_not_duplicate_owning_actor_obstacle()
	_test_enemy_hud_side_offset_clears_only_vertically_overlapping_pieces()
	_test_enemy_hud_layout_offsets_away_from_reserved_ui()
	_test_enemy_intent_contour_stays_anchored_at_top_edge()
	_test_enemy_hud_side_selection_is_stable_during_small_layout_changes()
	await _test_run_scene_show_all_enemy_intents_and_threats()
	print("HUD05 FOCUSED assertions=%d" % _assertion_count)
	_finish_test_result()
