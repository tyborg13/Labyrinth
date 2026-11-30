extends SceneTree

const Parallel = preload("res://scripts/parallel_runtime.gd")
const SUITES: Dictionary = {
	"en02_enemies": preload("res://tests/suites/en02_enemies_suite.gd"),
	"en04_enemies": preload("res://tests/suites/en04_enemies_suite.gd"),
	"boss_area_rules": preload("res://tests/suites/boss_area_rules_suite.gd"),
}

var checks: int
var failures: Array[String]

func _initialize() -> void:
	Parallel.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	for name: String in SUITES:
		checks = 0
		failures.clear()
		SUITES[name].run(_expect)
		for failure: String in failures: push_error("%s: %s" % [name, failure])
		print("FEL60 SUITE %s: %d checks, %d failures" % [name, checks, failures.size()])
		if not failures.is_empty():
			quit(1)
			return
	quit()

func _expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)
