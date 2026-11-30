extends SceneTree

var _checks: int
var _failures: int

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	preload("res://tests/suites/enemy_intent_preview_suite.gd").run(_expect)
	preload("res://tests/suites/floating_combat_text_suite.gd").run(_expect)
	await preload("res://tests/suites/combat_action_pacing_suite.gd").ally_support(self, _expect)
	print("FEL61 FOCUSED INTENT, FLOATING TEXT AND ALLY SUPPORT: %d checks, %d failures" % [_checks, _failures])
	quit(int(_failures > 0))

func _expect(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error(message)
