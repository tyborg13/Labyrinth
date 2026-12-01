extends SceneTree

const FRAME_SIZE := Vector2i(1920, 1080)
const CROP_ZOOM := 2
const CAPTURES := ["placed_light", "meteorfall", "boss_area", "event_wrap", "chronicle_empty",
	"your_kit", "noctyrax_lineup"]

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("Expected a capture output directory")
		quit(1)
		return
	var out: String = args[0]
	var release: String = out.path_join("release")
	var branch: String = out.path_join("branch")
	var before: Variant = JSON.parse_string(FileAccess.get_file_as_string(release.path_join("crops.json")))
	var after: Variant = JSON.parse_string(FileAccess.get_file_as_string(branch.path_join("crops.json")))
	if not before is Dictionary or not after is Dictionary:
		printerr("Expected crop rectangles from both builds")
		quit(1)
		return
	for name: String in CAPTURES:
		if not before.has(name) or not after.has(name) or not _pair(out, name, release, branch, _rect(before[name]).merge(_rect(after[name]))):
			printerr("Could not compose pair and crop for ", name)
			quit(1)
			return
	print("POL90 COMPOSE PASS pairs=%d path=%s" % [CAPTURES.size(), out])
	quit()

func _rect(from: Array) -> Rect2i:
	return Rect2i(int(from[0]), int(from[1]), int(from[2]) - int(from[0]), int(from[3]) - int(from[1]))

func _pair(out: String, name: String, release: String, branch: String, crop: Rect2i) -> bool:
	var left: Image = Image.load_from_file(release.path_join(name + ".png"))
	var right: Image = Image.load_from_file(branch.path_join(name + ".png"))
	if left == null or right == null or left.get_size() != FRAME_SIZE or right.get_size() != FRAME_SIZE:
		return false
	if not crop.has_area() or not Rect2i(Vector2i.ZERO, FRAME_SIZE).encloses(crop): return false
	left.convert(Image.FORMAT_RGB8)
	right.convert(Image.FORMAT_RGB8)
	var pair: Image = _join(left, right)
	if pair.save_png(out.path_join(name + "_pair.png")) != OK: return false
	var cropped: Image = _join(left.get_region(crop), right.get_region(crop))
	cropped.resize(cropped.get_width() * CROP_ZOOM, cropped.get_height() * CROP_ZOOM, Image.INTERPOLATE_NEAREST)
	return cropped.save_png(out.path_join(name + "_crop_2x.png")) == OK

func _join(left: Image, right: Image) -> Image:
	var size: Vector2i = left.get_size()
	var pair: Image = Image.create_empty(size.x * 2, size.y, false, Image.FORMAT_RGB8)
	var rect := Rect2i(Vector2i.ZERO, size)
	pair.blit_rect(left, rect, Vector2i.ZERO)
	pair.blit_rect(right, rect, Vector2i(size.x, 0))
	return pair
