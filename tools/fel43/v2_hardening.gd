extends SceneTree
## Focused witness, run in the diagnostic project with one worker.

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Hero = preload("res://scripts/protagonist_cutout/renderer.gd")
const WORKER_WATCHDOG_MS := 300
const MAX_INLINE_USEC := 100_000
const GEOMETRY_CYCLES := 100
const DIMENSIONS := Vector2i(16, 16)

class TestHero extends Hero:
	func _ready() -> void:
		viewport = SubViewport.new()
		viewport.size = DIMENSIONS
		add_child(viewport)

var _failures: int
var _hero: TestHero
var _rig: Node2D
var _raster: Alpha.ActionRaster

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_image_edit()
	_geometry_lifetime()
	_worker_pool()
	print("FEL43 V2_HARDENING checks=3 failures=%d %s" % [_failures, "PASS" if _failures == 0 else "FAIL"])
	quit(0 if _failures == 0 else 1)

func _start() -> void:
	_raster = Alpha.ActionRaster.new()
	_raster.collect_cells = true
	_hero = TestHero.new()
	root.add_child(_hero)
	_hero.set_process(false)
	_rig = Node2D.new()
	_hero.viewport.add_child(_rig)

func _texture(image: Image, mutable: bool = false) -> ImageTexture:
	var texture := ImageTexture.create_from_image(image)
	if mutable: texture.set_meta("gear_rest_image", image)
	return texture

func _mesh(texture: Texture2D, implicit: bool = false) -> Polygon2D:
	var mesh := Polygon2D.new()
	mesh.polygon = PackedVector2Array([Vector2.ZERO, Vector2(16, 0), Vector2(0, 16)])
	mesh.uv = mesh.polygon
	mesh.texture = texture
	if not implicit:
		var faces: Array[PackedInt32Array] = [PackedInt32Array([0, 1, 2])]
		mesh.polygons = faces
	_rig.add_child(mesh)
	return mesh

func _capture() -> PackedByteArray:
	return _raster.capture(_hero.viewport, _rig)

func _image_edit() -> void:
	_start()
	var image := Image.create_empty(DIMENSIONS.x, DIMENSIONS.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	_mesh(_texture(image, true))
	var opaque: int = _capture().count(1)
	image.fill(Color.TRANSPARENT)
	var edited: int = _capture().count(1)
	_hero._pose_signature = ["forced miss"]
	var rebuilt: int = _capture().count(1)
	_check(opaque > 0 and edited == 0 and rebuilt == 0,
		"in_place_image opaque=%d edited=%d rebuilt=%d" % [opaque, edited, rebuilt])
	_hero.free()

func _geometry_lifetime() -> void:
	_start()
	var image := Image.create_empty(DIMENSIONS.x, DIMENSIONS.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var texture: ImageTexture = _texture(image)
	for index: int in GEOMETRY_CYCLES:
		var mesh: Polygon2D = _mesh(texture, true)
		_capture()
		mesh.free()
	var geometry: Dictionary
	if _hero.has_meta("_board_action_mask_replay"): geometry = _hero.get_meta("_board_action_mask_replay").geometry
	else: geometry = _raster.get("_history_geometry")
	_check(geometry.is_empty(), "implicit_polygon cycles=%d retained=%d" % [GEOMETRY_CYCLES, geometry.size()])
	_hero.free()

func _worker_pool() -> void:
	_start()
	var image := Image.create_empty(DIMENSIONS.x, DIMENSIONS.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	_mesh(_texture(image))
	var entered := Semaphore.new()
	var release := Semaphore.new()
	var ended := Semaphore.new()
	var blocker: int = WorkerThreadPool.add_task(_park.bind(entered, release), true)
	entered.wait()
	# An independent watchdog makes the baseline stall finite.
	var watchdog := Thread.new()
	watchdog.start(_watchdog.bind(ended, release))
	var started: int = Time.get_ticks_usec()
	var occupied: int = _capture().count(1)
	var elapsed: int = Time.get_ticks_usec() - started
	var replay: Variant = _hero.get_meta("_board_action_mask_replay") if _hero.has_meta("_board_action_mask_replay") else null
	var queued: int = replay.pending.size() if replay != null else 0
	var task: int = replay.pending[0].task if queued > 0 else -1
	ended.post()
	release.post()
	WorkerThreadPool.wait_for_task_completion(blocker)
	watchdog.wait_to_finish()
	var exit_queued: int = 0
	if task >= 0:
		var deadline: int = Time.get_ticks_usec() + MAX_INLINE_USEC
		while not WorkerThreadPool.is_task_completed(task) and Time.get_ticks_usec() < deadline:
			OS.delay_usec(1000)
	_capture()
	var after_poll: int = replay.pending.size() if replay != null else -1
	if after_poll == 0:
		var exit_entered := Semaphore.new()
		var exit_release := Semaphore.new()
		var exit_blocker: int = WorkerThreadPool.add_task(_park.bind(exit_entered, exit_release), true)
		exit_entered.wait()
		_hero._pose_signature = ["exit drain"]
		_capture()
		exit_queued = replay.pending.size()
		exit_release.post()
		_hero.free()
		WorkerThreadPool.wait_for_task_completion(exit_blocker)
	else:
		_hero.free()
	var after_exit: int = replay.pending.size() if replay != null else -1
	_check(elapsed <= MAX_INLINE_USEC and occupied > 0 and queued > 0 and after_poll == 0 and exit_queued > 0
		and after_exit == 0 and replay.geometry.is_empty() and replay.entries.is_empty(),
		"one_worker elapsed_usec=%d occupied=%d queued=%d after_poll=%d exit_queued=%d after_exit=%d" %
		[elapsed, occupied, queued, after_poll, exit_queued, after_exit])

static func _park(entered: Semaphore, release: Semaphore) -> void:
	entered.post()
	release.wait()

static func _watchdog(ended: Semaphore, release: Semaphore) -> void:
	OS.delay_msec(WORKER_WATCHDOG_MS)
	if not ended.try_wait(): release.post()

func _check(passed: bool, details: String) -> void:
	if not passed: _failures += 1
	print("FEL43 V2_HARDENING %s %s" % [details, "PASS" if passed else "FAIL"])
