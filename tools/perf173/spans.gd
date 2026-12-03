extends RefCounted
## The probe overlay adds only these scoped calls. No production dependency.
static var active: bool
static var pending: Array[Dictionary]

class Scope:
	extends RefCounted
	var target: Array[Dictionary]
	var label: String
	var started: int

	func _init(rows: Array[Dictionary], name: String) -> void:
		target = rows
		label = name
		started = Time.get_ticks_usec()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			target.append({"name": label, "start_us": started, "us": Time.get_ticks_usec() - started})

static func begin(label: String) -> RefCounted:
	return Scope.new(pending, label) if active else null

static func take() -> Array[Dictionary]:
	var result: Array[Dictionary] = pending
	var empty: Array[Dictionary]
	pending = empty
	return result
