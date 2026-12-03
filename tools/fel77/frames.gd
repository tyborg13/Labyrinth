extends RefCounted
const SIZE := Vector2i(1920, 1080)
const CROP := Vector2i(560, 400)
const PRE := 4
const POST := 16
const STEP := 2
const CROP_MARGIN := 18
const REVIEW_LEAD := 120

var failure: String
var _board: Control
var _recipe: Dictionary
var _output: String
var _crop: Rect2i
var _pixels: Dictionary
var _impact: Image

func begin(board: Control, recipe: Dictionary, mover: Dictionary, output: String, from: Vector2i, to: Vector2i) -> void:
	_board = board
	_recipe = recipe
	_output = output
	var screen: Transform2D = board.get_global_transform_with_canvas()
	var bounds := Rect2()
	var distance: int = absi(to.x - from.x) + absi(to.y - from.y)
	var footprint: Vector2i = board.call("_resolved_unit_footprint", mover)
	for step: int in range(distance + 1):
		var anchor := Vector2i(Vector2(from).lerp(Vector2(to), float(step) / float(maxi(distance, 1))).round())
		for y: int in footprint.y:
			for x: int in footprint.x:
				var points: PackedVector2Array = board.call("_tile_polygon", anchor + Vector2i(x, y))
				for point: Vector2 in points:
					var pixel: Vector2 = screen * point
					bounds = bounds.expand(pixel) if bounds.has_area() else Rect2(pixel, Vector2.ONE)
	var center: Vector2 = bounds.get_center()
	var top_left := Vector2i((center - Vector2(CROP) / 2.0).round()).clamp(Vector2i.ZERO, SIZE - CROP)
	_crop = Rect2i(top_left, CROP)
	if not Rect2(_crop).encloses(bounds.grow(CROP_MARGIN)):
		failure = "560x400 crop cannot enclose staged footprint path %s" % bounds

func capture(index: int, start: int, impact: bool) -> String:
	if not failure.is_empty(): return failure
	var image: Image = _board.get_tree().root.get_texture().get_image()
	if image == null or image.get_size() != SIZE: return "MovieWriter root readback is not 1920x1080"
	_pixels[index] = image.get_region(_crop)
	if impact: _impact = image
	# Leave a little extra pre-roll for timing review and keep the memory
	# bounded until motion actually begins.
	if start < 0: _pixels.erase(index - REVIEW_LEAD - 1)
	return ""

func finish(first: int, last: int, contact: int, dry: bool) -> Dictionary:
	if not failure.is_empty(): return {}
	var strip: Array[int]
	for frame: int in range(first, last + 1, STEP): strip.append(frame)
	var meta: Dictionary = {"crop_box": [_crop.position.x, _crop.position.y, CROP.x, CROP.y],
		"strip_frames": strip, "last_strip_boundary": last}
	if dry: return meta
	var tag: String = _recipe["id"]
	var directory: String = _output.path_join(tag)
	if DirAccess.make_dir_recursive_absolute(directory) != OK: return _error("could not make frame directory")
	var name: String = tag + "-impact.png"
	var full: String = _output.path_join(name)
	if _impact == null or _impact.save_png(full) != OK: return _error("could not write full impact frame")
	print(full)
	var files: Dictionary
	for frame: int in _pixels:
		var file: String = "%s/frame-%04d.png" % [tag, frame]
		if _pixels[frame].save_png(_output.path_join(file)) != OK: return _error("could not write crop " + file)
		files[frame] = file
	if not files.has(contact) or not strip.all(func(frame: int) -> bool: return files.has(frame)):
		return _error("capture is missing a required strip or contact sample")
	meta.merge({"impact_image": name, "strip_image": tag + "/strip.png", "crop_images": files})
	return meta

func _error(message: String) -> Dictionary:
	failure = message
	return {}
