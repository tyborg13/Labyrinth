extends Node
## Like hitch_census/trace.gd, attach before scene creation, bracket native
## draws at post-draw, and use process-to-process with a last-priority
## _process witness headlessly. Times are wall splits, not exclusive CPU.
const Spans = preload("res://tools/perf173/spans.gd")
const Work = preload("res://tools/perf173/draw_work.gd")
var native: bool
var frames: Array[Dictionary]
var phase: String
var new_shader_cache_files: Dictionary
var _cache_before: Dictionary
var _active: bool
var _previous: int
var _physics: int
var _process_start: int
var _process_end: int
var _pre_draw: int
var _previous_pipelines: int
var _previous_texture_bytes: int

func _enter_tree() -> void:
	native = DisplayServer.get_name() != "headless"
	process_priority = 2147483647
	get_tree().physics_frame.connect(_physics_boundary)
	get_tree().process_frame.connect(_process_boundary)
	if native:
		RenderingServer.frame_pre_draw.connect(_draw_boundary)
		RenderingServer.frame_post_draw.connect(_sample)

func start(label: String) -> void:
	phase = label
	_cache_before = _shader_cache_files("user://shader_cache")
	frames.clear()
	Spans.take()
	Spans.active = true
	Work.take()
	Work.active = true
	_active = true
	_previous = Time.get_ticks_usec()
	_physics = 0
	_process_start = 0
	_process_end = 0
	_pre_draw = 0
	_previous_pipelines = _pipelines()
	_previous_texture_bytes = _texture_bytes()

func finish() -> Array[Dictionary]:
	_active = false
	Spans.active = false
	Work.active = false
	new_shader_cache_files = _shader_cache_files("user://shader_cache")
	for path: String in _cache_before:
		new_shader_cache_files.erase(path)
	return frames.duplicate()

func _physics_boundary() -> void:
	if _active and _physics == 0:
		_physics = Time.get_ticks_usec()

func _process_boundary() -> void:
	if not _active: return
	var now: int = Time.get_ticks_usec()
	if not native:
		_sample(now)
		_physics = 0
	_process_start = now
	_process_end = 0

func _process(_delta: float) -> void:
	if _active:
		_process_end = Time.get_ticks_usec()

func _draw_boundary() -> void:
	if _active:
		_pre_draw = Time.get_ticks_usec()

func _sample(end_us: int = 0) -> void:
	if not _active: return
	if end_us == 0: end_us = Time.get_ticks_usec()
	var first_physics: int = _physics if _physics >= _previous else _process_start
	var complete: bool = _process_start >= _previous and _process_end >= _process_start
	var pipelines: int = _pipelines()
	var texture_bytes: int = _texture_bytes()
	var phase_frame: int = Engine.get_process_frames() - (0 if native else 1)
	var phases: Dictionary = {}
	var host: Node = get_tree().current_scene
	if is_instance_valid(host) and host.has_method("initial_presentation_is_ready"):
		if host.get("_runtime_performance_frame_id") == phase_frame:
			phases = host.get("_runtime_performance_frame_phase_usec").duplicate()

	var visibility: String = _visibility(host)
	var evidence: Dictionary = Work.take()
	frames.append({
		"frame": Engine.get_process_frames(),
		"wall_us": end_us - _previous,
		"pre_physics_us": first_physics - _previous if complete and native else null,
		"physics_us": _process_start - first_physics if complete and native else null,
		"process_us": _process_end - _process_start if complete else null,
		"pre_draw_gap_us": _pre_draw - _process_end if native and complete and _pre_draw >= _process_end else null,
		"pre_draw_us": _pre_draw if native and _pre_draw >= _previous else null,
		"draw_us": end_us - _pre_draw if native and _pre_draw >= _previous else null,
		"time_process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"canvas_pipelines": pipelines - _previous_pipelines if native else null,
		"texture_bytes_delta": texture_bytes - _previous_texture_bytes if native and texture_bytes >= 0 and _previous_texture_bytes >= 0 else null,
		"window_focused": DisplayServer.window_is_focused() if native else null,
		"phase": phase,
		"visibility": visibility,
		"complete": complete,
		"spans": Spans.take(),
		"game_spans_us": phases,
	}.merged(evidence))
	_previous = end_us
	_previous_pipelines = pipelines
	_previous_texture_bytes = texture_bytes
	if native:
		_physics = 0
		_process_start = 0
		_process_end = 0
		_pre_draw = 0

func _pipelines() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS) if native else 0

func _texture_bytes() -> int:
	if not native: return -1
	var monitor: float = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	# The backend can briefly return an out-of-range/saturated counter.
	return int(monitor) if is_finite(monitor) and monitor >= 0.0 and monitor < float(1 << 62) else -1

func _visibility(host: Node) -> String:
	var transition: Node = get_tree().root.get_node_or_null("MenuRunTransition")
	if is_instance_valid(transition):
		var cover: CanvasItem = transition.get("_surface")
		if cover != null and cover.visible and cover.self_modulate.a >= 1.0:
			return "loading_cover"
		if transition.get("phase") == &"revealing": return "board_visible"
	if is_instance_valid(host) and host.has_method("initial_presentation_is_ready"):
		if is_instance_valid(host.board_view) and host.board_view.is_visible_in_tree():
			return "board_visible"
	return "title"

static func _shader_cache_files(directory: String, relative: String = "") -> Dictionary:
	var files: Dictionary = {}
	for leaf: String in DirAccess.get_files_at(directory):
		var file: FileAccess = FileAccess.open(directory.path_join(leaf), FileAccess.READ)
		if file != null:
			files[relative.path_join(leaf)] = file.get_length()
	for child: String in DirAccess.get_directories_at(directory):
		files.merge(_shader_cache_files(directory.path_join(child), relative.path_join(child)))
	return files

static func summarize(rows: Array[Dictionary]) -> Dictionary:
	var sorted: Array[Dictionary] = rows.duplicate()
	sorted.sort_custom(_slower)
	var spans: Dictionary = {}
	for row: Dictionary in rows:
		for span: Dictionary in row["spans"]:
			var entry: Dictionary = spans.get(span.name, {"count": 0, "first_us": span.us, "total_us": 0, "max_us": 0})
			entry.count += 1
			entry.total_us += span.us
			entry.max_us = maxi(entry.max_us, span.us)
			spans[span.name] = entry
	var visibility_max_us: Dictionary = {}
	var compilation_frames: Array[Dictionary]
	var focus_samples: Dictionary = {"focused": 0, "unfocused": 0}
	var texture_submissions: int = 0
	var texture_allocations: int = 0
	var texture_delta_frames: int = 0
	var unknown_texture_deltas: int = 0
	var pipelines: int = 0
	for row: Dictionary in rows:
		var visibility: String = row["visibility"]
		visibility_max_us[visibility] = maxi(int(visibility_max_us.get(visibility, 0)), row["wall_us"])
		texture_submissions += row["texture_submissions"].size()
		texture_allocations += row["texture_allocations"].size()
		if row["texture_bytes_delta"] == null: unknown_texture_deltas += 1
		elif int(row["texture_bytes_delta"]) != 0: texture_delta_frames += 1
		if row["window_focused"] != null:
			focus_samples["focused" if row["window_focused"] else "unfocused"] += 1
		if int(row.get("canvas_pipelines") if row.get("canvas_pipelines") != null else 0) > 0:
			pipelines += int(row["canvas_pipelines"])
			compilation_frames.append({"frame": row["frame"], "phase": row["phase"], "visibility": visibility,
				"count": row["canvas_pipelines"], "draw_candidates": row["draw_candidates"],
				"prewarm_submissions": row["prewarm_submissions"]})
	return {"frames": rows.size(), "top": sorted.slice(0, 5), "spans": spans,
		"longest_us": sorted[0]["wall_us"] if not sorted.is_empty() else 0,
		"longest_by_visibility_us": visibility_max_us, "window_focused": focus_samples,
		"canvas_pipelines": pipelines, "compilation_frames": compilation_frames,
		"texture_submission_count": texture_submissions, "texture_allocation_count": texture_allocations,
		"texture_delta_frames": texture_delta_frames,
		"unknown_texture_delta_frames": unknown_texture_deltas}

static func _slower(a: Dictionary, b: Dictionary) -> bool:
	return a["wall_us"] > b["wall_us"]
