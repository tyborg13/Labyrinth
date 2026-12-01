extends "res://tests/helpers/counted_program.gd"

const Settings = preload("res://scripts/settings_store.gd")
const Plates = preload("res://tests/suites/board_status_plates_suite.gd")
const Feedback = preload("res://tests/suites/board_status_feedback_suite.gd")
const Cache = preload("res://tests/suites/board_status_cache_suite.gd")

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	# These suites exercise the existing plate painting and visibility cache.
	# probe.gd separately verifies the contextual pin and its teardown.
	Settings._applied_board_health_bars = Settings.BOARD_HEALTH_ALWAYS
	Plates.run(_expect)
	Feedback.run(_expect)
	await Cache.run(_expect)
	_finish("PTF10 PLATE CHECKS")
