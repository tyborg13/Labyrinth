extends SceneTree

const Case = preload("res://tools/cutout_pipeline/rig.gd")
const Motion = preload("res://experiments/cutouts/iskaldra/v03/motion.gd")
const CASE_PATH: String = "res://experiments/cutouts/iskaldra/v03/cutout.json"

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var rig := Case.new()
	root.add_child(rig)
	if args.is_empty() or args.size() > 2 or not rig.configure(CASE_PATH):
		push_error("DRR01 could not configure case: " + str(rig.load_errors))
		quit(1)
		return
	var finite_travel: float = float(args[1]) if args.size() == 2 else 0.0
	var samples: Dictionary = {}
	var support_error: float = 0.0
	var plant_drift: float = 0.0
	var rigid_error: float = 0.0
	for view: String in rig.config["layouts"]:
		rig.set_facing(view)
		var layout: Dictionary = rig.layout
		var clips: Dictionary = {}
		for clip: String in rig.config["clips"]:
			if finite_travel > 0.0 and clip != "walk":
				continue
			var prior_support: Dictionary = {}
			var frame_count: int = int(rig.config["clips"][clip]["frames"])
			var frames: Array[Dictionary]
			for index: int in range(frame_count + 1):
				var phase: float = rig.playback_phase(clip, float(index) / frame_count)
				if finite_travel > 0:
					rig.call("_apply_sampled_pose", Motion.sample_pose(clip, phase, layout, view, finite_travel))
				else:
					rig.apply_pose(clip, phase)
				var sample: Dictionary = {}
				for joint: String in rig.bones:
					var transform: Transform2D = (rig.bones[joint] as Bone2D).global_transform
					if rig.config["rigid_bones"].has(joint):
						rigid_error = maxf(rigid_error, absf(transform.x.length() - 1.0))
						rigid_error = maxf(rigid_error, absf(transform.y.length() - 1.0))
						rigid_error = maxf(rigid_error, absf(transform.x.dot(transform.y)))
					sample[joint] = [
						transform.x.x, transform.x.y, transform.y.x, transform.y.y,
						transform.origin.x, transform.origin.y
					]
				frames.append(sample)
				if clip in ["walk", "idle", "roar", "hit", "death"]:
					for foot: String in rig.config["contact_feet"]:
						var side: String = foot.trim_prefix("foot_")
						var sole: Array = layout["landmarks"]["sole_" + side]
						var point := Vector2(float(sole[0]), float(sole[1]))
						var anchor: Vector2 = point - Motion.point(layout, foot)
						var transform: Transform2D = (rig.bones[foot] as Bone2D).global_transform
						var expected: Vector2 = point
						if clip == "walk":
							var walk: Dictionary = Motion.walk_foot_state(phase, foot, layout, view, finite_travel)
							expected = (walk["target"] as Vector2) + anchor
							var velocity: Vector2 = Motion.walk_cycle_info(layout, view)["travel_per_cycle"]
							if finite_travel > 0.0:
								velocity = velocity.normalized() * finite_travel
							var world_sole: Vector2 = transform * anchor + velocity * phase
							var prior: Dictionary = prior_support.get(foot, {})
							if not prior.is_empty() and bool(walk["contact"]) and bool(prior["contact"]) and float(walk["cycle_phase"]) >= float(prior["phase"]):
								plant_drift = maxf(plant_drift, world_sole.distance_to(prior["sole"]))
							prior_support[foot] = {"sole": world_sole, "contact": walk["contact"], "phase": walk["cycle_phase"]}
							if index == 0 or index == frame_count:
								support_error = maxf(support_error, point.distance_to(transform * anchor))
						support_error = maxf(support_error, (transform * anchor).distance_to(expected))
			clips[clip] = frames
		samples[view] = clips
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null or maxf(maxf(support_error, plant_drift), rigid_error) > 0.001:
		push_error("DRR01 pose sampling failed. Support error %f, drift %f, rigid basis error %f" % [support_error, plant_drift, rigid_error])
		quit(1)
		return
	file.store_string(JSON.stringify(samples))
	file.close()
	print("DRR01 SUPPORT max_source_px_error=%.6f plant_drift=%.6f rigid_error=%.6f" % [support_error, plant_drift, rigid_error])
	quit()
