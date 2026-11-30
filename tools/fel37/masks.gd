extends SceneTree

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2 or args[1] not in ["rest", "clips", "budget"]:
		push_error("FEL37 expected pose folder and rest, clips or budget mode")
		quit(1)
		return
	var count: int = 0
	if args[1] == "budget":
		for file: String in DirAccess.get_files_at(args[0]):
			if not file.ends_with(".png") or file.ends_with("-holes.png"): continue
			var output: String = args[0].path_join(file.get_basename() + "-holes.png")
			if FileAccess.file_exists(output):
				count += 1
				continue
			if not _mask(args[0].path_join(file), output):
				quit(1)
				return
			count += 1
		print("FEL37 SOFTWARE_MASK mode=budget takes=%d" % count)
		quit(0 if count > 0 else 1)
		return
	for unit: String in DirAccess.get_directories_at(args[0]):
		var unit_dir: String = args[0].path_join(unit)
		for view: String in DirAccess.get_directories_at(unit_dir):
			var folder: String = unit_dir.path_join(view)
			if args[1] == "rest":
				count += int(_mask(folder.path_join("rest.png"), folder.path_join("holes.png")))
			else:
				for clip: String in DirAccess.get_directories_at(folder):
					var clip_dir: String = folder.path_join(clip)
					for frame: String in DirAccess.get_files_at(clip_dir):
						if not frame.ends_with(".png") or frame.ends_with("-holes.png"): continue
						count += int(_mask(clip_dir.path_join(frame), clip_dir.path_join(frame.get_basename() + "-holes.png")))
	print("FEL37 SOFTWARE_MASK mode=%s takes=%d" % [args[1], count])
	quit(0 if count > 0 else 1)

func _mask(input: String, output: String) -> bool:
	var image: Image = Image.load_from_file(input)
	if image == null or image.is_empty():
		push_error("FEL37 cannot load " + input)
		return false
	# The previous pose-dump probe stores grayscale rasters directly as alpha.
	# Static body textures instead have RGB paint and an alpha channel.
	var size: Vector2i = image.get_size()
	var bits: PackedByteArray
	if image.get_format() == Image.FORMAT_L8:
		bits = image.get_data()
		for i: int in bits.size(): bits[i] = int(bits[i] > 127)
	else:
		bits = Alpha.solid_pixels(image, Rect2i(Vector2i.ZERO, size))
	if Alpha.hole_image(bits, size).save_png(output) != OK:
		push_error("FEL37 cannot save " + output)
		return false
	return true
