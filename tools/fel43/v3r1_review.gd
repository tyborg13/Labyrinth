extends SceneTree

const Alpha = preload("res://scripts/board_occlusion_alpha.gd")
const Painter = preload("res://scripts/board_occlusion_silhouettes.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Case = preload("res://tools/fel36/board_case.gd")
const Lancer = preload("res://assets/units/frostglass_lancer_cutout/renderer.gd")
const Clock = preload("res://tools/fel43/smoke_clock.gd")
const CLIP_PHASE := 0.30
const SETTLE_FRAMES := 180
const META := "continuation_texture_lunge"

var failures: int

class CountingPainter extends Painter:
	var calls: int
	var bodies: Dictionary

	func _rim_bodies(_action_stamps: Variant = null) -> Dictionary:
		return bodies

	func _front_bodies(source: Dictionary, body: Dictionary, registrations: Dictionary) -> Array[Dictionary]:
		calls += 1
		return super._front_bodies(source, body, registrations)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Case.SIZE
	await _lancer()
	_dirty()
	_snapshot()
	await _leases()
	print("FEL43 V3R1_REVIEW checks=5 failures=%d %s" % [failures, "PASS" if failures == 0 else "FAIL"])
	quit(int(failures != 0))

func _lancer() -> void:
	var board := Board.new()
	root.add_child(board)
	board.size = Case.SIZE
	var unit: Dictionary = Case.submit(board, "frostglass_lancer", "front")
	var actor: Node = board.unit_cutout_renderer(unit)
	var rig: Node2D = actor.rigs["front"]
	var spear: Node = rig.find_child("hidden_spear", true, false)
	var warm: Texture2D = spear.get_meta(META) if spear.has_meta(META) else null
	var raster := Alpha.ActionRaster.new()
	if Clock.enabled: Clock.totals = {}
	actor.present({"clip": "lunge", "phase": CLIP_PHASE}, false)
	if Clock.enabled:
		var writes: int
		for event: String in Clock.totals:
			if event.begins_with("count.site.create.") or event.begins_with("count.site.update."):
				writes += int(Clock.totals[event])
		failures += int(writes != 0 and warm != null)
		print("FEL43 LANCER_FIRST_SUBMISSION texture_writes=%d %s" % [writes, "PASS" if writes == 0 else "FAIL"])
	var now: Texture2D = spear.get_meta(META) if spear.has_meta(META) else null
	var reused: bool = warm != null and now == warm
	_report("cold_lunge warm=%s reused=%s" % [warm != null, reused], reused)
	var old: Texture2D = spear.get_meta("gait_original_texture")
	var expected: Image = old.get_image().duplicate()
	var recipe: Dictionary = rig.layout["clip_continuations"]["lunge"]["hidden_spear"]
	var donor: Texture2D
	for part: Dictionary in rig.layout["parts"]:
		if part["name"] == recipe["donor"]: donor = rig._texture(part["file"])
	var paint: Image = donor.get_image()
	for cell: Array in recipe["texels"]:
		expected.set_pixel(int(cell[0]), int(cell[1]), paint.get_pixel(int(cell[2]), int(cell[3])))
	var actual: Image = now.get_image() if now != null else null
	var changed: int = -1
	if actual != null and expected.get_size() == actual.get_size():
		changed = 0
		for y: int in expected.get_height():
			for x: int in expected.get_width(): changed += int(expected.get_pixel(x, y) != actual.get_pixel(x, y))
	_report("lancer_cel_rgb_changed=%d" % changed, changed == 0)
	actor.present({"clip": "idle"}, true)
	actor.set_process(false)
	var budget: Vector3i = await _warm(raster, actor)
	var within_budget: bool = budget.z == 0
	print("FEL43 PREP_BUDGET case=first_lancer_lunge frames=%d max_usec=%d over=%d %s" %
		[budget.x, budget.y, budget.z, "PASS" if within_budget else "FAIL"])
	failures += int(not within_budget)
	raster.cancel_preparation()
	board.free()

func _dirty() -> void:
	var board := Board.new()
	root.add_child(board)
	board.size = Case.SIZE
	var unit: Dictionary = Case.submit(board, "frostglass_lancer", "front")
	var source: Dictionary = board._occlusion_silhouettes.current_sources().filter(func(row: Dictionary) -> bool:
		return row.get("key") == unit["key"]).front()
	var painter := CountingPainter.new()
	painter.board = board
	painter._rim_targets.append(0)
	var subject: Dictionary = source.duplicate()
	# A remote body updates while this subject's registration is held.
	var remote: Dictionary = subject.merged({"key": "remote", "rect": Rect2(1200, 800, 10, 10)}, true)
	painter.bodies = {
		subject["key"]: _registration(subject, Vector3i.ZERO),
		"remote": _registration(remote, Vector3i(0, 0, 1)),
	}
	var sources: Array[Dictionary] = [subject]
	var masks: Array[Dictionary]
	painter._sync_rims(sources, masks, Vector4.ZERO)
	painter.calls = 0
	var moved: Dictionary = remote.merged({"rect": Rect2(1300, 800, 10, 10)}, true)
	painter.bodies = painter.bodies.duplicate()
	painter.bodies["remote"] = _registration(moved, Vector3i(0, 0, 1))
	painter._sync_rims(sources, masks, Vector4.ZERO, {"remote": [1]})
	_report("held_subject_front_lists=%d" % painter.calls, painter.calls == 0)
	painter.free()
	board.free()

static func _registration(source: Dictionary, order: Vector3i) -> Dictionary:
	return {"order": order, "source": source, "coverage_source": source, "opaque": Alpha.opaque_bounds(source), "covers": true}

func _snapshot() -> void:
	var image := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var texture := ImageTexture.create_from_image(image)
	var images := Alpha.SourceImages.new()
	if images.has_method("register_snapshot"):
		images.call("register_snapshot", texture, image)
	else:
		texture.set_meta("_board_cpu_image", image)
	var transparent := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	texture.update(transparent)
	var stale: Image = Alpha.cpu_texture_source(texture)
	_report("changed_before_first_read_cleared=%s" % (stale == null), stale == null)

func _leases() -> void:
	var raster := Alpha.ActionRaster.new()
	var first := Lancer.new()
	root.add_child(first)
	first.set_process(false)
	await _warm(raster, first)
	var second := Lancer.new()
	root.add_child(second)
	second.set_process(false)
	second.present({"clip": "lunge", "phase": CLIP_PHASE}, false)
	raster.collect_cells = true
	raster.capture(second.viewport, second.rigs["front"])
	first.free()
	var shared: Dictionary = {}
	for entry: Dictionary in raster._textures.values():
		if entry["extra"] == 0: shared[entry["image"].get_instance_id()] = entry["bytes"] * 2
	var bytes: int
	for size: int in shared.values(): bytes += size
	var uncharged: int = maxi(0, bytes - raster.source_images.cached_bytes)
	second.free()
	var remaining: int = raster.source_images.cached_bytes
	_report("late_borrower shared=%d uncharged=%d last_owner=%d" % [bytes, uncharged, remaining],
		bytes > 0 and uncharged == 0 and remaining == 0)
	raster.cancel_preparation()

func _warm(raster: RefCounted, renderer: Node) -> Vector3i:
	raster.queue_preparation(renderer)
	var budget := Vector3i.ZERO
	for frame: int in SETTLE_FRAMES:
		var started: int = Time.get_ticks_usec()
		var active: bool = raster.prepare_frame()
		var elapsed: int = Time.get_ticks_usec() - started
		budget.x += 1
		budget.y = maxi(budget.y, elapsed)
		budget.z += int(elapsed > 1000)
		if not active: break
		await process_frame
	return budget

func _report(label: String, passed: bool) -> void:
	failures += int(not passed)
	print("FEL43 V3R1 %s %s" % [label, "PASS" if passed else "FAIL"])
