extends RefCounted
## Pack-only wall timer for retained board draw callbacks.

static var active: bool = false
static var frame_usec: int = 0
var started: int

static func watch() -> RefCounted:
	if not active: return null
	var stamp: RefCounted = new()
	stamp.started = Time.get_ticks_usec()
	return stamp

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE: frame_usec += Time.get_ticks_usec() - started
