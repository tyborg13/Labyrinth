extends SceneTree

const Case = preload("res://tools/cutout_pipeline/rig.gd")
const Production = preload("res://scripts/vaeloryx_cutout/rig.gd")
const Motion = preload("res://scripts/vaeloryx_cutout/motion.gd")
const CASE_PATH := "res://experiments/cutouts/vaeloryx/v03/cutout.json"
const EPSILON := 0.001
const FPS := 60.0
const Support = preload("res://scripts/vaeloryx_cutout/front_support.gd")
const RIGID_FRONT := ["head", "wing_far", "wing_near", "wing_far_tip", "wing_near_tip", "tail_tip"]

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
	var max_production: float = 0.0
	var rear_samples: int = 0
	var max_tail: float = 0.0
	var max_wing_tip: float = 0.0
	var max_static_support: float = 0.0
	var max_plant: float = 0.0
	var max_walk_terminal: float = 0.0
	var anchors: Dictionary = {}
	var min_support: int = Support.FEET.size()
	for view: String in ["front", "rear"]:
		if not rig.set_facing(view):
			_fail("rig missing " + view)
			return
		var production := Production.new()
		production.facing = view
		root.add_child(production)
		if not production.load_rig():
			_fail("production rig missing " + view)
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
				production.apply_pose(clip, phase)
				var sample: Dictionary = {}
				if view == "rear":
					rear_samples += 1
					var before: Dictionary = baseline.call("sample_pose", clip, phase, production.layout, view)
					if before != Motion.sample_pose(clip, phase, production.layout, view):
						differing_rear += 1
				for joint: String in rig.bones:
					var transform: Transform2D = (rig.bones[joint] as Bone2D).global_transform
					var shipped: Transform2D = (production.bones[joint] as Bone2D).global_transform
					max_production = maxf(max_production, transform.origin.distance_to(shipped.origin))
					max_production = maxf(max_production, transform.x.distance_to(shipped.x))
					max_production = maxf(max_production, transform.y.distance_to(shipped.y))
					sample[joint] = [transform.x.x, transform.x.y, transform.y.x, transform.y.y,
						transform.origin.x, transform.origin.y]
					if view == "front" and (RIGID_FRONT.has(joint) or Support.FEET.has(joint)):
						max_rigid = maxf(max_rigid, absf(transform.x.length() - 1.0))
						max_rigid = maxf(max_rigid, absf(transform.y.length() - 1.0))
						max_rigid = maxf(max_rigid, absf(transform.x.dot(transform.y)))
				if clip == "walk" and view == "front":
					var planted: Array[String]
					for foot: String in Support.FEET:
						if Motion.walk_foot_state(phase, foot, layout, view)["contact"]:
							planted.append(foot)
					view_contacts.append(planted)
				if view == "front":
					var tail: Bone2D = rig.bones["tail_tip"]
					if clip == "idle":
						max_tail = maxf(max_tail, tail.global_position.distance_to(_pos(layout, "tail_tip")))
						for tip: String in ["wing_far_tip", "wing_near_tip"]:
							var wing_tip: Bone2D = rig.bones[tip]
							max_wing_tip = maxf(max_wing_tip, wing_tip.global_position.distance_to(_pos(layout, tip)))
					if clip != "walk":
						for foot: String in Support.FEET:
							var diving: bool = clip == "dive" and phase > 0.20 and phase < 0.75
							var hind_lift: bool = foot.begins_with("claw_hind_") and phase > 0.22 and phase < 0.62
							if diving and (foot == "claw_fore_near" or hind_lift):
								continue
							var static_claw: Bone2D = rig.bones[foot]
							max_static_support = maxf(max_static_support, static_claw.global_position.distance_to(_pos(layout, foot)))
					if clip == "walk":
						var support: int = 0
						for foot: String in Support.FEET:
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
			if view == "front" and clip in ["gale", "pull", "dive"]:
				var socket: String = "rake" if clip == "dive" else "maw"
				anchors[socket + "_rest"] = layout["landmarks"][socket]
				rig.apply_pose(clip, rig.playback_phase(clip, 0.42 if clip == "dive" else 0.50))
				anchors[clip] = _socket(rig, layout, socket, "head" if socket == "maw" else "claw_fore_near")
			clips[clip] = frames
		samples[view] = clips
		walk_contacts[view] = view_contacts
		production.free()
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		_fail("could not write poses")
		return
	file.store_string(JSON.stringify({"frames": samples, "rear_differences": differing_rear, "anchors": anchors,
		"walk_contacts": walk_contacts, "walk_travel": walk_travel}))
	file.close()
	print("DRR08 SUPPORT max_plant_drift=%.6f rigid_error=%.6f tail_idle_travel=%.6f wing_tip_idle_travel=%.6f walk_terminal_error=%.6f static_support_error=%.6f min_contacts=%d" %
		[max_plant, max_rigid, max_tail, max_wing_tip, max_walk_terminal, max_static_support, min_support])
	print("DRR08 PRODUCTION POSES max_basis_or_origin_error=%.6f rear_samples=%d" % [max_production, rear_samples])
	var stable: bool = maxf(max_plant, max_walk_terminal) <= EPSILON and max_rigid <= EPSILON
	stable = stable and max_static_support <= EPSILON and max_tail <= 2.0 + EPSILON and max_wing_tip <= 3.0 + EPSILON
	quit(0 if stable and min_support >= 2 and max_production <= EPSILON else 1)

func _socket(rig: Node, layout: Dictionary, socket: String, joint: String) -> Array[float]:
	var landmark: Array = layout["landmarks"][socket]
	var bone: Bone2D = rig.bones[joint]
	var anchor: Vector2 = bone.to_global(Vector2(float(landmark[0]), float(landmark[1])) - _pos(layout, joint))
	var result: Array[float]
	result.append(anchor.x)
	result.append(anchor.y)
	return result

func _pos(layout: Dictionary, name: String) -> Vector2:
	var pair: Array = layout["joints"][name]["position"]
	return Vector2(float(pair[0]), float(pair[1]))

func _fail(message: String) -> void:
	push_error("DRR08 SAMPLE FAIL: " + message)
	quit(1)
