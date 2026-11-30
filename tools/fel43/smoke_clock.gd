extends RefCounted
## Temporary dry-run instrumentation. The harness mounts this outside production.

static var enabled: bool = OS.get_environment("LABYRINTH_FEL43_SMOKE_CPU") == "1"
static var census: bool = OS.get_environment("LABYRINTH_FEL43_CENSUS") == "1"
static var forced_views: Array
static var factory: Callable
static var totals: Dictionary
static var masks: Array[PackedByteArray]
static var built: bool
static var comparison_usec: int
static var prep_frames: Dictionary
static var prep_call_usec: int
static var prep_call_stage: String

static func start() -> int:
	return now() if enabled else 0

static func now() -> int:
	return Time.get_ticks_usec() - comparison_usec

static func end(label: String, started: int) -> void:
	if started != 0: count(label, now() - started)

static func count(label: String, amount: int = 1) -> void:
	totals[label] = totals.get(label, 0) + amount

static func preparation(elapsed: int, stage: String) -> void:
	if not enabled: return
	count("prep.usec", elapsed)
	var frame: int = Engine.get_process_frames()
	prep_frames[frame] = prep_frames.get(frame, 0) + elapsed
	if elapsed > prep_call_usec:
		prep_call_usec = elapsed
		prep_call_stage = stage

static func report_preparation(frames: int) -> void:
	var largest: int
	var over: int
	for sample: int in prep_frames.values():
		largest = maxi(largest, sample)
		over += int(sample > 1000)
	print("FEL43 PREP_BUDGET frames=%d active=%d max_usec=%d max_call_usec=%d stage=%s over=%d %s" %
		[frames, prep_frames.size(), largest, prep_call_usec, prep_call_stage, over, "PASS" if over == 0 else "FAIL"])

static func actor_kind(view: SubViewport) -> String:
	var renderer: Node = view.get_parent()
	var path: String = renderer.get_script().resource_path if renderer != null and renderer.get_script() != null else ""
	if "protagonist_cutout" in path: return "hero"
	for dragon: String in ["vaeloryx", "noctyrax", "tharokh", "iskaldra", "vyraketh", "zekarion"]:
		if dragon + "_cutout" in path: return "dragon"
	return "enemy"
