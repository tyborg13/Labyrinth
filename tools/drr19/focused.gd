extends SceneTree

const Renderer = preload("res://scripts/vyraketh_cutout/renderer.gd")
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
	var renderer := Renderer.new()
	root.add_child(renderer)
	var rear: Node2D = renderer.rigs["rear"]
	var anchor: Array = rear.layout["floor_anchor"]
	_expect(rear.bones.size() == 21, "Vyraketh rear keeps its 21-joint topology")
	_expect(Actor.floor_anchor("vyraketh", "rear").is_equal_approx(Vector2(anchor[0], anchor[1])),
		"Vyraketh rear uses the planted centroid on the board")
	for direction: Vector2i in [Vector2i.UP, Vector2i.LEFT]:
		renderer.present({"clip": "idle", "direction": direction}, true)
		var rest: Dictionary = renderer.snapshot()
		_expect(rest["clip"] == "rest" and rest["facing"] == "rear"
			and rest["mirrored"] == (direction == Vector2i.LEFT), "Rear reduced-motion rest matches the facing")
		renderer.present({"clip": "roar", "direction": direction, "phase": 0.5}, false)
		_expect(renderer.snapshot()["clip"] == "roar" and renderer.facing == "rear", "Rear roar retains explicit approach")
		var held: Dictionary = {}
		for joint: String in rear.bones:
			held[joint] = (rear.bones[joint] as Bone2D).transform
		renderer.present({"clip": "death", "phase": 0.0}, false)
		_expect(renderer.snapshot()["clip"] == "death" and renderer.facing == "rear", "Rear dissolve keeps its facing")
		for joint: String in rear.bones:
			_expect(held[joint].is_equal_approx((rear.bones[joint] as Bone2D).transform),
				"Rear dissolve begins at the submitted joint: " + joint)
	renderer.free()
	print("DRR19 FOCUSED GODOT %s checks=%d failures=%d" % ["PASS" if _failures == 0 else "FAIL", _checks, _failures])
	quit(int(_failures > 0))

func _expect(condition: bool, message: String) -> bool:
	_checks += 1
	if not condition:
		printerr("DRR19 ASSERT FAILED: " + message)
		_failures += 1
	return condition
