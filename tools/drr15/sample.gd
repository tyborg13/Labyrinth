extends "geometry.gd"

const Editable = preload("res://tools/cutout_pipeline/rig.gd")
const Motion = preload("res://scripts/zekarion_cutout/motion.gd")
const CASE_PATH := "res://experiments/cutouts/zekarion/v04/cutout.json"
const EPSILON := 0.001
const FX_BIND_FRAMES := 600

func _capture() -> Dictionary:
	var board_data: Dictionary = super._capture()
	var renderer: Node = _renderer()
	var fx: Node = renderer.get("body_fx")
	if fx == null:
		_fail("Missing Zekarion body FX")
		return {}
	renderer.set_process(false)
	for frame: int in FX_BIND_FRAMES:
		if fx.bind_when_ready():
			break
		await process_frame
	if fx.frames.is_empty():
		_fail("Zekarion FX cache failed to bind")
		return {}
	fx.set_state(false, true)
	var keys: Dictionary = {}
	for view: String in ["front", "rear"]:
		keys[view] = {}
		for surface: RefCounted in fx.frames[view]["surfaces"]:
			var positions: Array[Array]
			for index: int in surface.part.keys:
				var cell: Vector2i = surface.part.cell(index) + surface.part.bind_offset
				positions.append([cell.x, cell.y])
			if not positions.is_empty():
				keys[view][surface.part.name] = positions
	var editable := Editable.new()
	root.add_child(editable)
	var baseline: Script = load(_arg(OS.get_cmdline_user_args(), "--baseline-motion")) as Script
	if baseline == null or not editable.configure(CASE_PATH):
		_fail("Could not load the editable case and base sampler")
		return {}
	var differences: int = 0
	var sample_count: int = 0
	var clips: Dictionary = {"rest": {"duration": 0.0, "frames": 0}}.merged(editable.config["clips"])
	var front: Node2D = renderer.rigs["front"]
	var rear: Node2D = renderer.rigs["rear"]
	editable.set_facing("rear")
	var frames: Dictionary = {}
	var live_fx: Dictionary = {}
	var max_plant_drift: float = 0.0
	var max_pose_error: float = 0.0
	var travel: Vector2 = Motion.walk_cycle_info(rear.layout, "rear")["travel_per_cycle"]
	var board: Control = _scene.get("board_view")
	var tile_origin: Vector2 = board.call("_tile_center", Vector2i.ZERO)
	var tile_end: Vector2 = board.call("_tile_center", Vector2i(0, -1))
	var source_scale: float = board.call("source_pixel_scale_for_type", "zekarion")
	var tile_travel: float = tile_origin.distance_to(tile_end) / source_scale
	renderer.call("_fit_walk_travel", tile_travel)
	var live_travel: float = renderer.get("_front_walk_travel")
	var live_walk_poses: Array[Dictionary]
	var walk_supports: Array[Array]
	var minimum_supports: int = Motion.FEET.size()
	for clip: String in clips:
		var spec: Dictionary = clips[clip]
		var count: int = maxi(int(spec["frames"]), ceili(float(spec["duration"]) * FPS))
		var rows: Array[Dictionary]
		var prior: Dictionary = {}
		var fx_cells: int = 0
		fx.rng.seed = 15
		fx.reset_particles()
		for index: int in range(count + 1):
			var progress: float = float(index) / maxi(count, 1)
			var phase: float = 0.0 if clip == "rest" else editable.playback_phase(clip, progress)
			if baseline.call("sample_pose", clip, phase, front.layout, "front") != Motion.sample_pose(clip, phase, front.layout, "front"):
				differences += 1
			sample_count += 1
			rear.apply_pose(clip, phase)
			editable.apply_pose(clip, phase)
			var production: Dictionary = Geometry.bones(rear, true)
			var authoring: Dictionary = Geometry.bones(editable, true)
			for joint: String in production:
				for axis: int in production[joint].size():
					max_pose_error = maxf(max_pose_error, absf(production[joint][axis] - authoring[joint][axis]))
			rows.append(production)
			if clip == "walk":
				var supported: int = 0
				var support: Array[String]
				for foot: String in Motion.FEET:
					var step: Dictionary = Motion.walk_foot_state(phase, foot, rear.layout, "rear")
					var bone: Bone2D = rear.bones[foot]
					if step["contact"]:
						supported += 1
						support.append(foot)
						var world: Vector2 = rear.to_local(bone.global_position) + travel * phase
						if prior.has(foot):
							max_plant_drift = maxf(max_plant_drift, world.distance_to(prior[foot]))
						prior[foot] = world
					else:
						prior.erase(foot)
				minimum_supports = mini(minimum_supports, supported)
				rear.call("_apply_sampled_pose", Motion.sample_pose(clip, phase, rear.layout, "rear",
					false, Motion.ROAR_CLAMPS, live_travel), true)
				live_walk_poses.append(Geometry.bones(rear, true))
				walk_supports.append(support)
			# This uses the production pools and surfaces for the sampled rear pose.
			fx.advance(1.0 / FPS, "rear", Transform2D.IDENTITY, Vector2.ONE)
			fx_cells += fx.get("_cells").size()
		frames[clip] = rows
		live_fx[clip] = fx_cells
	editable.free()
	print("DRR15 CASE parity_error=%.6f walk_max_plant_drift=%.6f minimum_supports=%d" % [
		max_pose_error, max_plant_drift, minimum_supports])
	board_data.merge({"frames": 1, "poses": frames, "front_differences": differences,
		"front_samples": sample_count, "keys": keys, "fx_cells": live_fx,
		"live_walk_poses": live_walk_poses, "walk_supports": walk_supports, "live_walk_travel": live_travel,
		"pose_ok": max_pose_error <= EPSILON and max_plant_drift <= EPSILON and minimum_supports >= 2})
	return board_data
