extends SceneTree
## Exercise the production renderer across tree transitions and cancelled mounts.
const Dragon = preload("res://scripts/iskaldra_cutout/renderer.gd")
const Source = preload("res://scripts/dragon_body_fx/source.gd")
const TICK: float = 1.0 / 60.0
const TICKS: int = 120
const TIMEOUT_MSEC: int = 10000
const SEED: int = 42

class Board extends Node2D:
	func _unit_texture_draw_rect(_unit: Dictionary, _center: Vector2) -> Rect2:
		return Rect2(0, 0, 512, 512)

	func _unit_center(_unit: Dictionary) -> Vector2:
		return Vector2.ZERO

	func _visible_units() -> Array[Dictionary]:
		var units: Array[Dictionary] = [{"key": "enemy_1"}]
		return units

	func _tile_width() -> float:
		return 64.0

	func world_position_for_tile(_tile: Vector2i) -> Vector2:
		return Vector2.ZERO

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var board := Board.new()
	root.add_child(board)
	var renderer := Dragon.new()
	renderer.name = "IskaldraCutout_1"
	board.add_child(renderer)
	renderer.set_process(false)
	renderer.present({}, false, true)
	var fx = renderer.body_fx
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var surviving_board: Board
	if args.has("--shared"):
		surviving_board = Board.new()
		root.add_child(surviving_board)
		var survivor := Dragon.new()
		surviving_board.add_child(survivor)
		survivor.set_process(false)
	var passed: bool
	if args.has("--queued-renderer") or args.has("--queued-layer"):
		passed = await _queued(renderer, args.has("--queued-layer"))
	else:
		passed = await _reattach(board, fx, surviving_board != null)
	board.free()
	if surviving_board != null: surviving_board.free()
	quit(int(not passed))

func _reattach(board: Board, fx: Node, shared: bool) -> bool:
	var previous: RefCounted = fx._cache_entry
	# Keep at least one slice pending when the first read is observed.
	previous.inputs._max_read_usec = previous.inputs.IMAGE_BUDGET_USEC
	var deadline: int = Time.get_ticks_msec() + TIMEOUT_MSEC
	while previous.inputs != null and previous.inputs.images.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	if previous.inputs == null or previous.inputs.images.is_empty():
		print("DRR03 REATTACH could not stage a partial read FAIL")
		return false
	var reads: int = previous.inputs.images.size()
	root.remove_child(board)
	var released_once: bool = previous.users == int(shared)
	root.add_child(board)
	var fresh: bool = fx._cache_entry != previous
	var owned: bool = released_once and fresh != shared and fx._cache_entry.users == 1 + int(shared)
	var ready_on_entry: bool = fx.bind_when_ready()
	deadline = Time.get_ticks_msec() + TIMEOUT_MSEC
	while not fx.bind_when_ready() and Time.get_ticks_msec() < deadline:
		await process_frame
	var bound: bool = fx.frames.has("front") and fx.frames.has("rear")
	var display_restored: bool = fx._display.particles.is_valid() and RenderingServer.frame_pre_draw.is_connected(fx._display._sync_body)
	var ticks: int
	var kept_state: bool
	if bound and display_restored:
		fx.rng.seed = SEED
		for frame: int in TICKS:
			fx.on_board_frame(TICK)
			ticks += 1
		var cache: RefCounted = fx._cache_entry
		var time: float = fx.time
		var cells: Dictionary = fx._cells.duplicate()
		var texture: Texture2D = fx._display.get_texture()
		root.remove_child(board)
		root.add_child(board)
		kept_state = (is_equal_approx(time, TICKS * TICK) and not cells.is_empty()
			and fx._cache_entry == cache and cache.users == 1 + int(shared) and fx.bind_when_ready() and fx.time == time
			and fx._cells == cells and fx._display.get_texture() == texture and fx._display.particles.is_valid()
			and fx._had_cells == not cells.is_empty())
	var passed: bool = owned and not ready_on_entry and bound and display_restored and ticks == TICKS and kept_state
	print("DRR03 REATTACH reads=%d fresh=%s ready_on_entry=%s bound=%s display=%s ticks=%d kept_state=%s %s" % [
		reads, fresh, ready_on_entry, bound, display_restored, ticks, kept_state, "PASS" if passed else "FAIL"])
	return passed

func _queued(renderer: Node, layer_only: bool) -> bool:
	var fx: Node = renderer.body_fx
	fx.set_process(false)
	var cache: RefCounted = fx._cache_entry
	var inputs: RefCounted = cache.inputs
	for index: int in inputs._paths.size() - 1:
		var path: String = inputs._paths[index]
		inputs.images[path] = Source.original_image(path)
	var previous_reads: int = inputs.images.size()
	await process_frame
	var target: Node = fx if layer_only else renderer
	target.queue_free()
	fx._process(TICK)
	var dispatched: bool = cache.task >= 0
	var reads: int = inputs.images.size() - previous_reads
	# Let the scheduled deletion run at the end of this frame.
	await process_frame
	var reaped: bool = not cache.source.views.is_empty()
	var passed: bool = not dispatched and reads == 0 and not reaped and not is_instance_valid(target) and cache.users == 0
	print("DRR03 QUEUED_DELETE target=%s reads=%d dispatch=%s waited=%s %s" % [
		"layer" if layer_only else "renderer", reads, dispatched, reaped, "PASS" if passed else "FAIL"])
	return passed
