extends SceneTree

const SIZE := Vector2i(1920, 1080)
const CASES: PackedStringArray = ["burrow_board", "burrow_popup", "worldspine_control", "burrow_grimoire"]

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path():
		_fail("Expected the absolute native proof directory.")
		return
	var out: String = args[0]
	var release: String = out.path_join("release")
	var branch: String = out.path_join("branch")
	var old_regions: Variant = JSON.parse_string(FileAccess.get_file_as_string(release.path_join("regions.json")))
	var new_regions: Variant = JSON.parse_string(FileAccess.get_file_as_string(branch.path_join("regions.json")))
	if not old_regions is Dictionary or not new_regions is Dictionary:
		_fail("Both runs must write crop regions.")
		return
	var dry_run: bool = args.has("--dry-run")
	for id: String in CASES:
		var old_rect: Rect2i = _region(old_regions.get(id))
		var new_rect: Rect2i = _region(new_regions.get(id))
		if not old_rect.has_area() or not new_rect.has_area():
			_fail(id + " must reach the crop on both builds.")
			return
		var region: Rect2i = old_rect.merge(new_rect)
		if dry_run:
			print("FEL48 WOULD CROP %s %s" % [id, region])
			continue
		var filename: String = id + "_1920x1080.png"
		var old_image: Image = Image.load_from_file(release.path_join(filename))
		var new_image: Image = Image.load_from_file(branch.path_join(filename))
		if not _correct_size(old_image) or not _correct_size(new_image):
			_fail("Missing or wrong-size image: " + filename)
			return
		old_image.convert(Image.FORMAT_RGBA8)
		new_image.convert(Image.FORMAT_RGBA8)
		var side_by_side := Image.create_empty(region.size.x * 2, region.size.y, false, Image.FORMAT_RGBA8)
		side_by_side.blit_rect(old_image, region, Vector2i.ZERO)
		side_by_side.blit_rect(new_image, region, Vector2i(region.size.x, 0))
		var crop: String = out.path_join(id + "_side_by_side.png")
		if side_by_side.save_png(crop) != OK:
			_fail("Could not save " + crop)
			return
		print("FEL48 CROP %s sha256=%s" % [crop, FileAccess.get_sha256(crop)])
	print("FEL48 PAIRS PASS %s pairs=%d" % ["headless-dry-run" if dry_run else "renderer", CASES.size()])
	quit(0)

func _region(values: Variant) -> Rect2i:
	if not values is Array or values.size() != 4: return Rect2i()
	var rect := Rect2i(int(values[0]), int(values[1]), int(values[2]), int(values[3]))
	return rect if Rect2i(Vector2i.ZERO, SIZE).encloses(rect) else Rect2i()

func _correct_size(image: Image) -> bool:
	return image != null and image.get_size() == SIZE

func _fail(message: String) -> void:
	printerr("FEL48 PAIRS FAIL " + message)
	quit(1)
