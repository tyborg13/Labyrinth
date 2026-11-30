extends SceneTree

const Rig = preload("res://scripts/vyraketh_cutout/rig.gd")
const OUTPUT := "user://probes/drr19_front"
const FPS := 60.0
const CANVAS := Vector2i(512, 512)
const CASE := "res://experiments/cutouts/vyraketh/v04/cutout.json"

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1 or DisplayServer.get_name() == "headless":
		_fail("requires native pixels and a digest output path")
		return
	var surface := SubViewport.new()
	surface.size = CANVAS
	surface.transparent_bg = true
	surface.disable_3d = true
	surface.world_2d = World2D.new()
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(surface)
	var rig := Rig.new()
	rig.facing = "front"
	surface.add_child(rig)
	if not rig.load_rig() or DirAccess.make_dir_recursive_absolute(OUTPUT) != OK:
		_fail("could not mount front production rig")
		return
	var digests: Dictionary = {}
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CASE))
	var clips: Dictionary = {"rest": {"frames": 0, "duration": 0.0}}.merged(config["clips"])
	for reflected: bool in [false, true]:
		rig.position = Vector2(383, 128) if reflected else Vector2(128, 128)
		rig.scale = Vector2(-1, 1) if reflected else Vector2.ONE
		for clip: String in clips:
			var timing: Dictionary = clips[clip]
			var count: int = maxi(int(timing["frames"]), ceili(float(timing["duration"]) * FPS))
			for index: int in range(count + 1):
				rig.apply_pose(clip, float(index) / maxi(1, count))
				await process_frame
				await RenderingServer.frame_post_draw
				var pixels: Image = surface.get_texture().get_image()
				if pixels == null or pixels.get_used_rect().size == Vector2i.ZERO:
					_fail("missing front pixels")
					return
				var key: String = "%s/%s/%d" % ["reflected" if reflected else "front", clip, index]
				var hash := HashingContext.new()
				hash.start(HashingContext.HASH_SHA256)
				hash.update(pixels.get_data())
				digests[key] = hash.finish().hex_encode()
				if clip == "rest" and not reflected:
					if pixels.save_png(OUTPUT.path_join("front.png")) != OK:
						_fail("could not save front witness")
						return
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		_fail("could not save front digest comparison input")
		return
	file.store_string(JSON.stringify(digests))
	file.close()
	print("DRR19 FRONT NATIVE sampled=%d" % digests.size())
	quit()

func _fail(message: String) -> void:
	push_error("DRR19 FRONT NATIVE FAIL: " + message)
	quit(1)
