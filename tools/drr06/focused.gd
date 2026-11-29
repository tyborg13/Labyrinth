extends SceneTree

var _failures: Array[String]

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	preload("res://tests/suites/actor_presentation_suite.gd").run(_expect)
	preload("res://tests/suites/dragon_boss_suite.gd").run(_expect)
	await preload("res://tests/suites/vyraketh_cutout_suite.gd").run(self, _expect)
	preload("res://tests/suites/cutout_render_gate_suite.gd").run(self, _expect)
	for failure: String in _failures:
		push_error(failure)
	print("DRR06 FOCUSED GODOT %s failures=%d" % ["PASS" if _failures.is_empty() else "FAIL", _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
