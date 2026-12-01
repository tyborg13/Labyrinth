extends SceneTree
## Evaluate the unchanged pose graph against the old and new layout inputs.

const Geometry = preload("res://tools/drr05/geometry.gd")
const Renderer = preload("res://scripts/vaeloryx_cutout/renderer.gd")
const CasePath := "res://experiments/cutouts/vaeloryx/v04/cutout.json"
const SampleFps: float = 60.0

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2:
		_fail("supply baseline layout and pose receipt")
		return
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CasePath))
	var clips: Dictionary = {"rest": {"frames": 0, "duration": 0.0}}.merged(config["clips"])
	clips.erase("walk") # The live RunScene supplies each walk frame and fitted stride.
	var renderer := Renderer.new()
	root.add_child(renderer)
	renderer.set_process(false)
	var rig: Node2D = renderer.rigs["rear"]
	var layout: Dictionary = rig.layout
	var samples: Dictionary = {}
	for clip: String in clips:
		var timing: Dictionary = clips[clip]
		var count: int = maxi(int(timing["frames"]), ceili(float(timing["duration"]) * SampleFps))
		var rows: Array[Dictionary]
		for frame: int in range(count + 1):
			var phase: float = float(frame) / maxi(count, 1)
			var pose: Dictionary = Renderer.Motion.sample_pose(clip, phase, layout, "rear")
			if pose != Renderer.Motion.sample_pose(clip, phase, old, "rear"):
				_fail("layout alters %s at frame %d" % [clip, frame])
				return
			rig.call("_apply_sampled_pose", pose, true)
			rows.append(Geometry.bones(rig, true))
		samples[clip] = rows
	renderer.free()
	var file := FileAccess.open(args[1], FileAccess.WRITE)
	if file == null:
		_fail("could not write pose receipt")
		return
	file.store_string(JSON.stringify(samples, "", true, true))
	file.close()
	print("DRR27 POSES authored_clips=%d unchanged=all PASS" % samples.size())
	quit()

func _fail(message: String) -> void:
	push_error("DRR27 POSES FAIL: " + message)
	quit(1)
