extends SceneTree
## Focused witnesses for the five findings on 99da0bce1.

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Case = preload("res://tools/fel36/board_case.gd")
const Lancer = preload("res://assets/units/frostglass_lancer_cutout/renderer.gd")
const SETTLE_FRAMES := 120
const DRIVE_USEC := 10000
const SMALL := Vector2i(4, 4)
const WALL_CELLS := 634
const OVER_BUDGET := 3000 * 3000 * 4
const SAMPLE_SOURCE := "res://assets/placeholders/tiles/wall.png"

var _failures: int

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Case.SIZE
	_wall()
	_drain()
	await _continuation()
	_stale()
	await _reservation()
	print("FEL43 V3_REVIEW checks=5 failures=%d %s" % [_failures, _status(_failures == 0)])
	quit(int(_failures != 0))

func _wall() -> void:
	var board := Board.new()
	root.add_child(board)
	board._load_board_prop_assets()
	var wall: Texture2D = board._prop_textures["wall_col"]
	var pixels: Image = Alpha.cpu_texture_source(wall)
	var reference: Image = wall.get_image()
	var alpha := Alpha.new()
	var mask: Dictionary = alpha.mask_from_image(pixels, "wall_col")
	var count: int = mask.get("points", PackedVector2Array()).size()
	_report("wall_col occupied=%d expected=%d" % [count, WALL_CELLS],
		count == WALL_CELLS and pixels != null and pixels.get_data() == reference.get_data())
	board.free()

func _drain() -> void:
	var board := Board.new()
	root.add_child(board)
	board.size = Case.SIZE
	Case.submit(board, "crawler", "front")
	var painter: Node = board._occlusion_silhouettes
	painter.current_sources()
	var images: RefCounted = painter.alpha_masks._actions.source_images
	images.queue(SAMPLE_SOURCE, false, painter.get_instance_id())
	images.drive(Time.get_ticks_usec() + DRIVE_USEC)
	var before: Array = images.get("_active") if images.get("_active") is Array else []
	var started: int = before.size()
	painter._mask_room = Vector2i(-500, -500)
	painter._collect_sources()
	var after_swap: Array = images.get("_active") if images.get("_active") is Array else []
	var replacement: RefCounted = painter.alpha_masks._actions.source_images
	replacement.queue(SAMPLE_SOURCE, false, painter.get_instance_id())
	replacement.drive(Time.get_ticks_usec() + DRIVE_USEC)
	board.free()
	var after_exit: Array = replacement.get("_active") if replacement.get("_active") is Array else []
	_report("drain started=%d after_swap=%d after_exit=%d" % [started, after_swap.size(), after_exit.size()],
		started > 0 and after_swap.is_empty() and after_exit.is_empty())

func _continuation() -> void:
	var actor := Lancer.new()
	root.add_child(actor)
	actor.set_process(false)
	var raster := Alpha.ActionRaster.new()
	raster.queue_preparation(actor)
	for frame: int in SETTLE_FRAMES:
		if not raster.prepare_frame(): break
		await process_frame
	var rig: Node2D = actor.rigs["front"]
	var part: Node = rig.find_child("hidden_spear", true, false)
	var key := &"continuation_texture_lunge"
	var warm: Texture2D = part.get_meta(key) if part.has_meta(key) else null
	rig.apply_pose("lunge", 0.30)
	var reused: bool = warm != null and part.get("texture") == warm
	_report("lancer prepared=%s reused=%s" % [warm != null, reused], reused)
	if raster.has_method("cancel_preparation"): raster.call("cancel_preparation")
	actor.free()

func _stale() -> void:
	var pixels := Image.create_empty(SMALL.x, SMALL.y, false, Image.FORMAT_RGBA8)
	pixels.fill(Color.RED)
	var texture := ImageTexture.create_from_image(pixels)
	texture.set_meta("_board_cpu_image", pixels)
	var before: Image = Alpha.cpu_texture_source(texture)
	var next: Image = pixels.duplicate()
	next.fill(Color.BLUE)
	texture.update(next)
	var stale: Image = Alpha.cpu_texture_source(texture)
	texture.set_meta("_board_cpu_image", next)
	var fresh: Image = Alpha.cpu_texture_source(texture)
	_report("pathless prior_snapshot_discarded=%s replacement_current=%s" % [stale == null, fresh == next],
		before == pixels and stale == null and fresh == next)

func _reservation() -> void:
	var images := Alpha.SourceImages.new()
	if not images.has_method("can_reserve"):
		_report("bytes pending_reservation=false oversized_rejected=false released=false", false)
		return
	var rejected: bool = not images.call("can_reserve", OVER_BUDGET)
	images.queue(SAMPLE_SOURCE, false, 1)
	images.queue(SAMPLE_SOURCE, false, 2)
	images.drive(Time.get_ticks_usec() + DRIVE_USEC)
	var pending: int = images.get("reserved_bytes")
	for frame: int in SETTLE_FRAMES:
		images.drive(Time.get_ticks_usec() + DRIVE_USEC)
		if images.get("reserved_bytes") == 0: break
		await process_frame
	var completed: int = images.cached_bytes
	var shared: bool = images.jobs.size() == 1
	images.release_owner(1)
	var held: bool = images.jobs.size() == 1 and images.cached_bytes == completed
	images.release_owner(2)
	var released: bool = images.jobs.is_empty() and images.cached_bytes == 0 and images.get("reserved_bytes") == 0
	images.call("cancel_and_drain")
	_report("bytes pending=%d completed=%d oversized_rejected=%s shared=%s held=%s released=%s" %
		[pending, completed, rejected, shared, held, released],
		pending > 0 and completed > 0 and completed <= pending and rejected and shared and held and released)

func _report(label: String, valid: bool) -> void:
	_failures += int(not valid)
	print("FEL43 V3_REVIEW %s %s" % [label, _status(valid)])

static func _status(valid: bool) -> String:
	return "PASS" if valid else "FAIL"
