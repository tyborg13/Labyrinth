extends SceneTree
## Runs surface and marked-attack suites that otherwise hang off run_tests.gd.
var _failures: Array[String]

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	if OS.get_cmdline_user_args().has("--pacing"):
		await preload("res://tests/suites/combat_pacing_regression_suite.gd").run(self, _expect)
		print("FEL72 FOCUSED combat_pacing: %s failures=%d" % ["PASS" if _failures.is_empty() else "FAIL", _failures.size()])
		_finish()
		return
	var suites: Dictionary = {
		"board_surface": preload("res://tests/suites/board_surface_suite.gd"),
		"surface_core_review": preload("res://tests/suites/surface_core_review_suite.gd"),
		"enemy_surface_acceptance": preload("res://tests/suites/enemy_surface_acceptance_suite.gd"),
		"en02_enemies": preload("res://tests/suites/en02_enemies_suite.gd"),
		"en04_enemies": preload("res://tests/suites/en04_enemies_suite.gd"),
	}
	for name: String in suites:
		var previous: int = _failures.size()
		suites[name].run(_expect)
		print("FEL72 FOCUSED %s: %s failures=%d" % [name, "PASS" if _failures.size() == previous else "FAIL", _failures.size() - previous])
	_finish()

func _finish() -> void:
	for failure: String in _failures: push_error(failure)
	quit(0 if _failures.is_empty() else 1)

func _expect(condition: bool, message: String) -> void:
	if not condition: _failures.append(message)
