extends SceneTree

const Case = preload("res://tools/cutout_pipeline/rig.gd")
const Motion = preload("res://scripts/vyraketh_cutout/motion.gd")
const CASE_PATH := "res://experiments/cutouts/vyraketh/v04/cutout.json"
const EPSILON := 0.001
const FPS := 60.0

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2:
		_fail("supply output path and baseline motion script")
		return
	var baseline: Script = load(args[1]) as Script
	var rig := Case.new()
	root.add_child(rig)
	if baseline == null or not rig.configure(CASE_PATH):
		_fail("could not load case and baseline sampler: " + str(rig.load_errors))
		return
	var samples: Dictionary = {}
	var walk_contacts: Dictionary = {}
	var walk_travel: Dictionary = {}
	var differing_rear: int = 0
	var max_rigid: float = 0.0
	var max_blade: float = 0.0
	var max_plant: float = 0.0
	var max_walk_terminal: float = 0.0
	var anchors: Dictionary = {}
	var min_support: int = Motion.LIMBS.size()
	for view: String in ["front", "rear"]:
		if not rig.set_facing(view):
			_fail("rig missing " + view)
			return
		var layout: Dictionary = rig.layout
		var clips: Dictionary = {}
		var view_contacts: Array[Array]
		var travel: Vector2 = Motion.walk_cycle_info(layout, view)["travel_per_cycle"]
		walk_travel[view] = [travel.x, travel.y]
		for clip: String in rig.config["clips"]:
			var frames: Array[Dictionary]
			var spec: Dictionary = rig.config["clips"][clip]
			var count: int = maxi(int(spec["frames"]), ceili(float(spec["duration"]) * FPS))
			var prior: Dictionary = {}
			for index: int in range(count + 1):
				var phase: float = rig.playback_phase(clip, float(index) / count)
				rig.apply_pose(clip, phase)
				var sample: Dictionary = {}
				if view == "rear":
					var before: Dictionary = baseline.call("sample_pose", clip, phase, layout, view)
					if before != Motion.sample_pose(clip, phase, layout, view):
						differing_rear += 1
				for joint: String in rig.bones:
					var transform: Transform2D = (rig.bones[joint] as Bone2D).global_transform
					sample[joint] = [transform.x.x, transform.x.y, transform.y.x, transform.y.y,
						transform.origin.x, transform.origin.y]
					if view == "front" and rig.config["rigid_bones"].has(joint):
						max_rigid = maxf(max_rigid, absf(transform.x.length() - 1.0))
						max_rigid = maxf(max_rigid, absf(transform.y.length() - 1.0))
						max_rigid = maxf(max_rigid, absf(transform.x.dot(transform.y)))
				if clip == "walk":
					var planted: Array[String]
					for foot: String in rig.config["contact_feet"]:
						if Motion.walk_foot_state(phase, foot, layout, view)["contact"]:
							planted.append(foot)
					view_contacts.append(planted)
				if view == "front":
					var tail: Bone2D = rig.bones["tail_tip"]
					if clip == "idle":
						max_blade = maxf(max_blade, tail.global_position.distance_to(_pos(layout, "tail_tip")))
					if clip == "walk":
						var support: int = 0
						for foot: String in rig.config["contact_feet"]:
							var step: Dictionary = Motion.walk_foot_state(phase, foot, layout, view)
							var claw: Bone2D = rig.bones[foot]
							if index == 0 or index == count:
								max_walk_terminal = maxf(max_walk_terminal, claw.global_position.distance_to(_pos(layout, foot)))
							var world: Vector2 = claw.global_position + travel * phase
							if bool(step["contact"]):
								support += 1
								if prior.has(foot) and index < count and float(step["cycle_phase"]) >= float(prior[foot]["phase"]):
									max_plant = maxf(max_plant, world.distance_to(prior[foot]["world"]))
								prior[foot] = {"world": world, "phase": step["cycle_phase"]}
							else:
								prior.erase(foot)
						min_support = mini(min_support, support)
				frames.append(sample)
			if view == "front" and clip in ["maw", "kindle", "crownfire", "cinderfall"]:
				rig.apply_pose(clip, Motion.CONTACT_PHASE)
				anchors[clip] = _muzzle(rig, layout)
				anchors["rest"] = layout["landmarks"]["muzzle"]
			clips[clip] = frames
		samples[view] = clips
		walk_contacts[view] = view_contacts
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		_fail("could not write poses")
		return
	file.store_string(JSON.stringify({"frames": samples, "rear_differences": differing_rear, "anchors": anchors,
		"walk_contacts": walk_contacts, "walk_travel": walk_travel}))
	file.close()
	print("DRR06 SUPPORT max_plant_drift=%.6f rigid_error=%.6f blade_error=%.6f walk_terminal_error=%.6f min_contacts=%d" % [max_plant, max_rigid, max_blade, max_walk_terminal, min_support])
	var stable: bool = maxf(max_plant, max_walk_terminal) <= EPSILON and maxf(max_rigid, max_blade) <= EPSILON
	quit(0 if stable and min_support >= 2 else 1)

func _muzzle(rig: Node, layout: Dictionary) -> Array[float]:
	var landmark: Array = layout["landmarks"]["muzzle"]
	var head: Bone2D = rig.bones["head"]
	var anchor: Vector2 = head.to_global(Vector2(float(landmark[0]), float(landmark[1])) - _pos(layout, "head"))
	var result: Array[float]
	result.append(anchor.x)
	result.append(anchor.y)
	return result

func _pos(layout: Dictionary, name: String) -> Vector2:
	var pair: Array = layout["joints"][name]["position"]
	return Vector2(float(pair[0]), float(pair[1]))

func _fail(message: String) -> void:
	push_error("DRR06 SAMPLE FAIL: " + message)
	quit(1)
