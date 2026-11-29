extends SceneTree

const Cutout = preload("res://tests/suites/vyraketh_cutout_suite.gd")
const Area = preload("res://tests/suites/dragon_area_presentation_suite.gd")
const Exchange = preload("res://tests/suites/dragon_exchange_presentation_suite.gd")

var _failed: int
var _checks: int

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	await Cutout.run(self, _expect)
	_print_result("Vyraketh cutout")
	Area.run(_expect)
	_print_result("Dragon area presentation")
	await Exchange.run_live(self, _expect)
	_print_result("Dragon exchange presentation")
	print("DFX-02 FOCUSED: %d checks, %d failures" % [_checks, _failed])
	quit(int(_failed > 0))

func _print_result(label: String) -> void:
	print("DFX-02 SUITE %s: %d cumulative checks, %d cumulative failures" % [label, _checks, _failed])

func _expect(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		printerr("DFX-02 ASSERT FAILED: " + message)
