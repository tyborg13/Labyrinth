extends SceneTree

const Editable = preload("res://tools/cutout_pipeline/rig.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Renderer = preload("res://scripts/vaeloryx_cutout/renderer.gd")
const Motion = preload("res://scripts/vaeloryx_cutout/motion.gd")
const Support = preload("res://scripts/vaeloryx_cutout/front_support.gd")
const Geometry = preload("res://tools/drr05/geometry.gd")
const CASE_PATH := "res://experiments/cutouts/vaeloryx/v04/cutout.json"
const EPSILON := 0.001
const FPS := 60.0
const FX_BIND_FRAMES := 600
const FX_SEED := 16

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2:
		_fail("supply output and baseline sampler paths")
		return
	var baseline: Script = load(args[1]) as Script
	var editable := Editable.new()
	root.add_child(editable)
	if baseline == null or not editable.configure(CASE_PATH) or not editable.set_facing("rear"):
		_fail("could not load the editable rear and base sampler")
		return
	var renderer := Renderer.new()
	var board := Board.new()
	root.add_child(board)
	board.add_child(renderer)
	if renderer.body_fx == null:
		_fail("could not mount production gusts")
		return
	renderer.set_process(false)
	for frame: int in FX_BIND_FRAMES:
		if renderer.body_fx.bind_when_ready():
			break
		await process_frame
	var fx: Node = renderer.body_fx
	if fx.frames.is_empty():
		_fail("could not bind production gust sources")
		return
	fx.set_process(false)
	var front: Node2D = renderer.rigs["front"]
	var rear: Node2D = renderer.rigs["rear"]
	front.hide()
	rear.show()
	fx.set_state(false, true)
	var pools: Dictionary
	for facing: String in ["front", "rear"]:
		pools[facing] = {}
		for pool: RefCounted in fx.frames[facing]["pools"][0].inside:
			pools[facing][pool.surface.part.name] = pool.cells.size()
	var clips: Dictionary = {"rest": {"duration": 0.0, "frames": 0}}.merged(editable.config["clips"])
	var report: Dictionary = {"poses": {}, "births": {}, "pools": pools, "front_differences": 0,
		"front_samples": 0}
	var travel: Vector2 = Motion.walk_cycle_info(rear.layout, "rear")["travel_per_cycle"]
	report["travel"] = Geometry.pair(travel)
	var limit: Vector2 = travel.normalized() * float(rear.layout["rear_travel_limit"])
	var limits: Array[Dictionary]
	for index: int in range(int(editable.config["clips"]["walk"]["frames"]) + 1):
		var phase: float = float(index) / float(editable.config["clips"]["walk"]["frames"])
		rear.call("_apply_sampled_pose", Motion.sample_pose("walk", phase, rear.layout,
			"rear", false, Motion.ROAR_CLAMPS, limit), true)
		limits.append(Geometry.bones(rear, true))
	report["walk_limit"] = limits
	var max_pose_error: float = 0.0
	var max_plant_drift: float = 0.0
	var fixed_plant_error: float = 0.0
	var min_support: int = Support.FEET.size()
	for clip: String in clips:
		var timing: Dictionary = clips[clip]
		var count: int = maxi(int(timing["frames"]), ceili(float(timing["duration"]) * FPS))
		var rows: Array[Dictionary]
		var births: Dictionary
		var prior: Dictionary
		var seen: Dictionary
		fx.reset_particles()
		fx.rng.seed = FX_SEED
		for index: int in range(count + 1):
			var progress: float = float(index) / maxi(count, 1)
			var phase: float = 0.0 if clip == "rest" else editable.playback_phase(clip, progress)
			if baseline.call("sample_pose", clip, phase, front.layout, "front") != Motion.sample_pose(clip, phase, front.layout, "front"):
				report["front_differences"] += 1
			report["front_samples"] += 1
			rear.apply_pose(clip, phase)
			editable.apply_pose(clip, phase)
			var live: Dictionary = Geometry.bones(rear, true)
			var authored: Dictionary = Geometry.bones(editable, true)
			for name: String in live:
				for axis: int in live[name].size():
					max_pose_error = maxf(max_pose_error, absf(live[name][axis] - authored[name][axis]))
			rows.append(live)
			if clip == "walk":
				var supports: int = 0
				for foot: String in Support.FEET:
					var step: Dictionary = Motion.walk_foot_state(phase, foot, rear.layout, "rear")
					if not step["contact"]:
						prior.erase(foot)
						continue
					supports += 1
					var bone: Bone2D = rear.bones[foot]
					var world: Vector2 = rear.to_local(bone.global_position) + travel * phase
					if prior.has(foot) and float(step["cycle_phase"]) >= float(prior[foot]["phase"]):
						max_plant_drift = maxf(max_plant_drift, world.distance_to(prior[foot]["world"]))
					prior[foot] = {"world": world, "phase": step["cycle_phase"]}
				min_support = mini(min_support, supports)
			elif clip != "dive":
				for foot: String in Support.FEET:
					var bone: Bone2D = rear.bones[foot]
					fixed_plant_error = maxf(fixed_plant_error, rear.to_local(bone.global_position).distance_to(Support.point(rear.layout, foot)))
			# Existing death presentation disables FX. Other clips sample births
			# from the production pool and record the actual source positions.
			if clip in ["rest", "death"]:
				continue
			fx.advance(1.0 / FPS, "rear", Transform2D.IDENTITY, Vector2.ONE)
			for particle: Dictionary in fx.systems[0].alive:
				var at: float = particle["at"]
				if not seen.has(at):
					seen[at] = true
					if not births.has(index):
						births[index] = []
					births[index].append(Geometry.pair(rear.to_local(particle["origin"])))
		report["poses"][clip] = rows
		report["births"][clip] = births
	report["pose_ok"] = maxf(max_pose_error, maxf(max_plant_drift, fixed_plant_error)) <= EPSILON and min_support >= 2
	print("DRR16 CASE parity_error=%.6f walk_max_plant_drift=%.6f fixed_plant_error=%.6f minimum_supports=%d front_samples=%d" %
		[max_pose_error, max_plant_drift, fixed_plant_error, min_support, report["front_samples"]])
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		_fail("cannot write sampled poses")
		return
	file.store_string(JSON.stringify(report))
	file.close()
	quit()

func _fail(message: String) -> void:
	push_error("DRR16 SAMPLE FAIL: " + message)
	quit(1)
