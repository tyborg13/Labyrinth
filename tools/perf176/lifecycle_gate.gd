extends RefCounted
## Overlay-only controls for holding the verified lifecycle boundaries.

const DEADLINE_USEC := 5_000_000
const POLL_USEC := 100
const UNCACHED_REGION := Rect2i(1984, 1280, 992, 640)
static var decoding := Semaphore.new()
static var packing := Semaphore.new()
static var finished := Semaphore.new()
static var proceed := Semaphore.new()
static var restore_ready := Semaphore.new()
static var restore_proceed := Semaphore.new()
static var revision_snapshots: int
static var decode_started_us: int
static var upload_hash: String
static var peak_sheets: int
static var packs_started: int
static var uploaded_region: Image
static var path: String = OS.get_environment("PERF176_PUBLICATION_CASE")

static func remember_upload(image: Image) -> void:
	if path in ["replacement", "variant-arrives", "expired-request"]: upload_hash = image_hash(image)
	if path not in ["focus", "suspend"]: return
	uploaded_region = image.get_region(UNCACHED_REGION)
	uploaded_region.convert(Image.FORMAT_RGBA8)

static func begin_decode() -> void:
	decode_started_us = Time.get_ticks_usec()
	decoding.post()
	if path == "invalidated": _hold()

static func begin_pack() -> void:
	packs_started += 1
	packing.post()
	if packs_started == 1 and path in ["focus", "after-eviction", "retained-eviction", "pending-adoption", "pending-replacement", "pending-board", "expired-request"]:
		_hold()

static func finish_pack() -> void:
	finished.post()

static func before_restore() -> void:
	if path != "resume-first": return
	restore_ready.post()
	if not wait_for(restore_proceed): push_error("PERF176 restore gate timed out")

static func restoring() -> void:
	if path == "resume-restoring": restore_ready.post()

static func image_hash(image: Image) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(image.get_data())
	return hash.finish().hex_encode()

static var _image_lock := Mutex.new()
static var _live_images: Dictionary = {}

static func record_sheet(entry_id: int, image: Image) -> void:
	_image_lock.lock()
	if image == null:
		_live_images.erase(entry_id)
	else:
		_live_images[entry_id] = image.get_instance_id()
	var distinct: Dictionary
	for id: int in _live_images.values(): distinct[id] = true
	peak_sheets = maxi(peak_sheets, distinct.size())
	_image_lock.unlock()

static func _hold() -> void:
	if not wait_for(proceed): push_error("PERF176 lifecycle worker gate timed out")

static func wait_for(signal_gate: Semaphore) -> bool:
	var deadline: int = Time.get_ticks_usec() + DEADLINE_USEC
	while not signal_gate.try_wait():
		if Time.get_ticks_usec() >= deadline: return false
		OS.delay_usec(POLL_USEC)
	return true
