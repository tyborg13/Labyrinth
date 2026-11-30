extends SceneTree
## Export production bone transforms for the CPU painted-texel envelope.

const Rig = preload("res://scripts/noctyrax_cutout/rig.gd")
const Motion = preload("res://scripts/noctyrax_cutout/motion.gd")
const Geometry = preload("res://tools/drr18/geometry.gd")
const CASE_PATH := "res://experiments/cutouts/noctyrax/v04/cutout.json"
const SAMPLE_FPS := 60.0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Supply the bounds sample JSON path.")
		quit(1)
		return
	var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CASE_PATH))["clips"]
	clips["rest"] = {"duration": 0.0, "frames": 1}
	var views: Dictionary = {}
	for facing: String in ["front", "rear"]:
		var rig := Rig.new()
		rig.facing = facing
		root.add_child(rig)
		if not rig.load_rig():
			push_error("Could not load production " + facing + " paint.")
			quit(1)
			return
		views[facing] = {}
		for clip: String in clips:
			var frames: int = maxi(int(clips[clip]["frames"]), ceili(float(clips[clip]["duration"]) * SAMPLE_FPS))
			var samples: Array[Dictionary]
			for frame: int in range(frames + 1):
				var phase: float = float(frame) / frames
				rig.call("_apply_sampled_pose", Motion.sample_pose(clip, phase, rig.layout, facing), true)
				samples.append(Geometry.bones(rig, true))
			views[facing][clip] = samples
		rig.free()
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		push_error("Could not write " + args[0])
		quit(1)
		return
	file.store_string(JSON.stringify(views, "", true, true))
	file.close()
	quit()
