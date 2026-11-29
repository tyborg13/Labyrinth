extends RefCounted
## Collect original images on the main thread. Only the finished inputs go
## to the worker, so an abandoned acquisition has no task to reap.
const Source = preload("res://scripts/dragon_body_fx/source.gd")
const IMAGE_BUDGET_USEC: int = 2000

var parts_by_view: Dictionary
var images: Dictionary
var _paths := PackedStringArray()
var _last_frame: int
var _max_read_usec: int

func _init(descriptions: Dictionary) -> void:
	_last_frame = Engine.get_process_frames()
	var unique: Dictionary
	for view: String in descriptions:
		var parts: Array[Dictionary]
		for part: Dictionary in descriptions[view]:
			var path: String = part["path"]
			parts.append({"name": part["name"], "offset": part["offset"], "path": path, "mesh": part["mesh"]})
			if not unique.has(path):
				unique[path] = true
				_paths.append(path)
		parts_by_view[view] = parts

func acquire() -> bool:
	# Two renderers can share one cache entry during a handoff. Spend its
	# budget once, and always allow the first read to make forward progress.
	var frame: int = Engine.get_process_frames()
	if frame == _last_frame: return false
	_last_frame = frame
	var deadline: int = Time.get_ticks_usec() + IMAGE_BUDGET_USEC
	var started: int = Time.get_ticks_usec()
	while images.size() < _paths.size():
		var path: String = _paths[images.size()]
		images[path] = Source.original_image(path)
		var now: int = Time.get_ticks_usec()
		_max_read_usec = maxi(_max_read_usec, now - started)
		if now + _max_read_usec >= deadline: break
		started = now
	return images.size() == _paths.size()
