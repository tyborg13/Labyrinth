extends "../../drr16/fight.gd"
## Sample the production rear bind and all authored endpoints. Turn uses real RunScene input.

const Geometry = preload("res://tools/drr05/geometry.gd")
const CASE := "res://experiments/cutouts/vaeloryx/v04/cutout.json"
var _live_rear_poses: Array[Dictionary]
var _watch_live: bool = false

func _capture() -> Dictionary:
	if _take == "death":
		_watch_live = true
		var death: Dictionary = await super._capture()
		_watch_live = false
		if death.is_empty() or _live_rear_poses.size() != int(death["frames"]):
			_fail("Missing live rear death frames")
			return {}
		death["rear_death_poses"] = _live_rear_poses
		print("DRR17 R1 LIVE DEATH frames=%d" % _live_rear_poses.size())
		return death
	var renderer: Node = _renderer()
	var rig: Node2D = renderer.rigs["rear"]
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CASE))
	var clips: Dictionary = {"rest": {"duration": 0.0, "frames": 0}}.merged(config["clips"])
	var poses: Dictionary = {}
	for clip: String in clips:
		var timing: Dictionary = clips[clip]
		var count: int = maxi(int(timing["frames"]), ceili(float(timing["duration"]) * FPS))
		var samples: Array[Dictionary]
		for index: int in range(count + 1):
			rig.apply_pose(clip, float(index) / maxi(1, count))
			samples.append(_sample(rig))
		poses[clip] = samples
	rig.apply_pose("rest", 0.0)
	_watch_live = true
	var turn: Dictionary = await super._capture()
	_watch_live = false
	if turn.is_empty() or _live_rear_poses.is_empty():
		_fail("Missing rear-facing turn samples")
		return {}
	poses["turn"] = _live_rear_poses
	turn["rear_poses"] = poses
	print("DRR17 R1 POSES authored_clips=%d live_rear_turn_frames=%d" % [clips.size(), _live_rear_poses.size()])
	return turn

func _frame() -> void:
	await super._frame()
	if not _watch_live:
		return
	var renderer: Node = _renderer()
	if is_instance_valid(renderer) and renderer.get("facing") == "rear":
		if _take == "turn" or renderer.get("clip") == "death":
			_live_rear_poses.append(_sample(renderer.rigs["rear"]))

func _sample(rig: Node2D) -> Dictionary:
	var result := {"bones": Geometry.bones(rig, true)}
	var neck: Bone2D = rig.bones["neck"]
	var head: Bone2D = rig.bones["head"]
	result["neck_rotation"] = neck.rotation
	result["head_rotation"] = head.rotation
	return result
