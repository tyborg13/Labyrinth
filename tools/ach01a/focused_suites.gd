extends SceneTree

const Progression = preload("res://scripts/progression_store.gd")
const SteamSuite = preload("res://tests/suites/steam_service_suite.gd")
const SkillTreeSuite = preload("res://tests/suites/skill_tree_suite.gd")
const SkillRunSuite = preload("res://tests/suites/skill_run_suite.gd")

var _failures: Array[String]
var _checks: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	Progression.set_storage_path("user://ach01a_focused_profile.json")
	Progression.set_run_storage_path("user://ach01a_focused_run.save")
	SteamSuite.run(_check)
	_report("STEAM STATS QUEUE", 0, 0)
	var failures := _failures.size()
	var checks := _checks
	SkillTreeSuite.run(_check)
	SkillRunSuite.run(_check)
	_report("SKILL TREE AND RUN PROGRESSION", failures, checks)
	for failure: String in _failures: printerr(failure)
	quit(int(not _failures.is_empty()))

func _check(ok: bool, description: String) -> void:
	_checks += 1
	if not ok: _failures.append(description)

func _report(name: String, failures_before: int, checks_before: int) -> void:
	print("%s TEST RESULT: %s (%d checks)" % [name, "PASS" if _failures.size() == failures_before else "FAIL", _checks - checks_before])
