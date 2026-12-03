extends SceneTree

const Suite = preload("res://tests/suites/depth_rules_suite.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
var _failures: Array[String]

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	await Suite.run(_expect)
	print("SEED01 DEPTH SUITE: %s" % ("PASS" if _failures.is_empty() else "FAIL (%d)" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
		printerr("DEPTH ASSERTION: ", message)
