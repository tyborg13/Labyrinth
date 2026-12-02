extends SceneTree

const ParallelRuntime = preload("res://scripts/parallel_runtime.gd")
const Progression = preload("res://scripts/progression_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
var _failures: Array[String]
var _reported_failures: int = 0

func _initialize() -> void:
	ParallelRuntime.apply_from_environment()
	Progression.set_storage_path("user://fel71_focused_progression.json")
	Progression.set_run_storage_path("user://fel71_focused_run.save")
	Settings.set_storage_path("user://fel71_focused_settings.json")
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--feel"):
		# The stock standalone runner can wait on a post-draw while headless.
		# Supply the same logical boundary as the death-transition test.
		process_frame.connect(_headless_boundary)
		await preload("res://tests/suites/combat_feel_suite.gd").run(self, _expect)
		_report("COMBAT FEEL")
	else:
		preload("res://tests/suites/combat_outcome_feedback_suite.gd").run(_expect)
		_report("COMBAT OUTCOME FEEDBACK")
		preload("res://tests/suites/battlefield_rules_suite.gd").run(_expect)
		_report("BATTLEFIELD RULES")
		preload("res://tests/suites/board_surface_suite.gd").run(_expect)
		_report("BOARD SURFACES")
		preload("res://tests/suites/forced_movement_suite.gd").run(_expect)
		await preload("res://tests/suites/forced_movement_suite.gd").run_live(self, _expect)
		_report("FORCED MOVEMENT")
		await preload("res://tests/suites/combat_enemy_action_clock_suite.gd").run(self, _expect)
		_report("ENEMY ACTION CLOCK")
		process_frame.connect(_headless_boundary)
		await preload("res://tests/suites/combat_motion_timing_suite.gd").run(self, _expect)
		process_frame.disconnect(_headless_boundary)
		_report("COMBAT MOTION TIMING")
		preload("res://tests/suites/fix_14_suite.gd").run(_expect)
		_report("FIX-14 RULES")
	print("FEL71 FOCUSED CHECKS: %s (%d failures)" % ["PASS" if _failures.is_empty() else "FAIL", _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func _headless_boundary() -> void:
	RenderingServer.frame_post_draw.emit()

func _report(label: String) -> void:
	print("FEL71 FOCUSED %s: %s" % [label, "PASS" if _failures.size() == _reported_failures else "FAIL"])
	_reported_failures = _failures.size()

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
		push_error(message)
