extends SceneTree

const Rig = preload("res://scripts/iskaldra_cutout/rig.gd")
const NATIVE_REGION := Rect2i(128, 128, 255, 255)
const FACES: Array[String] = ["front", "rear"]
const OUTPUT: String = "user://probes/drr01_rests"

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	var dry: bool = OS.get_cmdline_user_args().has("--dry-run")
	if not dry and DisplayServer.get_name() == "headless":
		_fail("rest rebake requires the real renderer")
		return
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	for view: String in FACES:
		var surface := SubViewport.new()
		surface.size = Vector2i(512, 512)
		surface.transparent_bg = true
		surface.disable_3d = true
		surface.world_2d = World2D.new()
		surface.render_target_update_mode = SubViewport.UPDATE_DISABLED if dry else SubViewport.UPDATE_ALWAYS
		root.add_child(surface)
		var rig := Rig.new()
		rig.facing = view
		rig.position = Vector2(NATIVE_REGION.position)
		surface.add_child(rig)
		if not rig.load_rig():
			_fail("Cannot load Iskaldra " + view + ": " + str(rig.load_errors))
			return
		rig.apply_pose("rest", 0.0)
		if not dry:
			await process_frame
			await RenderingServer.frame_post_draw
			var pixels: Image = surface.get_texture().get_image()
			if pixels == null or not NATIVE_REGION.encloses(pixels.get_used_rect()):
				_fail("Iskaldra " + view + " has no native silhouette or extends outside the logical body")
				return
			var rest: Image = pixels.get_region(NATIVE_REGION)
			var source: Image = Image.load_from_file("res://spec/assets/board_pixel_density/sources/assets/units/iskaldra_cutout/" + view + "/rest.png")
			if not _same_alpha(source, rest):
				_fail("Iskaldra " + view + " native rest alpha disagrees with registered ownership")
				return
			if rest.save_png(OUTPUT.path_join(view + "_native_rest.png")) != OK:
				_fail("Cannot save Iskaldra " + view + " rest")
				return
		surface.free()
	print("DRR01 REST %s PASS views=%d" % ["DRY RUN" if dry else "NATIVE", FACES.size()])
	quit()

func _same_alpha(a: Image, b: Image) -> bool:
	if a == null or a.get_size() != b.get_size():
		return false
	a.convert(Image.FORMAT_RGBA8)
	b.convert(Image.FORMAT_RGBA8)
	var first: PackedByteArray = a.get_data()
	var second: PackedByteArray = b.get_data()
	for index: int in range(3, first.size(), 4):
		if first[index] != second[index]:
			return false
	return true

func _fail(message: String) -> void:
	push_error("DRR01 REST FAIL: " + message)
	quit(1)
