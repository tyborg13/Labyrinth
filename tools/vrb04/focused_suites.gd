extends SceneTree

const ParallelRuntime = preload("res://scripts/parallel_runtime.gd")
const Expend = preload("res://scripts/surface_expend_rules.gd")
const SUITES: Dictionary = {
	"inline_icon_description_suite": preload("res://tests/suites/inline_icon_description_suite.gd"),
	"relic_u1_suite": preload("res://tests/suites/relic_u1_suite.gd"),
}

var _checks: int
var _failures: int

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	ParallelRuntime.apply_from_environment()
	_test_expend_identity()
	var total_failures: int = _failures
	print("VRB04 Expend identity: %s (%d checks, %d failures)" % ["PASS" if _failures == 0 else "FAIL", _checks, _failures])
	for suite: String in SUITES:
		_checks = 0
		_failures = 0
		SUITES[suite].run(_expect)
		total_failures += _failures
		print("VRB04 %s: %s (%d checks, %d failures)" % [suite, "PASS" if _failures == 0 else "FAIL", _checks, _failures])
	quit(0 if total_failures == 0 else 1)

func _test_expend_identity() -> void:
	for action: Dictionary in [
		{"type": "consume_surface", "surface": "ice"},
		{"type": "ranged", "consume": {"surface": "ice"}},
		{"type": "block", "clear_surface": "fire"},
		{"type": "force_area", "consume_center": "rubble"},
	]:
		_expect(Expend.definition_uses_expend({"actions": [action]}), "Ground-spending action tags without copy: " + str(action))
		_expect(Expend.card_source({}, {}, action).get(Expend.KEYWORD) == true, "Standalone action tags without a card definition: " + str(action))
	var burst: Dictionary = {"type": "detonate", "detonate_surface": "fire"}
	var spending: Dictionary = {"actions": [{"type": "consume_surface", "surface": "fire"}]}
	_expect(not Expend.definition_uses_expend({"actions": [burst], "description": "Expend @kw(surface_consume)."}), "Copy cannot tag a Burst action")
	_expect(Expend.card_source({}, spending, {Expend.CARD_TAG: false}).is_empty(), "An explicit false overrides the spending definition")
	_expect(Expend.card_source({}, {"actions": [burst]}, {Expend.CARD_TAG: true}).get(Expend.KEYWORD) == true, "An explicit true overrides the Burst definition")

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(message)
