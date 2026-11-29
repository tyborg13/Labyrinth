extends Node
## The same compressed-texture fallback as the reviewer's release-pack probe.
const Fx = preload("res://scripts/dragon_body_fx/layer.gd")
const Paint = preload("res://paint.png")
const SEED: int = 42
const RANDOM_FREES: int = 20
const STRESS_PARTS: int = 32
const MAX_DELAY_USEC: int = 20000
const MAX_FREE_USEC: int = 1000000
const VIEWPORT_SIZE := Vector2i(512, 512)

class Renderer extends Node:
	var rigs: Dictionary

class Rig extends Node2D:
	var _source_data: RefCounted
	var bones: Dictionary
	var layout: Dictionary = {"parts": []}

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var packed: bool = not FileAccess.file_exists("res://paint.png") and Paint is CompressedTexture2D
	print("DRR03 pack raw_png=%s texture=%s" % [FileAccess.file_exists("res://paint.png"), Paint.get_class()])
	if not packed:
		get_tree().quit(1)
		return
	Paint.set_meta("asset_source_path", "res://paint.png")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var receipt := FileAccess.open(args[0], FileAccess.WRITE)
	if receipt == null:
		get_tree().quit(1)
		return
	var wait: bool = args.has("wait")
	var stress: bool = args.has("stress")
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var pending: int
	var max_free: int
	var count: int = RANDOM_FREES if stress else 1
	for index: int in count:
		var renderer := _mount("probe_%d" % index, STRESS_PARTS if stress else 1)
		var fx: Fx = renderer.find_child("Fx", true, false)
		var task: int = fx._cache_entry.task
		if task < 0 and fx.has_method("_prepare_bake"):
			# This fixture has one source path. Let its creation frame
			# finish, then sample the task in the frame that dispatches it.
			fx.set_process(false)
			var mount_frame: int = Engine.get_process_frames()
			while Engine.get_process_frames() == mount_frame:
				await get_tree().process_frame
			fx.call("_prepare_bake")
			task = fx._cache_entry.task
		if task < 0:
			get_tree().quit(1)
			return
		if wait:
			while not WorkerThreadPool.is_task_completed(task):
				await get_tree().process_frame
		var delay: int = rng.randi_range(0, MAX_DELAY_USEC) if stress else 0
		if delay > 0:
			OS.delay_usec(delay)
		var complete: bool = WorkerThreadPool.is_task_completed(task)
		pending += int(not complete)
		var before: String = "DRR03 pack before_free index=%d delay_us=%d completed=%s" % [index, delay, complete]
		print(before)
		# Preserve the final event even when the timed-out process cannot flush stdout.
		receipt.store_line(before)
		receipt.flush()
		var start: int = Time.get_ticks_usec()
		renderer.free()
		var elapsed: int = Time.get_ticks_usec() - start
		max_free = maxi(max_free, elapsed)
		var after: String = "DRR03 pack after_free index=%d elapsed_us=%d" % [index, elapsed]
		print(after)
		receipt.store_line(after)
	var passed: bool = max_free < MAX_FREE_USEC and (pending == 0 if wait else pending > 0)
	print("DRR03 pack frees=%d pending=%d max_free_us=%d %s" % [count, pending, max_free, "PASS" if passed else "FAIL"])
	receipt.close()
	get_tree().quit(int(not passed))

func _mount(cache_id: String, part_count: int) -> Renderer:
	var renderer := Renderer.new()
	add_child(renderer)
	var body := SubViewport.new()
	body.size = VIEWPORT_SIZE
	body.world_2d = World2D.new()
	renderer.add_child(body)
	var rig := Rig.new()
	body.add_child(rig)
	renderer.rigs["front"] = rig
	var bone := Node2D.new()
	rig.add_child(bone)
	rig.bones["root"] = bone
	for index: int in part_count:
		var paint := Sprite2D.new()
		paint.name = "Paint%d" % index
		paint.texture = Paint
		bone.add_child(paint)
		rig.layout["parts"].append({"name": str(paint.name), "bone": "root", "offset": [index, 0]})
	var fx := Fx.new()
	fx.name = "Fx"
	body.add_child(fx)
	fx.setup(renderer, cache_id, Fx.definition("iskaldra"))
	return renderer
