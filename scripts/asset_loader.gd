extends RefCounted
class_name AssetLoader

static var _hitch_trace_enabled: bool = OS.get_environment("LABYRINTH_HITCH_TRACE") == "1"

const TypedArrays = preload("res://scripts/typed_arrays.gd")
const CelLook = preload("res://scripts/cel_look.gd")
const RoomImportImage = preload("res://scripts/room_import_image.gd")
const BonfirePayload = preload("res://scripts/bonfire_texture_payload.gd")
const BonfireJobs = preload("res://scripts/bonfire_texture_jobs.gd")
const BONFIRE_LOAD := &"BonfireRoomLoad"

const TEXTURE_EXTENSIONS: PackedStringArray = ["svg", "png", "webp", "jpg"]
const PNG_FIRST_TEXTURE_EXTENSIONS: PackedStringArray = ["png", "svg", "webp", "jpg"]
const AUDIO_EXTENSIONS: PackedStringArray = ["wav", "ogg"]
const DEFAULT_ALPHA_POLYGON_THRESHOLD: float = 0.08
const DEFAULT_ALPHA_POLYGON_SIMPLIFY_EPSILON: float = 3.0
const DEFAULT_ALPHA_POLYGON_MIN_AREA: float = 8.0
const CASTLE_CONTROL_ACCENT_HUE_MAX: float = 0.12
const CASTLE_CONTROL_ACCENT_HUE_WRAP_MIN: float = 0.92
const CASTLE_CONTROL_ACCENT_MIN_SATURATION: float = 0.40
const CASTLE_CONTROL_ACCENT_MIN_VALUE: float = 0.16
const CASTLE_CONTROL_ACCENT_MIN_RED_DOMINANCE: float = 0.10

static var _alpha_polygon_cache: Dictionary = {}
static var _castle_control_texture_cache: Dictionary = {}
static var _flipped_texture_cache: Dictionary = {}
static var _outline_clean_texture_cache: Dictionary = {}
static var _scaled_texture_cache: Dictionary = {}
static var _texture_used_rect_cache: Dictionary = {}
static var _audio_cache: Dictionary = {}
static var _looping_audio_cache: Dictionary = {}
static var _font_cache: Dictionary = {}
static var _texture_cache: Dictionary = {}
static var _prepared_textures: Dictionary = {}

# The encounter owns the strong references to speculative textures. Consumers
# keep their ordinary references and look up the same texture through the loader.
class TexturePreparationScope extends RefCounted:
	var textures: Dictionary = {}

static func _retain_prepared_texture(scope: TexturePreparationScope, key: String, texture: Texture2D) -> void:
	if texture == null: return
	scope.textures[key] = texture
	_prepared_textures[key] = weakref(texture)

static func _prepared_texture(key: String) -> Texture2D:
	var reference: WeakRef = _prepared_textures.get(key)
	if reference == null: return null
	var texture: Texture2D = reference.get_ref() as Texture2D
	if texture == null: _prepared_textures.erase(key)
	return texture

# The source texture owns this guard; the cache holds rectangles only. Atlas
# keys use the source's instance ID, so keep them until that source is freed,
# even if the particular AtlasTexture that first populated a key dies sooner.
class TextureBoundsLifetime extends RefCounted:
	var cache: Dictionary
	var keys: Dictionary = {}

	func _init(bounds_cache: Dictionary) -> void:
		cache = bounds_cache

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			for key: String in keys:
				cache.erase(key)

# Each worker owns only its newly decoded CPU Image. Texture creation, source
# tagging and the shared caches stay on the main thread. The drain joins the
# outstanding task on tree shutdown; cancellation never publishes into a freed
# scene and every pool task is reclaimed, including interrupted transitions.
class PreparationCancellation extends RefCounted:
	var _mutex := Mutex.new()
	var _requested: bool = false

	func cancel() -> void:
		_mutex.lock()
		_requested = true
		_mutex.unlock()

	func is_cancelled() -> bool:
		_mutex.lock()
		var cancelled: bool = _requested
		_mutex.unlock()
		return cancelled

class SourceImageResult extends RefCounted:
	var value: Variant
	var paths: PackedStringArray
	var variant_paths: PackedStringArray
	var variant_failures: Array[String]
	var source_first: Array[bool]
	var source_routes: Array[bool]
	var images: Array[Image]
	var decode_room_imports: bool = false
	var cancellation := PreparationCancellation.new()

class SourceImageDrain extends Node:
	var task_id: int = -1
	var group_id: int = -1
	var result: SourceImageResult
	func _ready() -> void:
		set_process(false)

	func decode_completed() -> bool:
		return group_id < 0 or WorkerThreadPool.is_group_task_completed(group_id)

	func reap_when_complete() -> void:
		if result != null: result.cancellation.cancel()
		set_process(true)

	func _process(_delta: float) -> void:
		if task_id >= 0 and not WorkerThreadPool.is_task_completed(task_id): return
		if not decode_completed(): return
		join()
		queue_free()

	func join() -> void:
		if group_id >= 0:
			WorkerThreadPool.wait_for_group_task_completion(group_id)
			group_id = -1
		if task_id >= 0:
			WorkerThreadPool.wait_for_task_completion(task_id)
			task_id = -1

	func _exit_tree() -> void:
		# A normal consumer may still be publishing the joined result over
		# several frames. Only a drain with outstanding work cancels here.
		if result != null and (task_id >= 0 or group_id >= 0):
			result.cancellation.cancel()
		join()

const PREPARATION_STOPPED := &"labyrinth_asset_preparation_stopped"

static func preparation_is_stopping(root: Node) -> bool:
	return root.has_meta(PREPARATION_STOPPED)

static func preparation_is_active(root: Node, still_active: Callable) -> bool:
	return is_instance_valid(root) and not preparation_is_stopping(root) and (
		# No guard means active; a guard whose owner was freed means stop.
		still_active.is_null() or (still_active.is_valid() and bool(still_active.call()))
	)

static func cancel_preparation_for(root: Node) -> void:
	root.set_meta(PREPARATION_STOPPED, true)
	for child: Node in root.get_children():
		if child is SourceImageDrain: child.reap_when_complete()
		if child is BonfireJobs: child.stop()

static func has_preparation_drains(root: Node) -> bool:
	for child: Node in root.get_children():
		if child is SourceImageDrain or child is BonfireJobs: return true
	return false

const PREPARATION_SLICE_USEC: int = 11000
const DEFAULT_STEP_ESTIMATE_USEC: int = 250
const COLD_IMPORT_ESTIMATE_USEC: int = 2000
const SOURCE_UPLOAD_ESTIMATE_USEC: int = 500
const ROOM_DECODE_WORKERS: int = 2
const ROOM_COVER_INTERVAL_USEC: int = 50000
const ROOM_RENDER_RESERVE_USEC: int = 10000
const SLOW_ROOM_OVERHEAD_USEC: int = 16000
const ROOM_OVERHEAD_RETENTION: float = 0.75
static var _preparation_frame: int = -1
static var _preparation_usec: int = 0
static var _native_preparation_clock: bool = false
static var _preparation_step_usec: Dictionary = {}
static var _last_preparation_boundary_usec: int = 0
static var _room_preparation: WeakRef

class RoomPreparationBudget extends RefCounted:
	var alive: Callable
	var slow_overhead_usec: int = 0
	var saw_slow_frame: bool = false

	func observe(interval_usec: int, preparation_usec: int) -> void:
		var overhead: int = maxi(0, interval_usec - preparation_usec)
		# Keep a recent slow sample long enough to batch the next small jobs.
		# Subtract measured preparation so our own slices do not hold it high.
		slow_overhead_usec = maxi(overhead, int(slow_overhead_usec * ROOM_OVERHEAD_RETENTION))
		saw_slow_frame = saw_slow_frame or overhead > SLOW_ROOM_OVERHEAD_USEC

	func allowance_usec() -> int:
		return clampi(PREPARATION_SLICE_USEC + slow_overhead_usec - SLOW_ROOM_OVERHEAD_USEC,
			PREPARATION_SLICE_USEC, ROOM_COVER_INTERVAL_USEC - ROOM_RENDER_RESERVE_USEC)

static func begin_room_preparation(alive: Callable) -> RoomPreparationBudget:
	_refresh_preparation_slice()
	var budget := RoomPreparationBudget.new()
	budget.alive = alive
	_room_preparation = weakref(budget)
	return budget

static func _active_room_budget() -> RoomPreparationBudget:
	if _room_preparation == null: return null
	var budget: RoomPreparationBudget = _room_preparation.get_ref() as RoomPreparationBudget
	return budget if budget != null and bool(budget.alive.call()) else null

static func _advance_preparation_frame(consecutive: bool = true) -> void:
	var now: int = Time.get_ticks_usec()
	var budget: RoomPreparationBudget = _active_room_budget()
	if consecutive and budget != null and _last_preparation_boundary_usec > 0:
		budget.observe(now - _last_preparation_boundary_usec, _preparation_usec)
	_last_preparation_boundary_usec = now
	_preparation_usec = 0

# Several covered preparation jobs can resume on the same frame. Give their
# atomic main-thread steps a shared budget.
static func _refresh_preparation_slice() -> void:
	if _native_preparation_clock: return
	var frame: int = Engine.get_process_frames()
	if frame != _preparation_frame:
		var consecutive: bool = frame == _preparation_frame + 1
		_preparation_frame = frame
		_advance_preparation_frame(consecutive)

# Native work resumed by post-draw and the following process callbacks belongs
# to one presentation interval. Headless uses one process-frame interval.
static func start_presented_preparation_frame() -> void:
	_native_preparation_clock = true
	_advance_preparation_frame()

static func preparation_slice_full(step: StringName = &"", estimate: int = DEFAULT_STEP_ESTIMATE_USEC) -> bool:
	_refresh_preparation_slice()
	if _preparation_usec == 0: return false
	var expected: int = maxi(estimate, int(_preparation_step_usec.get(step, 0)))
	var budget: RoomPreparationBudget = _active_room_budget()
	var allowance: int = budget.allowance_usec() if budget != null else PREPARATION_SLICE_USEC
	return _preparation_usec >= allowance or _preparation_usec + expected > allowance

static func count_preparation_work(started_usec: int, step: StringName = &"") -> void:
	_refresh_preparation_slice()
	var elapsed: int = Time.get_ticks_usec() - started_usec
	_preparation_usec += elapsed
	if not step.is_empty(): _preparation_step_usec[step] = elapsed

static func wait_for_preparation_slice(present: Callable, alive: Callable, step: StringName = &"", estimate: int = DEFAULT_STEP_ESTIMATE_USEC) -> void:
	while preparation_slice_full(step, estimate) and bool(alive.call()):
		record_preparation_yield()
		await present.call()

static func record_preparation_yield() -> void:
	if not _hitch_trace_enabled: return
	var budget: RoomPreparationBudget = _active_room_budget()
	_hitch_sink().hitch_preparation_yield(budget.allowance_usec() if budget != null else PREPARATION_SLICE_USEC)

static func _texture_preparation_active(drain: Variant, still_active: Callable) -> bool:
	return is_instance_valid(drain) and drain.is_inside_tree() and preparation_is_active(drain.get_parent(), still_active)

static func present_preparation_frame(tree: SceneTree) -> void:
	if DisplayServer.get_name() == "headless": await tree.process_frame
	else: await RenderingServer.frame_post_draw

static func prepare_textures_for(root: Node, manifest: Dictionary, present_frame: Callable,
		still_active: Callable = Callable(), publish_ready: Callable = Callable(), decode_room_imports: bool = false,
		scope: TexturePreparationScope = null) -> void:
	if preparation_is_stopping(root): return
	var drain := SourceImageDrain.new()
	drain.name = "SourceImageDecodeDrain"
	drain.process_mode = Node.PROCESS_MODE_ALWAYS
	drain.result = SourceImageResult.new()
	drain.result.decode_room_imports = decode_room_imports
	root.add_child(drain)
	if not _texture_preparation_active(drain, still_active):
		drain.queue_free()
		return
	for path: String in manifest:
		if _texture_cache.has(path): continue
		if _reuse_prepared_texture(path, scope): continue
		drain.result.paths.append(path)
		drain.result.variant_paths.append(CelLook.variant_candidate_path(path))
		drain.result.source_first.append(bool(manifest[path]))
	var path_count: int = drain.result.paths.size()
	if path_count > 0:
		# Allocate once on the main thread. Each group element owns one slot;
		# workers never resize the arrays or publish textures/shared cache entries.
		drain.result.source_routes.resize(path_count)
		drain.result.images.resize(path_count)
		drain.result.variant_failures.resize(path_count)
		var worker_limit: int = ROOM_DECODE_WORKERS if decode_room_imports else OS.get_processor_count()
		var worker_count: int = maxi(1, mini(worker_limit, path_count))
		drain.group_id = WorkerThreadPool.add_group_task(_decode_owned_source_image.bind(drain.result), path_count, worker_count, false, "Classify and decode texture sources")
	# Imported Texture2D loads can upload to RenderingDevice on the loader
	# thread (qa-82). Keep the exact import path on the main thread. A single
	# import or upload is atomic; after it uses the slice, every caller waits.
	while not drain.decode_completed():
		await present_frame.call()
		if not is_instance_valid(drain) or not drain.is_inside_tree(): return
		if not _texture_preparation_active(drain, still_active):
			drain.reap_when_complete()
			return
	drain.join()
	# The cover can decode sources while the PackedScene loads. Defer worker
	# results' main-thread imports until the scene dependency loader releases
	# shared resource and rendering locks.
	while publish_ready.is_valid() and not bool(publish_ready.call()) and _texture_preparation_active(drain, still_active):
		await present_frame.call()
	if not _texture_preparation_active(drain, still_active):
		if is_instance_valid(drain): drain.queue_free()
		return
	for failure: String in drain.result.variant_failures:
		if not failure.is_empty(): CelLook.warn_missing(failure)
	var import_jobs: Array[int]
	var source_jobs: Array[int]
	# All admitted imports, uploads, covered UI and audio share the frame's
	# time. Avoid charging wait time or consuming a stale frame after a resume.
	var alive: Callable = _texture_preparation_active.bind(drain, still_active)
	for index: int in range(path_count):
		if drain.result.source_routes[index]: source_jobs.append(index)
		else: import_jobs.append(index)
	import_jobs.append_array(source_jobs)
	for index: int in import_jobs:
		var path: String = drain.result.paths[index]
		if not _texture_preparation_active(drain, still_active): break
		if _texture_cache.has(path): continue
		if _reuse_prepared_texture(path, scope): continue
		var is_upload: bool = drain.result.source_routes[index] and drain.result.images[index] != null
		var estimate: int = SOURCE_UPLOAD_ESTIMATE_USEC if is_upload else COLD_IMPORT_ESTIMATE_USEC
		await wait_for_preparation_slice(present_frame, alive, &"", estimate)
		if not _texture_preparation_active(drain, still_active): break
		if _texture_cache.has(path): continue
		if _reuse_prepared_texture(path, scope): continue
		var started: int = Time.get_ticks_usec()
		var _hitch_span: RefCounted
		var _hitch_step: RefCounted
		if drain.result.source_routes[index]:
			if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_phase("startup:asset_loader:publish_source_texture")
			var image: Image = drain.result.images[index]
			if image != null:
				var _hitch_upload: RefCounted
				var _hitch_texture: RefCounted
				if _hitch_trace_enabled:
					_hitch_upload = _hitch_sink().hitch_load(path)
					_hitch_texture = _hitch_sink().hitch_texture("texture_load", path)
					_hitch_step = _hitch_sink().hitch_phase("preparation:texture:source_upload:" + path)
				_texture_cache[path] = _tag_texture_source(ImageTexture.create_from_image(image), path)
				drain.result.images[index] = null
			else:
				if _hitch_trace_enabled: _hitch_step = _hitch_sink().hitch_phase("preparation:texture:source_fallback:" + path)
				load_texture_source_first(path) if bool(manifest[path]) else load_texture(path)
		else:
			if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_phase("startup:asset_loader:import_texture")
			if _hitch_trace_enabled: _hitch_step = _hitch_sink().hitch_phase("preparation:texture:import:" + path)
			load_texture_source_first(path) if bool(manifest[path]) else load_texture(path)
		_hitch_step = null
		_hitch_span = null
		if scope != null:
			_retain_prepared_texture(scope, path, _texture_cache.get(path) as Texture2D)
			_texture_cache.erase(path)
		count_preparation_work(started)
	await wait_for_preparation_slice(present_frame, alive, &"", 0)
	if is_instance_valid(drain): drain.queue_free()

static func _reuse_prepared_texture(path: String, scope: TexturePreparationScope) -> bool:
	var texture: Texture2D = _prepared_texture(path)
	if texture == null: return false
	if scope == null: _texture_cache[path] = texture
	else: _retain_prepared_texture(scope, path, texture)
	return true

static func new_texture_preparation_scope() -> TexturePreparationScope:
	for key: String in _prepared_textures.keys(): _prepared_texture(key)
	return TexturePreparationScope.new()

# Producers must create private CPU data only: no scene nodes, GPU objects or
# shared-cache mutation. The main-thread caller owns publication after the join.
static func prepare_cpu_value_for(root: Node, producer: Callable, present_frame: Callable, still_active: Callable, cancellation: PreparationCancellation = null, job_name: StringName = &"OwnedCpuPreparationDrain") -> Variant:
	# Graph and paint use distinct root slots. A retry waits for a cancelled
	# producer to exit its current pass without joining it on the main thread.
	if cancellation != null:
		while root.has_node(NodePath(job_name)):
			if preparation_is_stopping(root) or cancellation.is_cancelled() or not bool(still_active.call()): return null
			await present_frame.call()
	if preparation_is_stopping(root) or not bool(still_active.call()) or (cancellation != null and cancellation.is_cancelled()): return null
	var drain := SourceImageDrain.new()
	drain.name = job_name
	drain.process_mode = Node.PROCESS_MODE_ALWAYS
	drain.result = SourceImageResult.new()
	if cancellation != null: drain.result.cancellation = cancellation
	root.add_child(drain)
	drain.task_id = WorkerThreadPool.add_task(_produce_owned_cpu_value.bind(producer, drain.result), false, "Prepare owned CPU asset")
	while true:
		if not bool(still_active.call()) or drain.result.cancellation.is_cancelled():
			drain.reap_when_complete()
			return null
		if WorkerThreadPool.is_task_completed(drain.task_id): break
		await present_frame.call()
		if not is_instance_valid(drain) or not drain.is_inside_tree(): return null
	var _hitch_span: RefCounted
	if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_phase("asset_loader:take_owned_cpu_value")
	drain.join()
	var value: Variant = drain.result.value
	drain.queue_free()
	_hitch_span = null
	return value

static func _produce_owned_cpu_value(producer: Callable, result: SourceImageResult) -> void:
	if not result.cancellation.is_cancelled(): result.value = producer.call()

static func prepare_audio_for(root: Node, paths: PackedStringArray, present_frame: Callable, still_active: Callable, prepare_loop: bool = false) -> void:
	for path: String in paths:
		# Imported streams and warm loop copies can finish synchronously, without
		# entering the owned-worker cancellation checks. Consult request state
		# before either path can publish, even when no frame has been presented.
		if preparation_is_stopping(root) or not bool(still_active.call()): return
		if _audio_cache.has(path) and (not prepare_loop or _looping_audio_cache.has(_audio_cache[path])): continue
		if _audio_cache.has(path):
			if prepare_loop: looping_audio_copy(_audio_cache[path] as AudioStream)
			continue
		# Imported resources remain on the main thread. Only the same raw-file
		# route used by load_audio_stream creates privately owned worker data.
		if not _should_prefer_source_file(path, AUDIO_EXTENSIONS) and ResourceLoader.exists(path):
			var imported: AudioStream = load_audio_stream(path)
			if prepare_loop: looping_audio_copy(imported)
			continue
		var result: Variant = await prepare_cpu_value_for(root, _prepare_owned_audio.bind(path, prepare_loop), present_frame, still_active)
		if not bool(still_active.call()) or not result is Dictionary: return
		var stream: AudioStream = result.get("stream") as AudioStream
		if stream != null and not _audio_cache.has(path): _audio_cache[path] = stream
		if prepare_loop and stream != null and _audio_cache.get(path) == stream:
			_looping_audio_cache[stream] = result.get("looped")

static func _prepare_owned_audio(path: String, prepare_loop: bool) -> Dictionary:
	var stream: AudioStream = _load_audio_stream_from_file(path)
	return {"stream": stream, "looped": _new_looping_audio_copy(stream) if prepare_loop and stream != null else null}

static func looping_audio_copy(resource: AudioStream) -> AudioStream:
	if resource == null: return null
	if not _looping_audio_cache.has(resource): _looping_audio_cache[resource] = _new_looping_audio_copy(resource)
	return _looping_audio_cache[resource] as AudioStream

static func _new_looping_audio_copy(resource: AudioStream) -> AudioStream:
	var looped: AudioStream = resource.duplicate() as AudioStream
	if looped is AudioStreamWAV:
		var wav: AudioStreamWAV = looped as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = maxi(1, int(round(wav.get_length() * float(wav.mix_rate))))
	return looped

static func _decode_owned_source_image(index: int, result: SourceImageResult) -> void:
	if result.cancellation.is_cancelled(): return
	var path: String = result.paths[index]
	var variant: String = result.variant_paths[index]
	var source_exists: bool = FileAccess.file_exists(path)
	var variant_exists: bool = not variant.is_empty() and FileAccess.file_exists(variant)
	if variant_exists:
		result.source_routes[index] = true
		result.images[index] = _decode_image_file(variant, "png")
		if result.images[index] != null: return
		result.variant_failures[index] = path
	elif not variant.is_empty():
		result.variant_failures[index] = path.trim_prefix("res://")
	if source_exists and (variant_exists or result.source_first[index]
		or _should_prefer_source_file(path, TEXTURE_EXTENSIONS) or not ResourceLoader.exists(path)):
		result.source_routes[index] = true
		result.images[index] = _decode_image_file(path, path.get_extension().to_lower())
	elif result.decode_room_imports:
		var image: Image = RoomImportImage.decode(path)
		if image != null:
			result.images[index] = image
			result.source_routes[index] = true

## The room manifest schedules this one asset separately. Ordinary texture
## lookup, worker decoding and publication keep their original hot paths.
static func _bonfire_jobs(root: Node) -> BonfireJobs:
	var jobs: BonfireJobs = root.get_node_or_null(NodePath(BONFIRE_LOAD)) as BonfireJobs
	if jobs == null:
		jobs = BonfireJobs.new()
		jobs.name = BONFIRE_LOAD
		jobs.process_mode = Node.PROCESS_MODE_ALWAYS
		jobs.decode_source = _decode_bonfire_source
		jobs.source_file = _bonfire_source_file
		jobs.ready_to_publish = _bonfire_publication_ready
		jobs.publish = _publish_bonfire_result
		jobs.reuse = _reuse_bonfire_texture
		jobs.suspended = root.get_meta(&"bonfire_suspended", false)
		root.add_child(jobs)
	return jobs

static func subscribe_bonfire_texture(root: Node, alive: Callable, existing_only: bool = false, checkpoint: bool = false) -> int:
	if has_cached_texture(BonfirePayload.PATH) or not preparation_is_active(root, alive): return 0
	if existing_only and not root.has_node(NodePath(BONFIRE_LOAD)): return 0
	return _bonfire_jobs(root).subscribe(CelLook.variant_candidate_path(BonfirePayload.PATH),
		preparation_is_active.bind(root, alive), existing_only, checkpoint)

static func finish_bonfire_texture_for(root: Node, present: Callable, alive: Callable, request: int) -> void:
	# The subscriber can be invalidated while drawing is suspended. The
	# job also checks its guards independently of this coroutine.
	while not has_cached_texture(BonfirePayload.PATH) and preparation_is_active(root, alive):
		var jobs: BonfireJobs = _bonfire_jobs(root)
		if jobs.worker_error != OK: break
		if request == 0 or not jobs.has_request(request):
			request = subscribe_bonfire_texture(root, alive)
			if jobs.worker_error != OK: break
		await present.call()
	if is_instance_valid(root) and root.has_node(NodePath(BONFIRE_LOAD)):
		_bonfire_jobs(root).unsubscribe(request)

static func suspend_bonfire_preparation(root: Node, suspended: bool) -> void:
	root.set_meta(&"bonfire_suspended", suspended)
	if root.has_node(NodePath(BONFIRE_LOAD)): _bonfire_jobs(root).suspended = suspended

static func bonfire_payload(texture: Texture2D) -> BonfirePayload:
	if texture == null or not texture.has_meta(BonfirePayload.META): return null
	return texture.get_meta(BonfirePayload.META)

static func load_bonfire_texture(root: Node) -> Texture2D:
	if preparation_is_stopping(root): return load_texture(BonfirePayload.PATH)
	var variant: String = CelLook.variant_candidate_path(BonfirePayload.PATH)
	var jobs: BonfireJobs = _bonfire_jobs(root)
	var fresh: BonfireJobs.SourceRevision = jobs.resolve_revision(variant)
	if has_cached_texture(BonfirePayload.PATH):
		var cached: Texture2D = load_texture(BonfirePayload.PATH)
		if BonfireJobs.texture_matches(cached, variant, fresh): return cached
		_texture_cache.erase(BonfirePayload.PATH)
	var texture: Texture2D = jobs.load_for_board(variant, fresh)
	_reuse_bonfire_texture(texture)
	return texture

static func _reuse_bonfire_texture(texture: Texture2D) -> void:
	_texture_cache[BonfirePayload.PATH] = texture

static func _bonfire_publication_ready() -> bool:
	return not preparation_slice_full(&"", SOURCE_UPLOAD_ESTIMATE_USEC)

static func _publish_bonfire_result(image: Image, payload: BonfirePayload, board: bool,
		variant: String, token: BonfireJobs.SourceRevision) -> Texture2D:
	var started: int = Time.get_ticks_usec()
	var texture: Texture2D = _bonfire_fallback(variant, token) if image == null else _publish_bonfire_texture(image, payload)
	if texture != null: BonfireJobs.remember_source(texture, variant, token)
	if not board: count_preparation_work(started)
	return texture

static func _bonfire_fallback(variant: String, token: BonfireJobs.SourceRevision) -> Texture2D:
	var path: String = BonfirePayload.PATH
	var texture: Texture2D = load_texture(path)
	if BonfireJobs.texture_matches(texture, variant, token): return texture
	# The engine can still own the old imported resource through a live
	# board reference. Load the new import without refreshing that object.
	texture = ResourceLoader.load(path, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	_reuse_bonfire_texture(_tag_texture_source(texture, path))
	return texture

static var _bonfire_import_lock := Mutex.new()
static var _bonfire_import_path: String

static func _bonfire_source_file(variant: String) -> String:
	if not variant.is_empty() and FileAccess.file_exists(variant): return variant
	var path: String = BonfirePayload.PATH
	# A known single-target import supplies the same existence check that
	# source-first loading uses. Its sidecar is read on the initial lookup.
	_bonfire_import_lock.lock()
	var imported: String = _bonfire_import_path
	var has_import: bool = not imported.is_empty() and FileAccess.file_exists(imported)
	if not has_import:
		imported = RoomImportImage.file_path(path)
		_bonfire_import_path = imported
		has_import = not imported.is_empty() and FileAccess.file_exists(imported)
	_bonfire_import_lock.unlock()
	if has_import: return imported
	if FileAccess.file_exists(path) and (
		_should_prefer_source_file(path, TEXTURE_EXTENSIONS) or not ResourceLoader.exists(path)
	):
		return path
	return imported

static func _decode_bonfire_source(variant: String, expected: BonfireJobs.SourceRevision = null) -> Dictionary:
	# The preparer resolves and snapshots the source before claiming it.
	# Keep the variant fallback and ResourceLoader precedence for declined input.
	var token: BonfireJobs.SourceRevision = expected
	if token == null: token = BonfireJobs.SourceRevision.read(_bonfire_source_file(variant))
	var file: String = token.file
	var decoded: Dictionary = BonfirePayload.decode(file, true)
	if decoded.is_empty() and not variant.is_empty() and file == variant:
		decoded = BonfirePayload.decode(BonfirePayload.PATH, true)
	return decoded

static func _publish_bonfire_texture(image: Image, payload: BonfirePayload) -> Texture2D:
	var texture: Texture2D = _tag_texture_source(ImageTexture.create_from_image(image), BonfirePayload.PATH)
	texture.set_meta(BonfirePayload.META, payload)
	_texture_cache[BonfirePayload.PATH] = texture
	return texture

static func add_texture_constants(manifest: Dictionary, script: Script) -> void:
	# Constants are the owning loader's asset manifest. Do not walk preloaded
	# scripts: that would eagerly retain unrelated content and whole enemy rigs.
	_add_texture_paths(manifest, script.get_script_constant_map())

static func release_cached_texture_families(prefixes: PackedStringArray) -> void:
	for path: String in _texture_cache.keys():
		for prefix: String in prefixes:
			if not path.begins_with(prefix): continue
			_texture_cache.erase(path)
			break
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null: return
	var jobs: BonfireJobs = tree.root.get_node_or_null(NodePath(BONFIRE_LOAD)) as BonfireJobs
	if jobs == null: return
	for prefix: String in prefixes:
		if BonfirePayload.PATH.begins_with(prefix):
			jobs.evict()
			break

static func has_cached_texture(path: String) -> bool:
	return _texture_cache.has(path) or _prepared_texture(path) != null

static func _add_texture_paths(manifest: Dictionary, value: Variant) -> void:
	if value is String:
		var path: String = value
		if path.begins_with("res://") and TEXTURE_EXTENSIONS.has(path.get_extension().to_lower()) and not manifest.has(path):
			manifest[path] = false
	elif value is Dictionary:
		for entry: Variant in value.values(): _add_texture_paths(manifest, entry)
	elif value is Array or value is PackedStringArray:
		for entry: Variant in value: _add_texture_paths(manifest, entry)

static func load_texture(path: String) -> Texture2D:
	var _hitch_span: RefCounted
	if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_load(path)
	if path.is_empty():
		return null
	if _texture_cache.has(path):
		return _tag_texture_source(_texture_cache.get(path, null) as Texture2D, path)
	var prepared: Texture2D = _prepared_texture(path)
	if prepared != null: return prepared
	var _hitch_texture: RefCounted
	if _hitch_trace_enabled: _hitch_texture = _hitch_sink().hitch_texture("texture_load", path)
	if (CelLook.mode != "off" and not CelLook.variant_path(path).is_empty()) or _should_prefer_source_file(path, TEXTURE_EXTENSIONS):
		var source_texture: Texture2D = _load_texture_from_file(path)
		if source_texture != null:
			_tag_texture_source(source_texture, path)
			_texture_cache[path] = source_texture
			return source_texture
	if ResourceLoader.exists(path):
		var loaded: Resource = (_hitch_sink().hitch_resource_load(path) if _hitch_trace_enabled else load(path))
		if loaded is Texture2D:
			var loaded_texture: Texture2D = _tag_texture_source(loaded as Texture2D, path)
			_texture_cache[path] = loaded_texture
			return loaded_texture
	var texture: Texture2D = _load_texture_from_file(path)
	if texture == null and _hitch_texture != null: _hitch_texture.discard()
	_tag_texture_source(texture, path)
	_texture_cache[path] = texture
	return texture

static func load_texture_source_first(path: String) -> Texture2D:
	var _hitch_span: RefCounted
	if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_load(path)
	# Source-first loading keeps direct repository launches working after a pull,
	# before Godot has rebuilt newly added entries under .godot/imported. Exported
	# builds fall back to ResourceLoader when the raw source is not packaged.
	if path.is_empty():
		return null
	if _texture_cache.has(path):
		return _tag_texture_source(_texture_cache.get(path, null) as Texture2D, path)
	var prepared: Texture2D = _prepared_texture(path)
	if prepared != null: return prepared
	var _hitch_texture: RefCounted
	if _hitch_trace_enabled: _hitch_texture = _hitch_sink().hitch_texture("texture_load", path)
	var source_texture: Texture2D = _load_texture_from_file(path)
	if source_texture != null:
		_tag_texture_source(source_texture, path)
		_texture_cache[path] = source_texture
		return source_texture
	if _hitch_texture != null: _hitch_texture.discard()
	return load_texture(path)

static func _tag_texture_source(texture: Texture2D, path: String) -> Texture2D:
	# ImageTexture instances created from source files do not retain a resource_path.
	# Keep the logical asset identity on every load path so generated caches use the
	# same key in editor, headless, and exported builds.
	if texture != null and not path.is_empty():
		texture.set_meta("asset_source_path", path)
	return texture

static func load_audio_stream(path: String, loop: bool = false) -> AudioStream:
	if path.is_empty():
		return null
	if _audio_cache.has(path):
		return _configure_audio_loop(_audio_cache.get(path, null) as AudioStream, loop)
	if _should_prefer_source_file(path, AUDIO_EXTENSIONS):
		var source_stream: AudioStream = _load_audio_stream_from_file(path)
		if source_stream != null:
			_audio_cache[path] = source_stream
			return _configure_audio_loop(source_stream, loop)
	if ResourceLoader.exists(path):
		var loaded: Resource = load(path)
		if loaded is AudioStream:
			_audio_cache[path] = loaded
			return _configure_audio_loop(loaded as AudioStream, loop)
	var stream: AudioStream = _load_audio_stream_from_file(path)
	_audio_cache[path] = stream
	return _configure_audio_loop(stream, loop)

static func _load_texture_from_file(path: String) -> Texture2D:
	var image: Image = _load_source_image(path)
	return ImageTexture.create_from_image(image) if image != null else null

static var _original_texture_cache: Dictionary = {}

static func load_original_texture(path: String, source_first: bool = false) -> Texture2D:
	var _hitch_span: RefCounted
	if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_load(path)
	# Off keeps exactly the existing import/source policy and cache identities.
	if CelLook.mode == "off":
		return load_texture_source_first(path) if source_first else load_texture(path)
	if path.is_empty(): return null
	var key: String = path + ("|source" if source_first else "|import")
	if _original_texture_cache.has(key): return _original_texture_cache[key]
	var _hitch_texture: RefCounted
	if _hitch_trace_enabled: _hitch_texture = _hitch_sink().hitch_texture("texture_load", path)
	var texture: Texture2D
	if source_first or _should_prefer_source_file(path, TEXTURE_EXTENSIONS):
		var source: Image = _load_source_image(path, false)
		if source != null: texture = ImageTexture.create_from_image(source)
	if texture == null and ResourceLoader.exists(path): texture = (_hitch_sink().hitch_resource_load(path) if _hitch_trace_enabled else load(path)) as Texture2D
	if texture == null:
		var source: Image = _load_source_image(path, false)
		if source != null: texture = ImageTexture.create_from_image(source)
	if texture == null and _hitch_texture != null: _hitch_texture.discard()
	_original_texture_cache[key] = _tag_texture_source(texture, path)
	return texture

static func _load_source_image(path: String, allow_cel: bool = true) -> Image:
	if allow_cel and CelLook.mode != "off":
		var variant: String = CelLook.variant_path(path)
		if not variant.is_empty():
			var cel: Image = _decode_image_file(variant, "png")
			if cel != null: return cel
			CelLook.warn_missing(path)
	if not FileAccess.file_exists(path):
		return null
	return _decode_image_file(path, path.get_extension().to_lower())

static func _decode_image_file(path: String, extension: String) -> Image:
	var image := Image.new()
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var error: Error
	match extension:
		"png":
			error = image.load_png_from_buffer(bytes)
		"jpg":
			error = image.load_jpg_from_buffer(bytes)
		"webp":
			error = image.load_webp_from_buffer(bytes)
		"svg":
			error = image.load_svg_from_buffer(bytes)
		_:
			error = ERR_FILE_UNRECOGNIZED
	if error != OK or image.is_empty():
		return null
	return image

static func _load_audio_stream_from_file(path: String) -> AudioStream:
	if not FileAccess.file_exists(path):
		return null
	match path.get_extension().to_lower():
		"wav":
			return AudioStreamWAV.load_from_file(path)
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
	return null

static func _configure_audio_loop(stream: AudioStream, loop: bool) -> AudioStream:
	if stream == null or not loop:
		return stream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	return stream

static func _should_prefer_source_file(path: String, extensions: PackedStringArray) -> bool:
	if not OS.has_feature("editor"):
		return false
	if not extensions.has(path.get_extension().to_lower()):
		return false
	return not _has_imported_resource(path)

static func _has_imported_resource(path: String) -> bool:
	var import_config := ConfigFile.new()
	if import_config.load("%s.import" % path) != OK:
		return false
	var remap_keys: PackedStringArray = import_config.get_section_keys("remap")
	for key: String in remap_keys:
		if key != "path" and not key.begins_with("path."):
			continue
		var imported_path: String = str(import_config.get_value("remap", key, ""))
		if not imported_path.is_empty() and FileAccess.file_exists(imported_path):
			return true
	return false

static func load_texture_region(path: String, region: Rect2i) -> Texture2D:
	var _hitch_span: RefCounted
	if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_load(path)
	var texture: Texture2D = load_texture(path)
	if texture == null:
		return null
	if region.size.x <= 0 or region.size.y <= 0:
		return texture
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(region.position, region.size)
	return atlas

static func modulate_texture(texture: Texture2D, multiplier: Color) -> Texture2D:
	var _hitch_span: RefCounted
	if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_load(str(texture.get_meta("asset_source_path", texture.resource_path)) if texture != null else "<null>")
	if texture == null:
		return null
	if is_equal_approx(multiplier.r, 1.0) and is_equal_approx(multiplier.g, 1.0) and is_equal_approx(multiplier.b, 1.0) and is_equal_approx(multiplier.a, 1.0):
		return texture
	var image: Image = _texture_to_image(texture)
	if image == null or image.is_empty():
		return texture
	var tinted_image: Image = image.duplicate()
	for y: int in range(tinted_image.get_height()):
		for x: int in range(tinted_image.get_width()):
			var pixel: Color = tinted_image.get_pixel(x, y)
			if pixel.a <= 0.0:
				continue
			tinted_image.set_pixel(x, y, Color(
				clampf(pixel.r * multiplier.r, 0.0, 1.0),
				clampf(pixel.g * multiplier.g, 0.0, 1.0),
				clampf(pixel.b * multiplier.b, 0.0, 1.0),
				clampf(pixel.a * multiplier.a, 0.0, 1.0)
			))
	return ImageTexture.create_from_image(tinted_image)

static func flip_texture_h(texture: Texture2D, scope: TexturePreparationScope = null) -> Texture2D:
	var _hitch_span: RefCounted
	if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_load(str(texture.get_meta("asset_source_path", texture.resource_path)) if texture != null else "<null>")
	if texture == null:
		return null
	var cache_key: String = "%s|flip_h" % _texture_processing_cache_key(texture)
	if _flipped_texture_cache.has(cache_key):
		return _flipped_texture_cache.get(cache_key, null)
	var prepared: Texture2D = _prepared_texture(cache_key)
	if prepared != null:
		if scope != null: _retain_prepared_texture(scope, cache_key, prepared)
		return prepared
	var _hitch_flip: RefCounted
	if _hitch_trace_enabled:
		_hitch_flip = _hitch_sink().hitch_texture("texture_flip", str(texture.get_meta("asset_source_path", texture.resource_path)))
	var image: Image = _texture_to_image(texture)
	if image == null or image.is_empty():
		_flipped_texture_cache[cache_key] = texture
		return texture
	var flipped_image: Image = image.duplicate()
	flipped_image.flip_x()
	var flipped_texture: Texture2D = ImageTexture.create_from_image(flipped_image)
	if scope == null: _flipped_texture_cache[cache_key] = flipped_texture
	else: _retain_prepared_texture(scope, cache_key, flipped_texture)
	return flipped_texture

static func scale_texture_nearest(texture: Texture2D, scale_factor: int) -> Texture2D:
	var _hitch_span: RefCounted
	if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_load(str(texture.get_meta("asset_source_path", texture.resource_path)) if texture != null else "<null>")
	if texture == null or scale_factor <= 1:
		return texture
	var cache_key: String = "%s|scale_nearest|%d" % [_texture_processing_cache_key(texture), scale_factor]
	if _scaled_texture_cache.has(cache_key):
		return _scaled_texture_cache.get(cache_key, null)
	var image: Image = _texture_to_image(texture)
	if image == null or image.is_empty():
		_scaled_texture_cache[cache_key] = texture
		return texture
	var scaled_image: Image = image.duplicate()
	scaled_image.resize(
		maxi(1, image.get_width() * scale_factor),
		maxi(1, image.get_height() * scale_factor),
		Image.INTERPOLATE_NEAREST
	)
	var scaled_texture: Texture2D = ImageTexture.create_from_image(scaled_image)
	_scaled_texture_cache[cache_key] = scaled_texture
	return scaled_texture

static func strip_near_black_outline(texture: Texture2D, options: Dictionary = {}) -> Texture2D:
	var _hitch_span: RefCounted
	if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_load(str(texture.get_meta("asset_source_path", texture.resource_path)) if texture != null else "<null>")
	if texture == null:
		return null
	var alpha_threshold: float = float(options.get("alpha_threshold", 0.08))
	var ring_depth: int = int(options.get("ring_depth", 1))
	var cache_key: String = "%s|strip_outline|%.3f|%d|%.3f|%.3f" % [
		_texture_processing_cache_key(texture),
		alpha_threshold,
		ring_depth,
		float(options.get("max_dark_channel", 0.34)),
		float(options.get("neighbor_min_channel", 0.12))
	]
	if _outline_clean_texture_cache.has(cache_key):
		return _outline_clean_texture_cache.get(cache_key, null)
	var source_image: Image = _texture_to_image(texture)
	if source_image == null or source_image.is_empty():
		_outline_clean_texture_cache[cache_key] = texture
		return texture
	var depth_map: Dictionary = {}
	var frontier: Array[Vector2i]
	for y: int in range(source_image.get_height()):
		for x: int in range(source_image.get_width()):
			var pixel: Color = source_image.get_pixel(x, y)
			if pixel.a <= alpha_threshold:
				continue
			if _pixel_touches_transparent(source_image, x, y, alpha_threshold):
				var point: Vector2i = Vector2i(x, y)
				depth_map[point] = 1
				frontier.append(point)
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()
		var current_depth: int = int(depth_map.get(current, 0))
		if current_depth >= ring_depth + 1:
			continue
		for offset_y: int in range(-1, 2):
			for offset_x: int in range(-1, 2):
				if offset_x == 0 and offset_y == 0:
					continue
				var next_point: Vector2i = current + Vector2i(offset_x, offset_y)
				if next_point.x < 0 or next_point.y < 0 or next_point.x >= source_image.get_width() or next_point.y >= source_image.get_height():
					continue
				if depth_map.has(next_point):
					continue
				var next_pixel: Color = source_image.get_pixel(next_point.x, next_point.y)
				if next_pixel.a <= alpha_threshold:
					continue
				depth_map[next_point] = current_depth + 1
				frontier.append(next_point)
	var cleaned_image: Image = source_image.duplicate()
	var changed_pixels: int = 0
	for point_variant: Variant in depth_map.keys():
		var point: Vector2i = point_variant
		var depth: int = int(depth_map.get(point, 0))
		if depth <= 0 or depth > ring_depth:
			continue
		var neighbor_color: Color = _average_inner_pixel_color(source_image, depth_map, point, alpha_threshold, ring_depth)
		if neighbor_color.a <= 0.0:
			continue
		cleaned_image.set_pixel(point.x, point.y, neighbor_color)
		changed_pixels += 1
	if changed_pixels == 0:
		_outline_clean_texture_cache[cache_key] = texture
		return texture
	var cleaned_texture: Texture2D = ImageTexture.create_from_image(cleaned_image)
	_outline_clean_texture_cache[cache_key] = cleaned_texture
	return cleaned_texture

static func load_texture_by_stem(path_stem: String, extensions: PackedStringArray = TEXTURE_EXTENSIONS) -> Texture2D:
	var _hitch_span: RefCounted
	if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_load(path_stem)
	for ext: String in extensions:
		var full_path: String = "%s.%s" % [path_stem, ext]
		var texture: Texture2D = load_texture(full_path)
		if texture != null:
			return texture
	return null

static func load_terrain_texture(terrain_id: String) -> Texture2D:
	var extensions: PackedStringArray = TEXTURE_EXTENSIONS
	match terrain_id:
		"forest", "mountain", "castle", "ruins", "tower":
			extensions = PNG_FIRST_TEXTURE_EXTENSIONS
	return load_texture_by_stem("res://assets/placeholders/terrain_%s" % terrain_id, extensions)

static func load_presented_terrain_texture(terrain_id: String) -> Texture2D:
	var texture: Texture2D = load_terrain_texture(terrain_id)
	match terrain_id:
		"ruins", "tower":
			return trim_texture_to_used_rect(texture)
	return texture

static func trim_texture_to_used_rect(texture: Texture2D) -> Texture2D:
	var _hitch_span: RefCounted
	if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_load(str(texture.get_meta("asset_source_path", texture.resource_path)) if texture != null else "<null>")
	if texture == null:
		return null
	var image: Image = texture.get_image()
	if image == null or image.is_empty():
		return texture
	var used_rect: Rect2i = image.get_used_rect()
	if used_rect.size.x <= 0 or used_rect.size.y <= 0:
		return texture
	if used_rect.position == Vector2i.ZERO and used_rect.size == image.get_size():
		return texture
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(used_rect.position, used_rect.size)
	return atlas

static func build_castle_control_texture(texture: Texture2D, control_color: Color, options: Dictionary = {}) -> Texture2D:
	var _hitch_span: RefCounted
	if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_load(str(texture.get_meta("asset_source_path", texture.resource_path)) if texture != null else "<null>")
	if texture == null:
		return null
	var saturation_floor: float = float(options.get("saturation_floor", 0.58))
	var value_multiplier: float = float(options.get("value_multiplier", 0.98))
	var blend_min: float = float(options.get("blend_min", 0.72))
	var blend_max: float = float(options.get("blend_max", 0.92))
	var blend_slope: float = float(options.get("blend_slope", 0.40))
	var cache_key: String = _castle_control_texture_cache_key(
		texture,
		control_color,
		saturation_floor,
		value_multiplier,
		blend_min,
		blend_max,
		blend_slope
	)
	if _castle_control_texture_cache.has(cache_key):
		return _castle_control_texture_cache.get(cache_key, null)
	var image: Image = texture.get_image()
	if image == null or image.is_empty():
		_castle_control_texture_cache[cache_key] = texture
		return texture
	var tinted_image: Image = image.duplicate()
	var control_hsv: Vector3 = _color_to_hsv(control_color)
	var changed_pixels: int = 0
	for y: int in range(tinted_image.get_height()):
		for x: int in range(tinted_image.get_width()):
			var pixel: Color = tinted_image.get_pixel(x, y)
			if not _is_castle_control_accent(pixel):
				continue
			var pixel_hsv: Vector3 = _color_to_hsv(pixel)
			var tinted_pixel: Color = Color.from_hsv(
				control_hsv.x,
				clampf(maxf(saturation_floor, pixel_hsv.y * 0.92 + control_hsv.y * 0.18), 0.0, 1.0),
				clampf(pixel_hsv.z * value_multiplier, 0.0, 1.0),
				pixel.a
			)
			var blend_weight: float = clampf(blend_min + (pixel_hsv.y - CASTLE_CONTROL_ACCENT_MIN_SATURATION) * blend_slope, blend_min, blend_max)
			tinted_image.set_pixel(x, y, pixel.lerp(tinted_pixel, blend_weight))
			changed_pixels += 1
	if changed_pixels == 0:
		_castle_control_texture_cache[cache_key] = texture
		return texture
	var tinted_texture: Texture2D = ImageTexture.create_from_image(tinted_image)
	_castle_control_texture_cache[cache_key] = tinted_texture
	return tinted_texture

static func build_sprite_sheet_frames(texture: Texture2D, frame_size: Vector2i, frame_indices: Array = []) -> Array[Texture2D]:
	var _hitch_span: RefCounted
	if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_load(str(texture.get_meta("asset_source_path", texture.resource_path)) if texture != null else "<null>")
	var frames: Array[Texture2D]
	if texture == null or frame_size.x <= 0 or frame_size.y <= 0:
		return frames
	var columns: int = int(texture.get_width() / frame_size.x)
	var rows: int = int(texture.get_height() / frame_size.y)
	if columns <= 0 or rows <= 0:
		return frames
	var total_frames: int = columns * rows
	var ordered_indices: Array = frame_indices if not frame_indices.is_empty() else range(total_frames)
	for index_var: Variant in ordered_indices:
		var frame_index: int = int(index_var)
		if frame_index < 0 or frame_index >= total_frames:
			continue
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(
			Vector2(float((frame_index % columns) * frame_size.x), float(int(frame_index / columns) * frame_size.y)),
			Vector2(float(frame_size.x), float(frame_size.y))
		)
		frames.append(atlas)
	return frames

static func texture_used_rect(texture: Texture2D) -> Rect2i:
	if texture == null:
		return Rect2i()
	# Retained combat-board layers share immutable textures but are separate
	# CanvasItems. Cache alpha bounds by stable texture/atlas identity here so
	# every layer does not read back and scan the same image independently.
	var cache_key: String = _texture_processing_cache_key(texture)
	if _texture_used_rect_cache.has(cache_key):
		var cached_rect: Rect2i = _texture_used_rect_cache.get(cache_key, Rect2i())
		return cached_rect
	var image: Image = _texture_to_image(texture)
	var used_rect := Rect2i()
	if image != null and not image.is_empty():
		used_rect = image.get_used_rect()
	cache_texture_used_rect(texture, used_rect)
	return used_rect

static func cache_texture_used_rect(texture: Texture2D, used_rect: Rect2i) -> void:
	if texture == null:
		return
	var cache_key: String = _texture_processing_cache_key(texture)
	_texture_used_rect_cache[cache_key] = used_rect
	var source: Texture2D = texture
	while source is AtlasTexture:
		source = (source as AtlasTexture).atlas
	if source == null or not source.resource_path.is_empty():
		return
	if not source.has_meta("asset_bounds_lifetime"):
		source.set_meta("asset_bounds_lifetime", TextureBoundsLifetime.new(_texture_used_rect_cache))
	var lifetime: TextureBoundsLifetime = source.get_meta("asset_bounds_lifetime")
	lifetime.keys[cache_key] = true

static func texture_source_image(texture: Texture2D) -> Image:
	var _hitch_span: RefCounted
	if _hitch_trace_enabled: _hitch_span = _hitch_sink().hitch_load(str(texture.get_meta("asset_source_path", texture.resource_path)) if texture != null else "<null>")
	if texture == null:
		return null
	# Runtime gear bakes already own CPU pixels from their single viewport
	# readback. Silhouette consumers must not read the uploaded ImageTexture back.
	if texture.has_meta("gear_rest_image"):
		var gear_image: Variant = texture.get_meta("gear_rest_image")
		if gear_image is Image:
			return gear_image
	return texture.get_image()

static func build_alpha_polygons(
	texture: Texture2D,
	alpha_threshold: float = DEFAULT_ALPHA_POLYGON_THRESHOLD,
	simplify_epsilon: float = DEFAULT_ALPHA_POLYGON_SIMPLIFY_EPSILON,
	minimum_area: float = DEFAULT_ALPHA_POLYGON_MIN_AREA
) -> Array[PackedVector2Array]:
	var polygons: Array[PackedVector2Array]
	if texture == null:
		return polygons
	var cache_key: String = _alpha_polygon_cache_key(texture, alpha_threshold, simplify_epsilon, minimum_area)
	if _alpha_polygon_cache.has(cache_key):
		return TypedArrays.polygons(_alpha_polygon_cache.get(cache_key, []))
	# Generated silhouettes are keyed by instance ID, just like alpha bounds.
	# Keep atlas regions until their source dies, then release every variant.
	var source: Texture2D = texture
	while source is AtlasTexture:
		source = (source as AtlasTexture).atlas
	if source != null and source.resource_path.is_empty():
		if not source.has_meta("asset_polygon_lifetime"):
			source.set_meta("asset_polygon_lifetime", TextureBoundsLifetime.new(_alpha_polygon_cache))
		var lifetime: TextureBoundsLifetime = source.get_meta("asset_polygon_lifetime")
		lifetime.keys[cache_key] = true
	var image: Image = texture_source_image(texture)
	if image == null or image.is_empty():
		_alpha_polygon_cache[cache_key] = polygons
		return polygons
	polygons = build_alpha_polygons_from_image(image, alpha_threshold, simplify_epsilon, minimum_area)
	_alpha_polygon_cache[cache_key] = polygons
	return polygons

static func build_alpha_polygons_from_image(
	image: Image,
	alpha_threshold: float = DEFAULT_ALPHA_POLYGON_THRESHOLD,
	simplify_epsilon: float = DEFAULT_ALPHA_POLYGON_SIMPLIFY_EPSILON,
	minimum_area: float = DEFAULT_ALPHA_POLYGON_MIN_AREA
) -> Array[PackedVector2Array]:
	var polygons: Array[PackedVector2Array]
	if image == null or image.is_empty():
		return polygons
	var bitmap := BitMap.new()
	bitmap.create_from_image_alpha(image, alpha_threshold)
	var opaque_polygons: Array[PackedVector2Array] = bitmap.opaque_to_polygons(
		Rect2i(Vector2i.ZERO, image.get_size()),
		simplify_epsilon
	)
	for polygon: PackedVector2Array in opaque_polygons:
		if polygon.size() < 3:
			continue
		if absf(_polygon_signed_area(polygon)) < minimum_area:
			continue
		polygons.append(polygon)
	return polygons

static func _alpha_polygon_cache_key(texture: Texture2D, alpha_threshold: float, simplify_epsilon: float, minimum_area: float) -> String:
	if texture is AtlasTexture:
		var atlas_texture: AtlasTexture = texture
		return "atlas|%s|%s|%s|%.3f|%.3f|%.3f" % [
			_alpha_polygon_cache_key(atlas_texture.atlas, alpha_threshold, simplify_epsilon, minimum_area),
			str(atlas_texture.region.position),
			str(atlas_texture.region.size),
			alpha_threshold,
			simplify_epsilon,
			minimum_area
		]
	var resource_path: String = texture.resource_path
	if not resource_path.is_empty():
		return "path|%s|%d|%d|%.3f|%.3f|%.3f" % [
			resource_path,
			texture.get_width(),
			texture.get_height(),
			alpha_threshold,
			simplify_epsilon,
			minimum_area
		]
	return "instance|%d|%d|%d|%.3f|%.3f|%.3f" % [
		texture.get_instance_id(),
		texture.get_width(),
		texture.get_height(),
		alpha_threshold,
		simplify_epsilon,
		minimum_area
	]

static func _polygon_signed_area(points: PackedVector2Array) -> float:
	var area: float = 0.0
	if points.size() < 3:
		return area
	for idx: int in range(points.size()):
		var current: Vector2 = points[idx]
		var next: Vector2 = points[(idx + 1) % points.size()]
		area += current.x * next.y - next.x * current.y
	return area * 0.5

static func load_combat_marker_texture() -> Texture2D:
	return load_texture_by_stem("res://assets/art/icons/melee", PNG_FIRST_TEXTURE_EXTENSIONS)

static func load_font(path: String) -> FontFile:
	if path.is_empty():
		return null
	if _font_cache.has(path):
		return _font_cache.get(path, null)
	if ResourceLoader.exists(path):
		var loaded: Resource = load(path)
		if loaded is FontFile:
			_font_cache[path] = loaded
			return loaded
	if not FileAccess.file_exists(path):
		_font_cache[path] = null
		return null
	var font := FontFile.new()
	var err: Error = font.load_dynamic_font(path)
	if err != OK:
		_font_cache[path] = null
		return null
	_font_cache[path] = font
	return font

static func _castle_control_texture_cache_key(
	texture: Texture2D,
	control_color: Color,
	saturation_floor: float,
	value_multiplier: float,
	blend_min: float,
	blend_max: float,
	blend_slope: float
) -> String:
	var texture_id: String = texture.resource_path
	if texture_id.is_empty():
		texture_id = "instance|%d" % texture.get_instance_id()
	return "%s|%.3f|%.3f|%.3f|%.3f|%.3f|%.3f|%.3f|%.3f|%d|%d" % [
		texture_id,
		control_color.r,
		control_color.g,
		control_color.b,
		saturation_floor,
		value_multiplier,
		blend_min,
		blend_max,
		blend_slope,
		texture.get_width(),
		texture.get_height()
	]

static func _is_castle_control_accent(pixel: Color) -> bool:
	if pixel.a < 0.12:
		return false
	var hsv: Vector3 = _color_to_hsv(pixel)
	var hue: float = hsv.x
	if hue > CASTLE_CONTROL_ACCENT_HUE_MAX and hue < CASTLE_CONTROL_ACCENT_HUE_WRAP_MIN:
		return false
	if hsv.y < CASTLE_CONTROL_ACCENT_MIN_SATURATION or hsv.z < CASTLE_CONTROL_ACCENT_MIN_VALUE:
		return false
	if pixel.r - maxf(pixel.g, pixel.b) < CASTLE_CONTROL_ACCENT_MIN_RED_DOMINANCE:
		return false
	return true

static func _color_to_hsv(color: Color) -> Vector3:
	var max_channel: float = maxf(color.r, maxf(color.g, color.b))
	var min_channel: float = minf(color.r, minf(color.g, color.b))
	var chroma: float = max_channel - min_channel
	var hue: float = 0.0
	if chroma > 0.00001:
		if is_equal_approx(max_channel, color.r):
			hue = fmod((color.g - color.b) / chroma, 6.0) / 6.0
		elif is_equal_approx(max_channel, color.g):
			hue = (((color.b - color.r) / chroma) + 2.0) / 6.0
		else:
			hue = (((color.r - color.g) / chroma) + 4.0) / 6.0
		if hue < 0.0:
			hue += 1.0
	var saturation: float = 0.0 if max_channel <= 0.00001 else chroma / max_channel
	return Vector3(hue, saturation, max_channel)

static func _texture_processing_cache_key(texture: Texture2D) -> String:
	if texture is AtlasTexture:
		var atlas_texture: AtlasTexture = texture
		if atlas_texture.atlas == null:
			return "atlas|null"
		return "atlas|%s|%s|%s" % [
			_texture_processing_cache_key(atlas_texture.atlas),
			str(atlas_texture.region.position),
			str(atlas_texture.region.size)
		]
	var resource_path: String = texture.resource_path
	if not resource_path.is_empty():
		return "path|%s|%d|%d" % [
			resource_path,
			texture.get_width(),
			texture.get_height()
		]
	return "instance|%d|%d|%d" % [
		texture.get_instance_id(),
		texture.get_width(),
		texture.get_height()
	]

static func _texture_to_image(texture: Texture2D) -> Image:
	if texture == null:
		return null
	if texture is AtlasTexture:
		var atlas_texture: AtlasTexture = texture
		if atlas_texture.atlas == null:
			return null
		var atlas_image: Image = _texture_to_image(atlas_texture.atlas)
		if atlas_image == null or atlas_image.is_empty():
			return null
		var region := Rect2i(
			Vector2i(int(atlas_texture.region.position.x), int(atlas_texture.region.position.y)),
			Vector2i(int(atlas_texture.region.size.x), int(atlas_texture.region.size.y))
		)
		if region.size.x <= 0 or region.size.y <= 0:
			return atlas_image
		return atlas_image.get_region(region)
	return texture_source_image(texture)

static func _pixel_touches_transparent(image: Image, x: int, y: int, alpha_threshold: float) -> bool:
	for offset_y: int in range(-1, 2):
		for offset_x: int in range(-1, 2):
			if offset_x == 0 and offset_y == 0:
				continue
			var sample_x: int = x + offset_x
			var sample_y: int = y + offset_y
			if sample_x < 0 or sample_y < 0 or sample_x >= image.get_width() or sample_y >= image.get_height():
				return true
			if image.get_pixel(sample_x, sample_y).a <= alpha_threshold:
				return true
	return false

static func _average_inner_pixel_color(image: Image, depth_map: Dictionary, center: Vector2i, alpha_threshold: float, ring_depth: int) -> Color:
	var neighbor_rgb: Vector3 = Vector3.ZERO
	var neighbor_alpha_total: float = 0.0
	var neighbor_count: int = 0
	var current_depth: int = int(depth_map.get(center, 0))
	for offset_y: int in range(-1, 2):
		for offset_x: int in range(-1, 2):
			if offset_x == 0 and offset_y == 0:
				continue
			var sample_x: int = center.x + offset_x
			var sample_y: int = center.y + offset_y
			if sample_x < 0 or sample_y < 0 or sample_x >= image.get_width() or sample_y >= image.get_height():
				continue
			var sample_point: Vector2i = Vector2i(sample_x, sample_y)
			var sample_depth: int = int(depth_map.get(sample_point, 0))
			if sample_depth > 0 and sample_depth <= ring_depth:
				continue
			var neighbor: Color = image.get_pixel(sample_x, sample_y)
			if neighbor.a <= alpha_threshold:
				continue
			neighbor_rgb += Vector3(neighbor.r, neighbor.g, neighbor.b)
			neighbor_alpha_total += neighbor.a
			neighbor_count += 1
	if neighbor_count == 0:
		for offset_y: int in range(-1, 2):
			for offset_x: int in range(-1, 2):
				if offset_x == 0 and offset_y == 0:
					continue
				var sample_x: int = center.x + offset_x
				var sample_y: int = center.y + offset_y
				if sample_x < 0 or sample_y < 0 or sample_x >= image.get_width() or sample_y >= image.get_height():
					continue
				var sample_point: Vector2i = Vector2i(sample_x, sample_y)
				if int(depth_map.get(sample_point, 0)) <= current_depth:
					continue
				var neighbor: Color = image.get_pixel(sample_x, sample_y)
				if neighbor.a <= alpha_threshold:
					continue
				neighbor_rgb += Vector3(neighbor.r, neighbor.g, neighbor.b)
				neighbor_alpha_total += neighbor.a
				neighbor_count += 1
	if neighbor_count == 0:
		return Color(0.0, 0.0, 0.0, 0.0)
	return Color(
		neighbor_rgb.x / float(neighbor_count),
		neighbor_rgb.y / float(neighbor_count),
		neighbor_rgb.z / float(neighbor_count),
		neighbor_alpha_total / float(neighbor_count)
	)

# Resolve only on the enabled path; no telemetry preload dependency.
static func _hitch_sink() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("PerformanceTelemetry")
