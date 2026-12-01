extends SceneTree

const SUITES: Dictionary = {
	"dragon_feedback1": preload("res://tests/suites/dragon_feedback1_suite.gd"),
	"relic_u1": preload("res://tests/suites/relic_u1_suite.gd"),
}
var _name: String
var _checks: int
var _failures: int

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var total_failures: int = 0
	for name: String in SUITES:
		_name = name
		_checks = 0
		_failures = 0
		SUITES[name].run(_expect)
		total_failures += _failures
		print("VRB03 FOCUSED %s checks=%d failures=%d" % [name, _checks, _failures])
	quit(0 if total_failures == 0 else 1)

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("VRB03 FOCUSED FAILURE %s %s" % [_name, message])
