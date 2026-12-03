extends RefCounted
## Samples the real root framebuffer. Images are evidence; nothing is drawn here.
const Cases = preload("res://tools/fel79/cases.gd")
const STRIDE := 4
const HALF := Vector2i(960, 540)
const MOTION_SIZE := Vector2i(240, 135)

var directory: String
var failure: String
var pixel_file: FileAccess
var paths: Dictionary
var last_frame: int = -1
var full_input: String

func _init(output: String, tag: String) -> void:
	directory = output.path_join(tag)
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		failure = "could not create native trial directory"
		return
	pixel_file = FileAccess.open(directory.path_join("motion.rgb"), FileAccess.WRITE)
	if pixel_file == null: failure = "could not open pixel evidence"

func sample(window: Window, frame: int, free: bool, exact: bool = false) -> void:
	if not failure.is_empty(): return
	var image: Image = window.get_texture().get_image()
	if image == null or image.get_size() != Cases.SIZE:
		failure = "root framebuffer is not 1920x1080"
		return
	if frame == 0:
		full_input = "input.png"
		if image.save_png(directory.path_join(full_input)) != OK:
			failure = "could not save full input frame"
			return
	if frame >= 0 and (last_frame < 0 or exact):
		if frame % STRIDE == 0 or free or exact:
			var strip: Image = image.duplicate()
			strip.resize(HALF.x, HALF.y, Image.INTERPOLATE_LANCZOS)
			var name: String = "frame-%04d.png" % frame
			if strip.save_png(directory.path_join(name)) != OK:
				failure = "could not save strip sample " + name
				return
			paths[str(frame)] = name
		if free: last_frame = frame
	image.resize(MOTION_SIZE.x, MOTION_SIZE.y, Image.INTERPOLATE_BILINEAR)
	image.convert(Image.FORMAT_RGB8)
	pixel_file.store_buffer(image.get_data())

func finish() -> Dictionary:
	if pixel_file != null: pixel_file.close()
	var terminal: int = last_frame
	return {"input_image": full_input, "motion_rgb": "motion.rgb", "motion_size": [MOTION_SIZE.x, MOTION_SIZE.y],
		"strip_stride": STRIDE, "strip_last": terminal, "strip_frames": paths}
