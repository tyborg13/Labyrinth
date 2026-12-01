extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Cache = preload("res://scripts/unit_shadow_cache_resource.gd")
const Points = preload("res://scripts/enemy_strike_points.gd")
const Support = preload("res://scripts/vaeloryx_cutout/front_support.gd")
const Renderer = preload("res://scripts/vaeloryx_cutout/renderer.gd")
const Actor = preload("res://scripts/actor_presentation.gd")
const REAR := "res://assets/units/vaeloryx_cutout/rear/rest.png"

var _checks: int
var _failures: int

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	_check_rear()
	print("DRR27 FOCUSED GODOT %s checks=%d failures=%d" % ["PASS" if _failures == 0 else "FAIL", _checks, _failures])
	quit(int(_failures > 0))

func _check_rear() -> void:
	var board := Board.new()
	var cache: Cache = load("res://assets/generated/unit_shadow_cache.res") as Cache
	var image: Image = Image.load_from_file(REAR)
	_expect(cache.source_sha256.get(REAR) == FileAccess.get_sha256(REAR), "Rear cache binds the staged rest")
	_expect(cache.entries.get(REAR) == board.call("_compute_unit_shadow_data_for_image", image), "Rear cached texture geometry matches source")
	board.free()
	var renderer := Renderer.new()
	root.add_child(renderer)
	var rig: Node2D = renderer.rigs["rear"]
	_expect(rig.bones.size() == 23, "Grounded rear graph loads")
	_expect(Actor.floor_anchor("vaeloryx", "rear").is_equal_approx(Vector2(rig.layout.floor_anchor[0], rig.layout.floor_anchor[1])), "Board and rig register the same authored floor anchor")
	var parts: Array = rig.layout["parts"]
	_expect(parts.size() == 25, "Rear loads exactly the retained paint layers")
	for part: Dictionary in parts:
		_expect(part["name"] not in ["fore_far", "claw_fore_far", "socket_fore_far", "socket_claw_fore_far"], "Rear has no far fore paint")
	for bone: String in ["upper_fore_far", "lower_fore_far", "claw_fore_far"]:
		_expect(rig.bones.has(bone), "Rear keeps the hidden support joint " + bone)
	_expect(Vector2(rig.layout["landmarks"]["floor_contacts"]["claw_fore_far"][0], rig.layout["landmarks"]["floor_contacts"]["claw_fore_far"][1]).is_equal_approx(Vector2(112.798105, 189.866332)), "Hidden sole uses the director's contact")
	_check_strike(renderer)
	renderer.present({"clip": "idle", "direction": Vector2i.UP}, true)
	_expect(renderer.snapshot()["facing"] == "rear" and renderer.snapshot()["clip"] == "rest", "Reduced motion keeps the rear rest")
	renderer.present({"clip": "attack", "action": "guard", "direction": Vector2i.UP, "phase": 1.0}, false)
	_expect(renderer.snapshot()["clip"] == "guard", "Rear keeps the guard through the existing utility presentation")
	var held: Dictionary = {}
	for joint: String in rig.bones:
		held[joint] = (rig.bones[joint] as Bone2D).transform
	renderer.present({"clip": "death", "phase": 0.5}, false)
	_expect(renderer.snapshot()["facing"] == "rear" and renderer.snapshot()["clip"] == "death", "Rear dissolve retains the submitted facing")
	for joint: String in rig.bones:
		_expect(held[joint] == (rig.bones[joint] as Bone2D).transform, "Rear dissolve retains joint " + joint)
	renderer.free()

func _check_strike(renderer: Node) -> void:
	var actor: Dictionary = {"type": "vaeloryx"}
	var effect: Dictionary = {"kind": "melee", "intent_id": "razor_dive"}
	var settings: Dictionary = Points.settings("vaeloryx", effect)
	var rear: Node2D = renderer.rigs["rear"]
	var contact: float = Renderer.Motion.CONTACT
	var landmark: Array = rear.layout["landmarks"]["rake"]
	var rake := Vector2(landmark[0], landmark[1])
	var offset: Vector2 = rake - Support.point(rear.layout, "claw_fore_near")
	rear.apply_pose("dive", contact)
	var target: Vector2 = (rear.bones["claw_fore_near"] as Bone2D).to_global(offset)
	for delta: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]:
		var orientation: Dictionary = renderer.direction_for_delta(delta)
		var view: String = orientation["facing"]
		var samples: Array[Dictionary] = Points.samples(renderer, actor, effect, delta, settings, contact)
		var witnessed: bool = false
		for sample: Dictionary in samples:
			var progress: float = sample["progress"]
			if view == "front":
				var front: Node2D = renderer.rigs["front"]
				var front_pose: Dictionary = Renderer.Motion.sample_pose("dive", Renderer.attack_pose_phase(progress, contact), front.layout, "front")
				var old: Dictionary = settings.merged(settings["front"], true)
				var tip: Vector2 = Points.strike_point(front.layout, front_pose, old, "front")
				var grip: Vector2 = Points.world(front_pose, front.layout, old["inner_bone"]).origin
				var inner: Vector2 = tip.lerp(grip, 0.55)
				if orientation["mirrored"]:
					tip.x = 255.0 - tip.x
					inner.x = 255.0 - inner.x
				_expect(sample["tip"] == tip and sample["inner"] == inner, "Front rake samples match the shared sampler")
			if is_equal_approx(progress, contact):
				witnessed = true
				if view == "rear":
					var expected: Vector2 = Vector2(255.0 - target.x, target.y) if orientation["mirrored"] else target
					_expect(expected.is_equal_approx(sample["tip"]), "Rear rake contact follows the four-foot rig's near foreclaw")
		_expect(witnessed, "Rake samples include exact result boundary")
	print("DRR27 STRIKE tested both reflections and front trail parity")

func _expect(condition: bool, message: String) -> bool:
	_checks += 1
	if not condition:
		printerr("DRR27 ASSERT FAILED: " + message)
		_failures += 1
	return condition
