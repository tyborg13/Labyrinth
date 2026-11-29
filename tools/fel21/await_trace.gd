extends RefCounted
## The generated copies resume the original await expression. The marker
## before it also hands the causal parent to an instrumented callee, once.

static var input_dispatch: bool
static var _origin: int
static var _locked: bool
static var _waits: Array[Dictionary]
static var _edges: Array[Dictionary]
static var _forks: Array[Dictionary]
static var _dispatch: Dictionary
static var _tween_sources: Dictionary

static func start(origin: int) -> void:
	_origin = origin
	_locked = false
	input_dispatch = false
	_waits = []
	_edges = []
	_forks = []
	_tween_sources.clear()
	clear_dispatch()


static func finish() -> Dictionary:
	_tween_sources.clear()
	var gate: Dictionary = {}
	for wait: Dictionary in _waits:
		if wait["parent"] != 0 or not wait["branch"].is_empty(): continue
		if not wait.has("end_frame") or wait["end_frame"] <= wait["start_frame"]: continue
		if gate.is_empty() or wait["end_ms"] > gate["end_ms"]: gate = wait
	_origin = 0
	_locked = false
	clear_dispatch()
	return {"waits": _waits, "edges": _edges, "forks": _forks, "gate_id": gate.get("id", 0), "gate": gate.get("callee", "")}


static func lock_edge(value: bool, site: String) -> void:
	if _origin == 0 or value == _locked or input_dispatch: return
	_locked = value
	_edges.append({"locked": value, "site": site, "ms": _ms(), "frame": Engine.get_process_frames()})


static func enter(callee: String) -> Dictionary:
	if _dispatch.get("callee", "") != callee:
		if _origin != 0 and _locked and callee == "_begin_locked_hand_render_cache":
			return {"branch": "deferred hand capture"}
		return {}
	var parent: Dictionary = _dispatch
	clear_dispatch()
	return parent


static func begin(parent: Dictionary, site: String, callee: String) -> Dictionary:
	if _origin == 0 or not _locked or input_dispatch: return {}
	var entry: Dictionary = {"id": _waits.size() + 1, "origin": _origin, "site": site,
		"start_ms": _ms(), "start_frame": Engine.get_process_frames(), "callee": callee,
		"parent": parent.get("id", 0), "branch": parent.get("branch", ""),
		"fork_id": parent.get("fork_id", 0)}
	_waits.append(entry)
	if not callee.is_empty(): _dispatch = entry
	return entry


static func end(entry: Dictionary) -> void:
	if entry.is_empty() or int(entry["origin"]) != _origin: return
	entry["end_ms"] = _ms()
	entry["end_frame"] = Engine.get_process_frames()
	if not _dispatch.is_empty() and is_same(_dispatch, entry): clear_dispatch()


static func fork(parent: Dictionary, callee: String, branch: String, site: String) -> void:
	if _origin == 0 or not _locked: return
	var entry: Dictionary = {"callee": callee, "branch": branch, "parent": parent.get("id", 0),
		"fork_id": _forks.size() + 1, "parent_fork_id": parent.get("fork_id", 0),
		"site": site, "start_ms": _ms()}
	_forks.append(entry)
	_dispatch = entry


static func clear_dispatch() -> void:
	_dispatch = {}


static func observe(entry: Dictionary, value: Variant) -> Variant:
	if entry.is_empty() or not value is Signal: return value
	var signal_value: Signal = value
	var emitter: Object = signal_value.get_object()
	entry["signal"] = str(signal_value.get_name())
	entry["emitter"] = _emitter_name(emitter)
	entry["emitter_id"] = signal_value.get_object_id()
	if emitter is SceneTreeTimer: entry["timer_seconds_left"] = emitter.time_left
	if emitter is Tween:
		entry["tween_elapsed_seconds"] = emitter.get_total_elapsed_time()
	if emitter != null and "_hold_end_usec" in emitter:
		entry["sampler"] = (emitter.get_script() as Script).resource_path.trim_prefix("res://")
		entry["authored_frames"] = emitter.get("_schedule").size()
		entry["authored_hold_ms"] = emitter.get("_hold_end_usec") / 1000.0
	return value


static func _emitter_name(emitter: Object) -> String:
	if emitter == RenderingServer: return "RenderingServer"
	if emitter is Node: return str(emitter.get_path())
	if emitter == null: return "(emitter freed)"
	return emitter.get_class()


static func _ms() -> float:
	return (Time.get_ticks_usec() - _origin) / 1000.0


static func track_tween(tween: Tween, target: Object, site: String) -> void:
	if _origin == 0 or not is_instance_valid(target): return
	_tween_sources[tween.get_instance_id()] = {"target": weakref(target), "site": site}


static func tween_source(tween_id: int) -> Dictionary:
	return _tween_sources.get(tween_id, {})
