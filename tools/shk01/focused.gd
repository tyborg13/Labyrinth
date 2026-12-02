extends SceneTree

const SUITES: Array = [
	"shock_rules",
	"maneuver", "card_noop_legality", "board_surface", "enemy_no_action",
	"enemy_pathfinding", "threats_at_rest", "last_light", "boss_area_rules",
	"battlefield_rules", "battlefield_fuel", "board_status_feedback", "card_playability_summary",
	"guardian", "dragon_boss", "dragon_area_presentation",
	"en01_enemies", "en03_enemies", "en04_enemies", "en06_enemies",
]

var _suite: String = ""
var _checks: int = 0
var _failures: int = 0

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var selected: String = OS.get_environment("SHK01_SUITES")
	for suite: String in SUITES:
		if not selected.is_empty() and not selected.split(",").has(suite): continue
		_suite = suite
		var before: int = _failures
		var path: String = "res://tools/shk01/rules_checks.gd" if suite == "shock_rules" else "res://tests/suites/%s_suite.gd" % suite
		var script: GDScript = load(path)
		await script.run(Callable(self, "_expect"))
		print("SUITE %s: %d failures" % [suite, _failures - before])
	print("SHK-01 FOCUSED: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)

func _expect(condition: bool, message: String = "") -> bool:
	_checks += 1
	if not condition:
		_failures += 1
		print("FAIL %s: %s" % [_suite, message])
	return condition
