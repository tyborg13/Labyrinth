extends SceneTree

const Shop = preload("res://tests/suites/scavenger_shop_suite.gd")
const Graft = preload("res://tests/suites/graftwright_suite.gd")
const Chronicle = preload("res://tests/suites/chronicle_suite.gd")
const Skills = preload("res://tests/suites/skill_run_suite.gd")
const Boons = preload("res://tests/suites/opening_boon_suite.gd")

var _failed: int = 0
var _checks: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var domains: Dictionary = {"scavenger": ["Scavenger", Shop], "graftwright": ["Graftwright", Graft],
		"chronicle": ["Chronicle", Chronicle], "progression": ["Progression", Skills], "boons": ["Opening boons", Boons]}
	var selected: PackedStringArray = OS.get_cmdline_user_args()
	if selected.is_empty():
		print("Choose a focused domain: " + ", ".join(domains.keys()))
		quit(2)
		return
	for key: String in selected:
		if not domains.has(key):
			push_error("Unknown focused domain: " + key)
			quit(2)
			return
		var domain: Array = domains[key]
		var started: int = Time.get_ticks_msec()
		print("NPC01 FOCUSED START " + key)
		var before: int = _failed
		var checks_before: int = _checks
		domain[1].run(_expect)
		print("NPC01 FOCUSED %s: %d checks, %d failures" % [domain[0], _checks - checks_before, _failed - before])
		print("NPC01 FOCUSED TIME %s: %.2fs" % [key, float(Time.get_ticks_msec() - started) / 1000.0])
	print("TEST RESULT: %s (%d checks)" % ["PASS" if _failed == 0 else "FAIL", _checks])
	quit(0 if _failed == 0 else 1)

func _expect(passed: bool, description: String) -> void:
	_checks += 1
	if passed: return
	_failed += 1
	print("FAIL: " + description)
