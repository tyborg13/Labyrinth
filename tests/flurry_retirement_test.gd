extends "res://tests/run_tests.gd"

## Focused card, keyword, Grimoire and tooltip proof; never invokes the full suite.
const LEGACY_DISCOVERY_PROFILE := "user://flurry_legacy_discovery_test.json"

func _initialize() -> void:
	_run_flurry_checks.call_deferred()

func _run_flurry_checks() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_initialize_test_storage()
	_test_flurry_repeats_and_spends_snapshotted_card_plays()
	_test_grimoire_data_and_unlocks(ProgressionStore.default_data())
	_test_legacy_ground_discoveries()
	_test_equipment_data_rarity_and_starter_deck()
	_test_keyword_icon_library_surfaces_tooltips()
	preload("res://tests/suites/glossary_coverage_suite.gd").run(Callable(self, "_assert"))
	TooltipConsistencySuite.run(Callable(self, "_assert"))
	preload("res://tests/suites/relic_u2_suite.gd").run(Callable(self, "_assert"))
	preload("res://tests/suites/relic_u4_suite.gd").run(Callable(self, "_assert"))
	preload("res://tests/suites/card_playability_summary_suite.gd")._test_flurry_and_health_costs(Callable(self, "_assert"))
	preload("res://tests/suites/move_attack_shortcut_suite.gd")._test_every_card_has_one_player_target_decision(Callable(self, "_assert"))
	await _test_run_scene_flurry_utility_resolves_without_attack_target()
	await _test_card_widget_flurry_icon_uses_wide_slot()
	for failure: String in _failures: push_error(failure)
	print("FLURRY RETIREMENT TEST RESULT: %s (%d checks, %d failures)" % ["PASS" if _failures.is_empty() else "FAIL", _assertion_count, _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func _test_legacy_ground_discoveries() -> void:
	# vrb-02 decision 5 keeps valid discoveries when loading a pre-cut profile.
	var old_path: String = ProgressionStore._storage_path
	ProgressionStore.set_storage_path(LEGACY_DISCOVERY_PROFILE)
	var profile: Dictionary = ProgressionStore.default_data()
	var discoveries: Array = ["keyword:surface", "keyword:surface_relocate", "keyword:surface_fire"]
	profile[ProgressionStore.GRIMOIRE_UNLOCKED_KEY] = discoveries.duplicate()
	profile[ProgressionStore.GRIMOIRE_UNREAD_KEY] = discoveries.duplicate()
	_assert(ProgressionStore.save_data(profile), "Legacy ground discovery profile saves")
	var loaded: Dictionary = ProgressionStore.load_data()
	ProgressionStore.set_storage_path(old_path)
	for key: String in [ProgressionStore.GRIMOIRE_UNLOCKED_KEY, ProgressionStore.GRIMOIRE_UNREAD_KEY]:
		_assert(loaded[key] == discoveries, "Legacy ground discovery profile reads back: " + key)
		_assert(GrimoireLibrary.normalize_entry_ids(loaded[key]) == ["keyword:surface_fire"], "Legacy ground discoveries load silently and keep Fire: " + key)
