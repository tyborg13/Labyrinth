extends SceneTree

const Pacing = preload("res://tests/suites/combat_pacing_regression_suite.gd")
const RailFixture = preload("res://tests/suites/turn_clock_hud_suite.gd")
const RailLifetime = preload("res://tests/suites/turn_order_lifetime_suite.gd")
const RunScene = preload("res://scenes/run_scene.tscn")
const InputSuite = preload("res://tests/suites/controller_input_suite.gd")
const Runtime = preload("res://scripts/parallel_runtime.gd")

var _passed: int
var _failed: int

func _initialize() -> void:
	Runtime.apply_from_environment()
	process_frame.connect(_draw_boundary.call_deferred)
	call_deferred("_run")

func _draw_boundary() -> void:
	RenderingServer.frame_pre_draw.emit()
	RenderingServer.frame_post_draw.emit()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--rail"):
		await _rail()
		print("FEL22 FOCUSED rail checks=%d failures=%d" % [_passed + _failed, _failed])
	else:
		InputSuite.run(_expect)
		print("FEL22 FOCUSED input checks=%d failures=%d" % [_passed + _failed, _failed])
		await Pacing.run(self, _expect)
		print("FEL22 FOCUSED input+pacing checks=%d failures=%d" % [_passed + _failed, _failed])
	quit(int(_failed > 0))

func _rail() -> void:
	var viewport := SubViewport.new()
	viewport.size = RailFixture.SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var scene := RunScene.instantiate()
	viewport.add_child(scene)
	await RailFixture._settle(self)
	await RailFixture._install(self, scene, RailFixture.fixture(CombatEngine.new()))
	await RailLifetime.run(self, scene, _expect)
	viewport.queue_free()
	await process_frame

func _expect(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		printerr("FEL22 FOCUSED FAIL " + message)
