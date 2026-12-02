extends SceneTree

const Shop = preload("res://tests/suites/scavenger_shop_suite.gd")
const Grimoire = preload("res://tests/suites/grimoire_search_suite.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Shop.run(_expect)
	print("TXT57 SCAVENGER SUITE %d checks, %d failures" % [checks, failures])
	var previous_checks := checks
	var previous_failures := failures
	Grimoire.run(_expect)
	print("TXT57 GRIMOIRE SUITE %d checks, %d failures" % [checks - previous_checks, failures - previous_failures])
	quit(int(failures > 0))


func _expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
