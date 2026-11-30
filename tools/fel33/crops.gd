extends SceneTree

const FRAME_SIZE := Vector2i(1920, 1080)
const CROP_PADDING := 12
const CROP_SCALE := 2

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1 or not _compare(args[0]):
		push_error("FEL33 missing required matched frame or tile crop")
		quit(1)
		return
	quit()


func _compare(folder: String) -> bool:
	var selection: Array = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("selection.json")))
	var crops: String = folder.path_join("comparison")
	if DirAccess.make_dir_recursive_absolute(crops) != OK: return false
	var count: int = 0
	for frame: Dictionary in selection:
		var name: String = "%02d-%s" % [int(frame["rank"]), frame["key"]]
		var base: String = folder.path_join("base-frames").path_join(name)
		var branch: String = folder.path_join("branch-frames").path_join(name)
		var a: Image = Image.load_from_file(base + ".png")
		var b: Image = Image.load_from_file(branch + ".png")
		if a == null or b == null or a.get_size() != FRAME_SIZE or b.get_size() != FRAME_SIZE: return false
		if not _join(a, b).save_png(crops.path_join(name + ".png")) == OK: return false
		var a_rows: Array = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
		var b_rows: Array = JSON.parse_string(FileAccess.get_file_as_string(branch + ".json"))
		if a_rows.size() != frame["expected_tiles"].size() or b_rows.size() != a_rows.size(): return false
		for index: int in a_rows.size():
			var left: Dictionary = a_rows[index]
			var right: Dictionary = b_rows[index]
			var tile: Array = frame["expected_tiles"][index]
			if left["tile"] != tile or right["tile"] != tile: return false
			var rect: Rect2i = _bounds(left["rect"]).merge(_bounds(right["rect"])).grow(CROP_PADDING)
			rect = Rect2i(Vector2i.ZERO, FRAME_SIZE).intersection(rect)
			if not rect.has_area(): return false
			var comparison: Image = _join(a.get_region(rect), b.get_region(rect))
			comparison.resize(comparison.get_width() * CROP_SCALE, comparison.get_height() * CROP_SCALE, Image.INTERPOLATE_NEAREST)
			var path: String = crops.path_join("%s-tile-%d-%d-2x.png" % [name, int(tile[0]), int(tile[1])])
			if comparison.save_png(path) != OK: return false
			count += 1
	print("FEL33 NATIVE frames=%d crops=%d path=%s PASS" % [selection.size(), count, crops])
	return true


func _bounds(data: Array) -> Rect2i:
	var at := Vector2(data[0], data[1])
	var size := Vector2(data[2], data[3])
	return Rect2i(Vector2i(at.floor()), Vector2i((at + size).ceil() - at.floor()))


func _join(left: Image, right: Image) -> Image:
	left.convert(Image.FORMAT_RGBA8)
	right.convert(Image.FORMAT_RGBA8)
	var pair := Image.create_empty(left.get_width() + right.get_width(), left.get_height(), false, Image.FORMAT_RGBA8)
	pair.blit_rect(left, Rect2i(Vector2i.ZERO, left.get_size()), Vector2i.ZERO)
	pair.blit_rect(right, Rect2i(Vector2i.ZERO, right.get_size()), Vector2i(left.get_width(), 0))
	return pair
