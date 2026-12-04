extends Node
## One cache entry owns preparation. A published texture owns its remaining
## pack work, even when the cache drops its reference to that texture.

const Payload = preload("res://scripts/bonfire_texture_payload.gd")
const SOURCE_REVISION := &"_bonfire_source_revision"
const SOURCE_VARIANT := &"_bonfire_source_variant"
enum BoardClaim { DECODE, TAKE }

class SourceRevision extends RefCounted:
	var file: String
	var modified: int
	var length: int = -1

	static func read(path: String) -> SourceRevision:
		var token := SourceRevision.new()
		token.file = path
		if not path.is_empty():
			token.modified = FileAccess.get_modified_time(path)
			token.length = FileAccess.get_size(path)
		return token

	func same_file(other: SourceRevision) -> bool:
		return file == other.file and modified == other.modified and length == other.length

static func remember_source(texture: Texture2D, variant: String, token: SourceRevision) -> void:
	texture.set_meta(SOURCE_VARIANT, variant)
	texture.set_meta(SOURCE_REVISION, token)

# Known limit (perf-176b review, accepted): revisions assume the art files stay put for a session.
# Replacing them on disk mid-session (import remap, unreadable cel variant, a held untagged import,
# a swap between validation and claim) can keep the old sheet. Shipped packs never change at runtime.
static func texture_matches(texture: Texture2D, variant: String, fresh: SourceRevision) -> bool:
	if texture == null or not texture.has_meta(SOURCE_REVISION): return true
	var token: SourceRevision = texture.get_meta(SOURCE_REVISION)
	return texture.get_meta(SOURCE_VARIANT) == variant and token.same_file(fresh)

class Entry extends RefCounted:
	var variant: String
	var checkpoint: bool
	var requesters: Dictionary = {}
	var texture: Texture2D
	var token: SourceRevision
	var scheduled: bool
	var file: String
	var lock := Mutex.new()
	var decoded := Semaphore.new()
	var started: bool
	var decode_finished: bool
	var waiting_for_decode: bool
	var board_revision: SourceRevision
	var finished: bool
	var abandoned: bool
	var orphaned_frame: int = -1
	var blocks_only: bool
	var restoring: bool
	var image: Image
	var record: Payload

	func claim_decode(revision: SourceRevision = null) -> bool:
		lock.lock()
		var claimed: bool = not started and not abandoned
		if claimed:
			started = true
			if revision != null: token = revision
		lock.unlock()
		return claimed

	func claim_for_board() -> BoardClaim:
		lock.lock()
		var claim := BoardClaim.TAKE
		if not started:
			started = true
			claim = BoardClaim.DECODE

		lock.unlock()
		return claim

	func abandon() -> void:
		lock.lock()
		abandoned = true
		image = null
		record = null
		lock.unlock()

	func finish_decode(value: Dictionary, selected: SourceRevision = null, resolve: Callable = Callable()) -> void:
		var pixels: Image = value.get("image")
		var revision: SourceRevision = selected if selected != null else token
		lock.lock()
		if not abandoned:
			image = pixels
			token = revision
			if revision != null: file = value.get("file", revision.file)
		decode_finished = true
		var wake_board: bool = waiting_for_decode
		if wake_board: board_revision = SourceRevision.read(resolve.call(variant))
		lock.unlock()
		if wake_board: decoded.post()

	func matches(look: String, fresh: SourceRevision) -> bool:
		lock.lock()
		var revision: SourceRevision = token
		lock.unlock()
		return look == variant and (revision == null or revision.same_file(fresh))

	func finish_pack(value: Payload) -> void:
		lock.lock()
		if not abandoned: record = value
		if blocks_only: image = null
		finished = true
		lock.unlock()

	func board_input() -> Dictionary:
		lock.lock()
		var waited: bool = not decode_finished
		if waited:
			waiting_for_decode = true
			lock.unlock()
			_wait_for_matching_decode()
			lock.lock()
		var value: Dictionary = {"image": image, "record": record, "revision_after_wait": board_revision if waited else null}
		lock.unlock()
		return value

	func _wait_for_matching_decode() -> void:
		# Imported reads and overlapped checkpoint work hand the board
		# their pixels before hashing or packing.
		decoded.wait()

	func completed() -> bool:
		lock.lock()
		var ready: bool = finished
		lock.unlock()
		return ready

	func release_pixels() -> void:
		lock.lock()
		image = null
		lock.unlock()

	func retain_blocks_only(value: bool) -> void:
		lock.lock()
		blocks_only = value
		if blocks_only and finished: image = null
		lock.unlock()

	func is_abandoned() -> bool:
		lock.lock()
		var cancelled: bool = abandoned
		lock.unlock()
		return cancelled

	func begin_restore() -> void:
		lock.lock()
		finished = false
		started = false
		decode_finished = false
		waiting_for_decode = false
		board_revision = null
		restoring = true
		lock.unlock()

	func record_for_restore() -> Payload:
		lock.lock()
		var value: Payload = record
		lock.unlock()
		return value

	func finish_restore(value: Image, resolve: Callable) -> void:
		lock.lock()
		if not abandoned and not blocks_only: image = value
		decode_finished = true
		var wake_board: bool = waiting_for_decode
		if wake_board: board_revision = SourceRevision.read(resolve.call(variant))
		finished = true
		lock.unlock()
		if wake_board: decoded.post()

# A single CPU worker for this asset drains superseded work in order. Its
# completed values can be consumed without joining a thread in a frame.
class CpuWorker extends RefCounted:
	# A direct board consumer can await this decoder. Give it foreground
	# priority so a matching decode does not fall behind release's main thread.
	const THREAD_PRIORITY := Thread.PRIORITY_HIGH

	var thread := Thread.new()
	var lock := Mutex.new()
	var wake := Semaphore.new()
	var tasks: Array[Callable]
	var stopping: bool

	var start_thread: Callable = _start_thread

	func _start_thread(priority: Thread.Priority) -> Error:
		return thread.start(_run, priority)

	func ensure_started(priority: Thread.Priority = THREAD_PRIORITY) -> Error:
		if thread.is_started(): return OK
		return start_thread.call(priority)

	func enqueue(task: Callable, priority: Thread.Priority = THREAD_PRIORITY) -> Error:
		lock.lock()
		if stopping:
			lock.unlock()
			return ERR_UNAVAILABLE
		tasks.append(task)
		var error: Error = ensure_started(priority)
		if error != OK: tasks.pop_back()
		lock.unlock()
		if error == OK: wake.post()
		return error

	func _run() -> void:
		while true:
			wake.wait()
			lock.lock()
			if stopping:
				lock.unlock()
				return
			var task: Callable = tasks.pop_front()
			lock.unlock()
			task.call()

	func stop() -> void:
		lock.lock()
		stopping = true
		tasks.clear()
		lock.unlock()
		wake.post()

	func join() -> void:
		if thread.is_started(): thread.wait_to_finish()

var decode_source: Callable
var source_file: Callable
var publish: Callable
var reuse: Callable
var ready_to_publish: Callable
var current: Entry
var packing: Array[Entry]
var suspended: bool:
	set(value):
		suspended = value
		if current != null: _update_hold(current)
var stopping: bool
var worker_error: Error = OK
var _next_request: int
var _worker := CpuWorker.new()

func subscribe(variant: String, alive: Callable, existing_only: bool, checkpoint: bool) -> int:
	if not bool(alive.call()) or stopping or worker_error != OK: return 0
	if current != null or not packing.is_empty():
		var fresh: SourceRevision = resolve_revision(variant)
		var pending: Entry = _pending_pack(variant, fresh)
		if pending != null:
			evict()
			reuse.call(pending.texture)
			return 0
		_match_current(variant, fresh)
	if current == null:
		if existing_only: return 0
		current = _make_entry(variant)
		current.checkpoint = checkpoint
		current.retain_blocks_only(_publication_held())
		_start_preparation()
		if current == null: return 0
	_next_request += 1
	current.requesters[_next_request] = alive
	set_process(true)
	return _next_request

func _start_preparation() -> void:
	# On a superseding revision, wait for the old published pack to release
	# its full image. A board request can still take the foreground path.
	if current.scheduled or not packing.is_empty(): return
	current.scheduled = true
	var priority: Thread.Priority = Thread.PRIORITY_NORMAL if current.checkpoint else CpuWorker.THREAD_PRIORITY
	worker_error = _worker.enqueue(_prepare.bind(current, decode_source, source_file), priority)
	if worker_error != OK: evict()

func resolve_revision(variant: String) -> SourceRevision:
	return SourceRevision.read(source_file.call(variant))

func _pending_pack(variant: String, fresh: SourceRevision) -> Entry:
	for entry: Entry in packing:
		if entry.matches(variant, fresh): return entry
	return null

func has_request(request: int) -> bool:
	return current != null and current.requesters.has(request)

func unsubscribe(request: int) -> void:
	if current != null: current.requesters.erase(request)

func evict() -> void:
	if current == null: return
	current.abandon()
	current = null

func _match_current(variant: String, fresh: SourceRevision) -> void:
	if current != null and not current.matches(variant, fresh): evict()

func _has_requesters(entry: Entry) -> bool:
	for request: int in entry.requesters.keys():
		var alive: Callable = entry.requesters[request]
		if not alive.is_valid() or not bool(alive.call()): entry.requesters.erase(request)
	return not entry.requesters.is_empty()

func _notification(what: int) -> void:
	# This node can outlive the RunScene that received the suspend event.
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED] and is_inside_tree():
		suspended = what == NOTIFICATION_APPLICATION_PAUSED
		get_parent().set_meta(&"bonfire_suspended", suspended)

func _make_entry(variant: String) -> Entry:
	var entry := Entry.new()
	entry.variant = variant
	return entry

func load_for_board(variant: String, fresh: SourceRevision) -> Texture2D:
	if worker_error != OK: return publish.call(null, null, true, variant, fresh)
	var pending: Entry = _pending_pack(variant, fresh)
	if pending != null:
		evict()
		return pending.texture
	_match_current(variant, fresh)
	# A board consumer can take a matching image before the next process
	# tick reaps expired speculative work.
	if current == null: current = _make_entry(variant)
	var entry: Entry = current
	# A development-time replacement between the snapshot and this claim
	# can still make the board wait on obsolete work. Recheck after a wait.
	var claim: BoardClaim = entry.claim_for_board()
	current = null
	entry.retain_blocks_only(false)
	var input: Dictionary
	var direct: bool = claim == BoardClaim.DECODE
	if direct and entry.restoring:
		var packed: Payload = entry.record_for_restore()
		input = {"image": packed.restore_image(), "record": packed}
	elif direct:
		worker_error = _worker.ensure_started()
		if worker_error != OK: return publish.call(null, null, true, variant, fresh)
		# A board request for a superseding revision may decode immediately
		# while an older published pack still holds its image, as on release.
		input = decode_source.call(variant, fresh)
		entry.finish_decode(input, fresh)
	else:
		input = entry.board_input()
		var after_wait: SourceRevision = input.revision_after_wait
		if after_wait != null and not entry.matches(variant, after_wait):
			entry.abandon()
			input.clear()
			return load_for_board(variant, after_wait)
		# An in-flight restoration is handed off by the worker. Before it
		# starts, restoring the blocks here costs less than a release load.
		if input.image == null and input.record != null:
			input.image = input.record.restore_image()
	var record: Payload = input.get("record")
	var image: Image = input.get("image")
	if image != null and record == null:
		record = Payload.new()
		record.file = input.get("file", entry.file)
		record._direct_pixels = image
	var texture: Texture2D = publish.call(image, record, true, variant, fresh)
	if image != null and record._direct_pixels != null:
		entry.texture = texture
		if direct: _worker.enqueue.call_deferred(_pack.bind(entry, input))
		packing.append(entry)
		set_process(true)
	return texture

func _publication_held() -> bool:
	var tree := get_tree()
	return suspended or tree.paused or (
		DisplayServer.get_name() != "headless" and tree.root.mode == Window.MODE_MINIMIZED
	)

func _process(_delta: float) -> void:
	if stopping:
		if not _worker.thread.is_alive():
			_worker.join()
			queue_free()
		return
	_attach_completed_packs()
	if current != null: _advance_preparation()
	if current == null and packing.is_empty(): set_process(false)

func _attach_completed_packs() -> void:
	for entry: Entry in packing.duplicate():
		if not entry.completed(): continue
		var texture: Texture2D = entry.texture
		if texture != null and entry.record != null:
			var pending: Payload = texture.get_meta(Payload.META)
			pending._direct_pixels = null
			texture.set_meta(Payload.META, entry.record)
		entry.release_pixels()
		packing.erase(entry)

func _update_hold(entry: Entry) -> bool:
	var held: bool = _publication_held()
	entry.retain_blocks_only(held)
	if not held and entry.completed() and entry.image == null and entry.record != null:
		entry.begin_restore()
		worker_error = _worker.enqueue(_restore.bind(entry, source_file))
		if worker_error != OK: evict()
		return true
	return held

func _advance_preparation() -> void:
	var entry: Entry = current
	if not _has_requesters(entry):
		# A board request later this frame can still adopt the held image;
		# drop it only if nothing claimed it by the next process tick.
		var frame: int = Engine.get_process_frames()
		if entry.orphaned_frame < 0: entry.orphaned_frame = frame
		if frame > entry.orphaned_frame: evict()
		return
	entry.orphaned_frame = -1
	if not entry.scheduled:
		_start_preparation()
		return
	if _update_hold(entry) or not entry.completed(): return
	if not bool(ready_to_publish.call()): return
	var fresh: SourceRevision = resolve_revision(entry.variant)
	if not entry.matches(entry.variant, fresh):
		evict()
		return
	current = null
	publish.call(entry.image, entry.record, false, entry.variant, fresh)
	entry.release_pixels()

func stop() -> void:
	if stopping: return
	stopping = true
	evict()
	_worker.stop()
	set_process(true)

func _exit_tree() -> void:
	stop()
	_worker.join()

static func _prepare(entry: Entry, decode: Callable, resolve: Callable) -> void:
	# Resolve the import and snapshot its metadata before claiming the
	# decoder. The board may still take a job that has not begun decoding.
	var token: SourceRevision = SourceRevision.read(resolve.call(entry.variant))
	if not entry.claim_decode(token): return
	var value: Dictionary = decode.call(entry.variant, entry.token)
	entry.finish_decode(value, null, resolve)
	_pack(entry, value)

static func _pack(entry: Entry, value: Dictionary) -> void:
	var record: Payload
	if not value.is_empty() and not entry.is_abandoned():
		value["revision"] = value["encoded"].digest()
		record = Payload.new()
		record.record(value)
	value.clear()
	entry.finish_pack(record)

static func _restore(entry: Entry, resolve: Callable) -> void:
	if not entry.claim_decode(): return
	var record: Payload = entry.record_for_restore()
	if record != null: entry.finish_restore(record.restore_image(), resolve)
