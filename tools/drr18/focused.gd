extends SceneTree

const Renderer = preload("res://scripts/noctyrax_cutout/renderer.gd")
const Motion = preload("res://scripts/noctyrax_cutout/motion.gd")
const Actor = preload("res://scripts/actor_presentation.gd")

var _checks: int
var _failures: int

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	preload("res://tests/suites/actor_presentation_suite.gd").run(_expect)
	preload("res://tests/suites/dragon_boss_suite.gd").run(_expect)
	preload("res://tests/suites/dragon_pressure_mechanics_suite.gd").run(_expect)
	await preload("res://tests/suites/vyraketh_cutout_suite.gd").run(self, _expect)
	preload("res://tests/suites/cutout_render_gate_suite.gd").run(self, _expect)
	preload("res://tests/suites/enemy_surface_acceptance_suite.gd").run(_expect)
	_check_noctyrax()
	print("DRR18 FOCUSED GODOT %s checks=%d failures=%d" % ["PASS" if _failures == 0 else "FAIL", _checks, _failures])
	quit(int(_failures > 0))

func _check_noctyrax() -> void:
	var renderer := Renderer.new()
	root.add_child(renderer)
	var rig: Node2D = renderer.rigs["rear"]
	_expect(rig.bones.size() == 22, "Rear retains the 22 production joints")
	var anchor: Array = rig.layout["floor_anchor"]
	_expect(Actor.floor_anchor("noctyrax", "rear").is_equal_approx(Vector2(anchor[0], anchor[1])),
		"Board registration matches the sole centroid")
	for direction: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]:
		var expected: Dictionary = Renderer.direction_for_delta(direction)
		renderer.present({"clip": "idle", "direction": direction}, true)
		var state: Dictionary = renderer.snapshot()
		_expect(state["clip"] == "rest" and state["facing"] == expected["facing"] and state["mirrored"] == expected["mirrored"],
			"Reduced motion keeps the directional rest for %s" % direction)
	renderer.present({"clip": "claw", "direction": Vector2i.UP, "phase": 0.37}, false)
	var held: Dictionary
	for joint: String in rig.bones:
		held[joint] = (rig.bones[joint] as Bone2D).transform
	renderer.present({"clip": "death", "phase": 0.0}, false)
	_expect(renderer.snapshot()["facing"] == "rear" and renderer.snapshot()["clip"] == "death",
		"Rear dissolve retains the submitted facing")
	for joint: String in rig.bones:
		_expect((held[joint] as Transform2D).is_equal_approx((rig.bones[joint] as Bone2D).transform),
			"Death starts from the submitted %s transform" % joint)
	renderer.free()

func _expect(condition: bool, message: String) -> bool:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("DRR18 ASSERT FAILED: " + message)
	return condition
