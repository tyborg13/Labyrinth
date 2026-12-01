extends "res://tests/run_tests.gd"
## Run the existing terrain and HUD suites without starting the merge suite.

const Clock = preload("res://scripts/presentation_clock.gd")
const SUITES := [
	"en04_enemies", "destruction_preview",
	"destruction_preview_privacy",
	"guardian_rules", "battlefield_rules", "battlefield_snapshot_feedback", "dragon_boss",
	"enemy_intent_continuity", "battlefield_fuel", "dragon_spire_routes",
	"dragon_area_presentation", "bos01_rules", "guardian", "ground_targeting",
]

var failures: int
var assertions: int

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	_test_terrain_health_bars_are_contextual()
	_test_run_scene_terrain_damage_previews_use_terrain_keys()
	print("FEL70 SUITE terrain_health_and_preview: %s assertions=%d failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL", _assertion_count, _failures.size()])
	for failure: String in _failures: printerr(failure)
	assertions = _assertion_count
	failures = _failures.size()
	for name: String in SUITES:
		var suite: GDScript = load("res://tests/suites/%s_suite.gd" % name)
		var before: int = failures
		var started: int = assertions
		suite.run(_expect)
		print("FEL70 SUITE %s: %s assertions=%d failures=%d" % [
			name, "PASS" if failures == before else "FAIL", assertions - started, failures - before])
	Clock.release_shutdown_callables()
	print("FEL70 FOCUSED: %s assertions=%d failures=%d" % [
		"PASS" if failures == 0 else "FAIL", assertions, failures])
	quit(0 if failures == 0 else 1)

func _expect(ok: bool, message: String) -> void:
	assertions += 1
	if not ok:
		failures += 1
		printerr("FEL70 ASSERTION FAILED: " + message)
