extends RefCounted
## Scoped timer installed only by the timing pack. Aggregate all checker
## painter callbacks in a process frame, including the new attack canvas.

static var active: bool = false
static var frame_usec: int = 0
var started: int

static func watch(kind: String) -> RefCounted:
	if not active or not kind.begins_with("content_show_through"): return null
	var stamp: RefCounted = new()
	stamp.started = Time.get_ticks_usec()
	return stamp

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE: frame_usec += Time.get_ticks_usec() - started
