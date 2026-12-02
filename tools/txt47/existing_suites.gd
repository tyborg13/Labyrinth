extends SceneTree
## Run only the existing suites affected by the wording batch.

const SUITES := {
	"event_rules": preload("res://tests/suites/event_rules_suite.gd"),
	"event_view": preload("res://tests/suites/event_view_suite.gd"),
	"event_feedback": preload("res://tests/suites/event_feedback_suite.gd"),
	"grimoire": preload("res://tests/suites/grimoire_search_suite.gd"),
	"rite": preload("res://tests/suites/card_keywords_w3_suite.gd"),
	"worldspine": preload("res://tests/suites/illusion_terrain_suite.gd"),
	"known_moves": preload("res://tests/suites/pre_battle_ui_suite.gd"),
}

var _checks: int
var _failures: int

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	var args := OS.get_cmdline_user_args()
	var suite: String = args[0] if args.size() == 1 else ""
	if not SUITES.has(suite):
		push_error("Supply one existing suite name: " + ", ".join(SUITES.keys()))
		quit(1)
		return
	var run_suite := Callable(SUITES[suite], "run")
	await run_suite.call(_expect)
	print("TXT47 EXISTING %s %s: %d checks, %d failures" % [suite, "PASS" if _failures == 0 else "FAIL", _checks, _failures])
	quit(int(_failures > 0))

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("TEST RESULT: FAIL " + message)
