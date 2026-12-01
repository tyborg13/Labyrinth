extends SceneTree
## Sample the maintained rig with the authored clocks and the live gait limits.

const Geometry = preload("res://tools/drr05/geometry.gd")
const Renderer = preload("res://scripts/vaeloryx_cutout/renderer.gd")
const CasePath := "res://experiments/cutouts/vaeloryx/v04/cutout.json"
const SampleFps := 60.0

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Supply the pose receipt path")
		quit(1)
		return
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CasePath))
	var clips: Dictionary = {"rest": {"frames": 0, "duration": 0.0}}.merged(config["clips"])
	var renderer := Renderer.new()
	root.add_child(renderer)
	renderer.set_process(false)
	var result: Dictionary = {}
	for facing: String in renderer.rigs:
		var rig: Node2D = renderer.rigs[facing]
		var layout: Dictionary = rig.layout
		var limit: float = Renderer.FRONT_MAX_TRAVEL_PER_CYCLE if facing == "front" else float(layout["rear_travel_limit"])
		var facing_samples: Dictionary = {}
		for clip: String in clips:
			var timing: Dictionary = clips[clip]
			var count: int = maxi(int(timing["frames"]), ceili(float(timing["duration"]) * SampleFps))
			var rows: Array[Dictionary]
			for index: int in range(count + 1):
				var phase: float = float(index) / maxi(count, 1)
				if clip == "walk":
					# Both screen-space lane slopes in the unreflected paint.
					# Sample the authored stride and the maximum fitted stride.
					for stride: Vector2 in [Vector2.ZERO, Vector2(2, -1).normalized() * limit, Vector2(2, 1).normalized() * limit]:
						var pose: Dictionary = Renderer.Motion.sample_pose(clip, phase, layout, facing, false, Renderer.Motion.ROAR_CLAMPS, stride)
						rig.call("_apply_sampled_pose", pose, true)
						rows.append(Geometry.bones(rig, true))
				else:
					rig.apply_pose(clip, phase)
					rows.append(Geometry.bones(rig, true))
			facing_samples[clip] = rows
		result[facing] = facing_samples
	renderer.free()
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		push_error("Could not write the pose receipt")
		quit(1)
		return
	file.store_string(JSON.stringify(result, "", true, true))
	file.close()
	print("DRR22 ACTION SAMPLES facings=%d clips=%d PASS" % [result.size(), clips.size()])
	quit()
