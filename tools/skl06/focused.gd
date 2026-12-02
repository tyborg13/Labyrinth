extends SceneTree

const SUITES := {
	"skill_tree": preload("res://tests/suites/skill_tree_suite.gd"),
	"skill_run": preload("res://tests/suites/skill_run_suite.gd"),
	"battlefield_rules": preload("res://tests/suites/battlefield_rules_suite.gd"),
	"glossary_coverage": preload("res://tests/suites/glossary_coverage_suite.gd"),
}
var _checks := 0
var _failures := 0

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	for name: String in SUITES:
		var checks_before: int = _checks
		var failures_before: int = _failures
		SUITES[name].run(_expect)
		print("SKL06 SUITE %s %s checks=%d failures=%d" % [
			name, "PASS" if _failures == failures_before else "FAIL", _checks - checks_before, _failures - failures_before])
	quit(0 if _failures == 0 else 1)

func _expect(ok: bool, message: String = "") -> bool:
	_checks += 1
	if not ok:
		_failures += 1
		push_error(message)
	return ok
