extends "res://tools/perf176/publication_probe.gd"

const Gate = preload("res://tools/perf176/lifecycle_gate.gd")
const Rooms = preload("res://scripts/room_asset_preparation.gd")
const Alpha = preload("res://scripts/board_occlusion_alpha.gd")

var _assets: Script = Assets
var _release: bool = OS.get_environment("PERF176_LIFECYCLE_RELEASE") == "1"
var _alive: bool = true
var _committed: bool = true
var _allow_publication: bool = false
var _board_load: Callable
var _receipt: Dictionary
const FIXTURE_SOURCE := "user://perf176-revision.png"
const PREPARATION_10_US := 10000
const PREPARATION_25_US := 25000

func _run() -> void:
	_configure()
	_board_load = Assets.load_texture.bind(BONFIRE_PATH) if _release else _assets.load_bonfire_texture.bind(root)
	var passed: bool = await _exercise(Gate.path)
	_receipt["peak_whole_sheets"] = Gate.peak_sheets
	print("PERF176 LIFECYCLE %s " % ("PASS" if passed else "FAIL"), JSON.stringify(_receipt))
	if not passed:
		_fail("Lifecycle %s failed: %s" % [Gate.path, error])
		return
	if host != null: await close_host()
	quit()

func _configure() -> void:
	Engine.max_fps = FPS
	Clock.use_headless_fixed_fps(FPS)
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Store.set_storage_path("user://perf176-lifecycle-profile.json")
	Store.set_run_storage_path("user://perf176-lifecycle-run.save")
	Settings.set_storage_path("user://perf176-lifecycle-settings.json")
	Analytics.set_storage_dir("user://perf176-lifecycle-analytics")

func _exercise(path: String) -> bool:
	match path:
		"focus": return await _focus()
		"invalidated": return await _invalidated()
		"suspend": return await _suspend()
		"adoption": return await _adoption()
		"during-preparation", "preparation-10", "preparation-25", "after-preparation":
			return await _board_during_preparation(path)
		"after-eviction", "retained-eviction": return await _eviction(path)
		"resume-first", "resume-restoring": return await _board_after_suspend()
		"replacement": return await _replace_prepared()
		"variant-arrives": return _variant_arrives()
		"fallback-rebuilt": return _fallback_rebuilt()
		"expired-request": return await _expired_request()
		"prepared-stat": return await _board_during_preparation("after-preparation")
		"pending-adoption", "pending-replacement", "pending-board": return await _pending_subscription(path)
		"thread-error": return await _thread_error()
	return reject("Unknown lifecycle case")

func _focus() -> bool:
	var route: Dictionary = Routes.find("campfire")
	if route.is_empty() or not await _visit("resume", route): return reject("Saved resume failed")
	if not Gate.wait_for(Gate.packing): return reject("Pack did not start")
	var texture: Texture2D = _board_load.call()
	var pending: RefCounted = _assets.bonfire_payload(texture)
	var jobs: Node = _jobs()
	if Cel.mode == "off" and not pending.file.ends_with(".ctex"):
		return reject("Cel-off focus probe did not exercise the published import")
	if jobs.packing.size() != 1 or pending._direct_pixels == null or jobs.packing[0].image != pending._direct_pixels:
		return reject("Expected one shared decoded sheet during the pack")
	var expected: Image = Gate.uploaded_region
	if expected == null: return reject("No publication pixels were recorded")
	var frame := AtlasTexture.new()
	frame.atlas = texture
	frame.region = Gate.UNCACHED_REGION
	host.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	host.notification(NOTIFICATION_APPLICATION_PAUSED)
	var alpha := Alpha.new()
	var before: Image = alpha.campfire_region(frame, Rect2i())
	Gate.proceed.post()
	if not Gate.wait_for(Gate.finished): return reject("Published pack did not finish while paused")
	await boundary()
	await boundary()
	var after: Image = Alpha.new().campfire_region(frame, Rect2i())
	host.notification(NOTIFICATION_APPLICATION_RESUMED)
	var source: RefCounted = _assets.bonfire_payload(texture)
	if before.get_data() != expected.get_data() or after.get_data() != expected.get_data():
		return reject("Crop bytes differ from the published texture")
	if pending._direct_pixels != null or source == pending or source._direct_pixels != null or not jobs.packing.is_empty():
		return reject("Attaching blocks retained the whole sheet")
	_receipt = {"focus_lost": true, "pack_attached_while_suspended": true, "crop_sha256": _sha256(after),
		"whole_sheets_during_pack": 1, "whole_sheets_after_attach": 0, "uploaded_file": source.file}
	return true

func _sha256(image: Image) -> String:
	return Gate.image_hash(image)

func _invalidated() -> bool:
	_start_preparation()
	if not Gate.wait_for(Gate.decoding): return reject("Worker did not start")
	_alive = false
	await boundary()
	await boundary()
	await boundary()  # orphan grace: eviction lands one process tick after the last requester dies
	if _jobs().current != null: return reject("Invalidated request still owns a cache entry")
	Gate.proceed.post()
	if not Gate.wait_for(Gate.finished): return reject("Abandoned work did not drain")
	await boundary()
	if Assets.has_cached_texture(BONFIRE_PATH): return reject("Abandoned revision published")
	_receipt = {"invalidated_while_running": true, "reaped": true}
	return true

func _suspend() -> bool:
	_start_preparation()
	if not Gate.wait_for(Gate.finished): return reject("Worker did not finish before suspend")
	var entry: RefCounted = _jobs().current
	var revision: String = entry.record.revision
	_assets.suspend_bonfire_preparation(root, true)
	await boundary()
	await boundary()
	if Assets.has_cached_texture(BONFIRE_PATH) or entry.image != null:
		return reject("Suspended preparation uploaded or retained a whole sheet")
	var expected: Image = entry.record.crop(Gate.UNCACHED_REGION)
	_assets.suspend_bonfire_preparation(root, false)
	if not await _wait_for_cache(): return reject("Resumed preparation did not publish")
	var source: RefCounted = _assets.bonfire_payload(_board_load.call())
	if source.revision != revision or Gate.uploaded_region.get_data() != expected.get_data():
		return reject("Resume published different revision pixels")
	_receipt = {"uploads_during_suspend": 0, "revision": revision, "whole_sheets_while_suspended": 0,
		"restored_crop_sha256": _sha256(expected)}
	return true

func _adoption() -> bool:
	_start_preparation()
	if not Gate.wait_for(Gate.decoding): return reject("Worker did not start")
	var entry: RefCounted = _jobs().current
	var committed := func() -> bool: return _committed
	var request: int = _assets.subscribe_bonfire_texture(root, committed, true)
	_alive = false
	if request == 0 or _jobs().current != entry: return reject("Travel did not adopt the existing job")
	await _assets.finish_bonfire_texture_for(root, boundary, committed, request)
	if not Assets.has_cached_texture(BONFIRE_PATH): return reject("Committed preparation did not publish")
	_receipt = {"committed_adoption": true, "speculative_request_invalidated": true}
	return true

func _board_during_preparation(path: String) -> bool:
	_start_preparation()
	var entry: RefCounted
	if not _release: entry = _jobs().current
	if not Gate.wait_for(Gate.decoding): return reject("Worker did not start")
	if path == "after-preparation" and not _wait_for_cpu():
		return reject("Preparation did not complete before the board request")
	var delay: int = 0
	if path == "preparation-10": delay = PREPARATION_10_US
	if path == "preparation-25": delay = PREPARATION_25_US
	# Headless delay_usec can round these offsets by several milliseconds.
	# Hold the fixture to the requested clock boundary on both arms.
	var request_at: int = Gate.decode_started_us + delay
	while Time.get_ticks_usec() < request_at:
		pass
	if Assets.has_cached_texture(BONFIRE_PATH): return reject("Board request missed the cold cache")
	var snapshots: int = Gate.revision_snapshots
	var started: int = Time.get_ticks_usec()
	var texture: Texture2D = _board_load.call()
	_receipt = {"board_us": Time.get_ticks_usec() - started, "phase": path,
		"preparation_age_us": started - Gate.decode_started_us}
	if Gate.path == "prepared-stat":
		_receipt["board_revision_snapshots"] = Gate.revision_snapshots - snapshots
		if _receipt.board_revision_snapshots != 1: return reject("Prepared board handoff did not take exactly one snapshot")
	if texture == null: return reject("Board texture missing")
	_alive = false
	_allow_publication = true
	if not _release and path != "after-preparation" and not Gate.wait_for(Gate.finished):
		return reject("Adopted pack did not finish")
	await boundary()
	await boundary()
	if entry != null:
		_receipt["same_source_file"] = _assets.bonfire_payload(texture).file == entry.file
		if not _receipt.same_source_file: return reject("Board adopted a different source")
	return true

func _wait_for_cpu() -> bool:
	if not _release: return Gate.wait_for(Gate.finished)
	var drain: Node = root.get_node("SourceImageDecodeDrain")
	var deadline: int = Time.get_ticks_usec() + Gate.DEADLINE_USEC
	while not drain.decode_completed() and Time.get_ticks_usec() < deadline:
		OS.delay_usec(Gate.POLL_USEC)
	return drain.decode_completed()

func _eviction(path: String) -> bool:
	var previous: Texture2D = _board_load.call()
	if previous == null: return reject("Direct resume texture missing")
	if not _release:
		await boundary()
		if not Gate.wait_for(Gate.packing): return reject("Eviction did not overlap packing")
	var previous_id: int = previous.get_instance_id()
	Assets.release_cached_texture_families(PackedStringArray([BONFIRE_PATH]))
	if path == "after-eviction": previous = null
	if Assets.has_cached_texture(BONFIRE_PATH): return reject("Eviction did not clear the cache")
	var started: int = Time.get_ticks_usec()
	var current: Texture2D = _board_load.call()
	_receipt = {"board_us": Time.get_ticks_usec() - started,
		"reused_texture": current != null and current.get_instance_id() == previous_id,
		"retained_reference": previous != null}
	Gate.proceed.post()
	if not _release and not Gate.wait_for(Gate.finished): return reject("Evicted pack did not finish")
	await boundary()
	await boundary()
	return current != null and (_release or _receipt.reused_texture)

func _board_after_suspend() -> bool:
	_start_preparation()
	if not _wait_for_cpu(): return reject("Could not stage the completed preparation")
	var in_flight: bool
	if not _release:
		var entry: RefCounted = _jobs().current
		_assets.suspend_bonfire_preparation(root, true)
		if entry.image != null: return reject("Suspend retained the decoded image")
		_assets.suspend_bonfire_preparation(root, false)
		if not entry.restoring or not Gate.wait_for(Gate.restore_ready):
			return reject("Resume did not dispatch restoration immediately")
		in_flight = entry.started and not entry.completed()
		if in_flight != (Gate.path == "resume-restoring"):
			Gate.restore_proceed.post()
			return reject("The request missed its restoration boundary")
	var started: int = Time.get_ticks_usec()
	var texture: Texture2D = _board_load.call()
	_receipt = {"board_us": Time.get_ticks_usec() - started, "phase": Gate.path,
		"restore_in_flight": in_flight}
	Gate.restore_proceed.post()
	_alive = false
	_allow_publication = true
	await boundary()
	await boundary()
	return texture != null

func _fixture_jobs() -> Node:
	var jobs: Node = _assets._bonfire_jobs(root)
	jobs.source_file = func(_variant: String) -> String: return FIXTURE_SOURCE
	jobs.decode_source = func(_variant: String, _token: RefCounted = null) -> Dictionary:
		var payload: Script = load("res://scripts/bonfire_texture_payload.gd")
		return payload.decode(FIXTURE_SOURCE, true)
	return jobs

func _copy_fixture(replacement: bool) -> bool:
	var path: String = BONFIRE_PATH
	if replacement:
		path = "res://cel_look_variants/assets/art/tiles/campfire_bonfire_idle.png.celpng"
	var file := FileAccess.open(FIXTURE_SOURCE, FileAccess.WRITE)
	if file == null: return false
	file.store_buffer(FileAccess.get_file_as_bytes(path))
	file.close()
	return true

func _replace_prepared() -> bool:
	if not _copy_fixture(false): return reject("Could not stage the initial file")
	var jobs: Node = _fixture_jobs()
	jobs.ready_to_publish = func() -> bool: return false
	_start_preparation()
	if not Gate.wait_for(Gate.finished): return reject("Initial preparation did not finish")
	var old_length: int = FileAccess.open(FIXTURE_SOURCE, FileAccess.READ).get_length()
	if not _copy_fixture(true): return reject("Could not replace the file")
	var length: int = FileAccess.open(FIXTURE_SOURCE, FileAccess.READ).get_length()
	var payload: Script = load("res://scripts/bonfire_texture_payload.gd")
	var expected: Image = payload.decode(FIXTURE_SOURCE).get("image")
	var expected_hash: String = Gate.image_hash(expected)
	expected = null
	var texture: Texture2D = _board_load.call()
	var matches: bool = texture != null and Gate.upload_hash == expected_hash
	_receipt = {"old_length": old_length, "new_length": length, "equals_replacement": matches}
	print("PERF176 B4 %s %s" % ["PASS" if matches else "FAIL", JSON.stringify(_receipt)])
	if not matches: return reject("The obsolete preparation published")
	return old_length != length

func _write_fixture(path: String, from: String) -> bool:
	var input := FileAccess.open(from, FileAccess.READ)
	if input == null: return false
	var output := FileAccess.open(path, FileAccess.WRITE)
	if output == null: return false
	output.store_buffer(input.get_buffer(input.get_length()))
	output.close()
	return true

func _variant_arrives() -> bool:
	var variant: String = Cel.variant_candidate_path(BONFIRE_PATH)
	if variant.is_empty() or FileAccess.file_exists(variant): return reject("The cel fixture must start missing")
	var jobs: Node = _assets._bonfire_jobs(root)
	jobs.ready_to_publish = func() -> bool: return false
	_start_preparation()
	if not Gate.wait_for(Gate.finished): return reject("Import preparation did not finish")
	var original: String = jobs.current.file
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://perf176-arriving.celpng")) != OK:
		return reject("Could not read the expected cel pixels")
	var expected: String = Gate.image_hash(image)
	image = null
	if not _write_fixture(variant, "res://perf176-arriving.celpng"): return reject("Could not add the cel variant")
	var texture: Texture2D = _board_load.call()
	var matches: bool = texture != null and Gate.upload_hash == expected
	_receipt = {"original_file": original, "selected_file": variant, "equals_new_pixels": matches,
		"upload_hash": Gate.upload_hash, "expected_hash": expected}
	print("PERF176 R1 %s %s" % ["PASS" if matches else "FAIL", JSON.stringify(_receipt)])
	return matches and original.ends_with(".ctex")

func _fallback_rebuilt() -> bool:
	const FIXTURE := "res://perf176-streamed.ctex"
	const REBUILT := "res://perf176-rebuilt.ctex"
	var old_length: int = FileAccess.get_size(FIXTURE)
	var first: Texture2D = _board_load.call()
	if not first is CompressedTexture2D or _assets.bonfire_payload(first) != null:
		return reject("The first import did not take ResourceLoader fallback")
	if not _write_fixture(FIXTURE, REBUILT): return reject("Could not rebuild the declined import")
	var new_length: int = FileAccess.get_size(FIXTURE)
	var expected: Texture2D = ResourceLoader.load(REBUILT, "CompressedTexture2D", ResourceLoader.CACHE_MODE_IGNORE)
	var actual: Texture2D = _board_load.call()
	if actual == null or expected == null: return reject("Could not load the replacement fallback")
	var expected_pixels: Image = expected.get_image()
	var actual_pixels: Image = actual.get_image()
	var has_readback: bool = expected_pixels != null and actual_pixels != null
	var matches: bool = has_readback and actual != first and actual.get_size() == expected.get_size() \
		and actual_pixels.get_data() == expected_pixels.get_data()
	_receipt = {"old_length": old_length, "new_length": new_length, "old_size": str(first.get_size()),
		"board_size": str(actual.get_size()), "expected_size": str(expected.get_size()),
		"equals_rebuilt_import": matches, "pixel_readback": has_readback}
	print("PERF176 R2 %s %s" % ["PASS" if matches else "FAIL", JSON.stringify(_receipt)])
	return matches and old_length != new_length

func _expired_request() -> bool:
	_start_preparation()
	if not Gate.wait_for(Gate.packing): return reject("The decoded sheet did not reach the pack gate")
	var jobs: Node = _jobs()
	var previous: RefCounted = jobs.current
	_alive = false
	var previous_hash: String = Gate.image_hash(previous.image)
	var result: Texture2D = _board_load.call()
	var adopted: bool = jobs.packing.has(previous) and Gate.upload_hash == previous_hash
	Gate.proceed.post()
	await boundary()
	_receipt = {"adopted_same_job": adopted, "equals_orphaned_pixels": Gate.upload_hash == previous_hash}
	print("PERF176 R3 %s %s" % ["PASS" if adopted else "FAIL", JSON.stringify(_receipt)])
	return result != null and adopted and Gate.peak_sheets == 1

func _pending_subscription(path: String) -> bool:
	if not _copy_fixture(false): return reject("Could not stage the pack file")
	var jobs: Node = _fixture_jobs()
	var previous: Texture2D = _board_load.call()
	await boundary()
	if previous == null or not Gate.wait_for(Gate.packing): return reject("Initial pack did not start")
	Assets.release_cached_texture_families(PackedStringArray([BONFIRE_PATH]))
	var replacement: bool = path != "pending-adoption"
	if replacement and not _copy_fixture(true): return reject("Could not supersede the pack file")
	_start_preparation()
	await boundary()
	await boundary()
	if replacement:
		if jobs.current == null or jobs.current.scheduled or Assets.has_cached_texture(BONFIRE_PATH):
			return reject("Superseding preparation did not wait for the old pack")
	elif not Assets.has_cached_texture(BONFIRE_PATH) or _board_load.call() != previous or jobs.current != null:
		return reject("Matching subscription did not reuse the pending owner")
	if path == "pending-board":
		var immediate: Texture2D = _board_load.call()
		if immediate == null or immediate == previous:
			Gate.proceed.post()
			return reject("The superseding board load did not publish immediately")
	Gate.proceed.post()
	if not await _wait_for_cache(): return reject("Pending subscription never became available")
	await boundary()
	_receipt = {"reused_texture": _board_load.call() == previous, "superseded": replacement}
	return Gate.peak_sheets == (2 if path == "pending-board" else 1) and _receipt.reused_texture != replacement

func _thread_error() -> bool:
	var jobs: Node = _assets._bonfire_jobs(root)
	jobs._worker.start_thread = func(_priority: int) -> Error: return ERR_CANT_CREATE
	var called := [false]
	var sleeper := func() -> void: called[0] = true
	var alive := func() -> bool: return _alive
	await Rooms.prepare_art_for(root, {BONFIRE_PATH: false}, sleeper, alive)
	if called[0] or jobs.current != null or not jobs._worker.tasks.is_empty() or Assets.has_cached_texture(BONFIRE_PATH):
		return reject("The failed preparation kept work or waited for a frame")
	var texture: Texture2D = _board_load.call()
	_receipt = {"worker_error": jobs.worker_error, "yielded": called[0],
		"queued_tasks": jobs._worker.tasks.size(), "board_fallback": texture != null}
	return texture != null and _assets.bonfire_payload(texture) == null

func _start_preparation() -> void:
	var alive := func() -> bool: return _alive
	var manifest: Dictionary = {BONFIRE_PATH: false}
	if _release:
		var publish_ready := func() -> bool: return _allow_publication
		Assets.prepare_textures_for(root, manifest, boundary, alive, publish_ready, true)
	else:
		Rooms.prepare_art_for(root, manifest, boundary, alive)

func _jobs() -> Node:
	return root.get_node("BonfireRoomLoad")

func _wait_for_cache() -> bool:
	var deadline: int = Time.get_ticks_usec() + Gate.DEADLINE_USEC
	while not Assets.has_cached_texture(BONFIRE_PATH) and Time.get_ticks_usec() < deadline:
		await boundary()
	return Assets.has_cached_texture(BONFIRE_PATH)
