extends SceneTree
## Sample the production rigs at every authored and 60 Hz phase.

const Renderer = preload("res://scripts/vyraketh_cutout/renderer.gd")
const Motion = preload("res://scripts/vyraketh_cutout/motion.gd")
const Geometry = preload("res://tools/drr05/geometry.gd")
const CLIPS := "res://experiments/cutouts/vyraketh/v05/cutout.json"
const FPS := 60.0

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(1)
		return
	var renderer := Renderer.new()
	root.add_child(renderer)
	renderer.set_process(false)
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CLIPS))
	var clips: Dictionary = {"rest": {"duration": 0.0, "frames": 0}}.merged(config["clips"])
	var result: Dictionary = {}
	for view: String in ["front", "rear"]:
		var rig: Node2D = renderer.rigs[view]
		var sampled: Dictionary = {}
		for clip: String in clips:
			var timing: Dictionary = clips[clip]
			var count: int = maxi(ceili(timing["duration"] * FPS), int(timing["frames"]))
			var phases := PackedFloat64Array()
			for frame: int in range(count + 1):
				phases.append(_phase(timing, float(frame) / maxi(1, count)))
			for frame: int in range(int(timing["frames"])):
				var span: int = int(timing["frames"]) - int(not timing.get("loop", false))
				var phase: float = _phase(timing, float(frame) / maxi(1, span))
				if not phases.has(phase):
					phases.append(phase)
			phases.sort()
			var samples: Array[Dictionary]
			for phase: float in phases:
				rig.call("apply_pose", clip, phase)
				samples.append({"phase": phase, "bones": Geometry.bones(rig, true)})
			sampled[clip] = samples
		result[view] = sampled
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_string(JSON.stringify(result))
	file.close()
	renderer.free()
	print("DRR24 POSES views=%d clips=%d PASS" % [result.size(), clips.size()])
	quit()

func _phase(timing: Dictionary, progress: float) -> float:
	var keys: Array = timing.get("phase_curve", [])
	for index: int in range(1, keys.size()):
		if progress <= float(keys[index][0]):
			return lerpf(keys[index - 1][1], keys[index][1], inverse_lerp(keys[index - 1][0], keys[index][0], progress))
	return progress
