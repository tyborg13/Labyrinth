extends RefCounted

static var active: bool
static var factory: Callable
static var totals: Dictionary
static var before_draw: int
static var masks: Array[PackedByteArray]

static func start() -> int:
	return Time.get_ticks_usec() if active else 0

static func end(label: String, started: int) -> void:
	if started == 0: return
	totals[label] = totals.get(label, 0) + Time.get_ticks_usec() - started

static func count(label: String, amount: int = 1) -> void:
	if active: totals[label] = totals.get(label, 0) + amount

