extends SceneTree
## Run the existing HUD suites directly, independent of historical capture harnesses.

const Settings = preload("res://scripts/settings_store.gd")
var _checks: int
var _failures: Array[String]

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	_run.call_deferred()

func _run() -> void:
	Settings._applied_board_health_bars = Settings.BOARD_HEALTH_ALWAYS
	preload("res://tests/suites/board_status_plates_suite.gd").run(_expect)
	await preload("res://tests/suites/board_status_cache_suite.gd").run(_expect)
	preload("res://tests/suites/intent_chip_placement_suite.gd").run(_expect)
	preload("res://tests/suites/board_hud_group_suite.gd").run(_expect)
	_expect(await preload("res://tests/suites/board_hud_movement_suite.gd").run(self), "Moving board HUD")
	var ghost = preload("res://tests/suites/health_ghost_suite.gd")
	ghost.run(_expect)
	await ghost.run_integration(self, _expect)
	for failure: String in _failures: printerr("FEL59 HUD FAIL " + failure)
	print("FEL59 FOCUSED HUD %s checks=%d failures=%d" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(int(not _failures.is_empty()))

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)
