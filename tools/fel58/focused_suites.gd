extends SceneTree

const Runtime = preload("res://scripts/parallel_runtime.gd")
const Force = preload("res://tests/suites/forced_movement_suite.gd")

var _checks: int = 0
var _failures: Array[String]

func _initialize() -> void:
	Runtime.apply_from_environment()
	if DisplayServer.get_name() == "headless":
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	_run.call_deferred()

func _run() -> void:
	for suite: Script in [
		# Check the authored Snare catalog before Battlefield Rules exercises
		# the shared data. The opposite order also fails at the release base.
		preload("res://tests/suites/snare_pressure_suite.gd"),
		Force,
		preload("res://tests/suites/maneuver_suite.gd"),
		preload("res://tests/suites/battlefield_rules_suite.gd"),
		preload("res://tests/suites/snare_pressure_boundary_suite.gd"),
		preload("res://tests/suites/en02_enemies_suite.gd"),
		preload("res://tests/suites/relic_u3_suite.gd"),
		preload("res://tests/suites/destruction_preview_privacy_suite.gd"),
	]:
		var before: int = _checks
		var failed_before: int = _failures.size()
		await suite.run(_expect)
		if suite == Force: await Force.run_live(self, _expect)
		print("FEL58 SUITE %s: %d checks, %d failures" % [suite.resource_path.get_file(), _checks - before, _failures.size() - failed_before])
	for failure: String in _failures: print("FAIL: " + failure)
	print("FEL58 FOCUSED SUITES: %s (%d checks, %d failures)" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)
