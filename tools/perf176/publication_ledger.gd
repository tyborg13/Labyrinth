extends RefCounted
## Isolated proof receipts. Worker threads own their individual spans.

class Span extends RefCounted:
	var kind: String
	var started: int
	var frame: int
	var main: bool
	var counted: Callable

	func _init(label: String, include: Callable = Callable()) -> void:
		kind = label
		counted = include
		frame = Engine.get_process_frames()
		main = OS.get_thread_caller_id() == OS.get_main_thread_id()
		started = Time.get_ticks_usec()

	func _notification(what: int) -> void:
		if what != NOTIFICATION_PREDELETE: return
		var elapsed: int = Time.get_ticks_usec() - started
		if counted.is_valid() and not counted.call(): return
		print("PERF176 PUBLICATION ", JSON.stringify({"kind": kind, "frame": frame, "main": main, "start_us": started, "us": elapsed}))
