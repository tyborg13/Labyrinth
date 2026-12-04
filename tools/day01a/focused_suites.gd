extends SceneTree

const Depths = preload("res://tests/suites/depth_rules_suite.gd")
const Analytics = preload("res://tests/suites/analytics_contract_suite.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")
const Store = preload("res://scripts/analytics_store.gd")

var failures: Array[String]
var checks: int = 0

func _initialize() -> void:
	Runtime.apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var suite: String = args[0] if not args.is_empty() else ""
	match suite:
		"depths":
			await Depths.run(_check)
		"analytics":
			Store.set_storage_dir("user://day01a_focused_analytics")
			Analytics.run(_check, {})
		_:
			push_error("Expected depths or analytics")
			quit(2)
			return
	print("FOCUSED %s: %s (%d checks, %d failures)" % [
		suite, "PASS" if failures.is_empty() else "FAIL", checks, failures.size()])
	quit(0 if failures.is_empty() else 1)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		printerr("FAIL: ", message)
