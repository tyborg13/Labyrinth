extends Node2D
## Retained trail painter at the original board depth, beneath its parent's text.
const Trail = preload("res://scripts/strike_trail_fx.gd")
const Pixel = preload("res://scripts/pixel_fx_layer.gd")
const Lines = preload("res://scripts/pixel_fx_lines.gd")
const ClawMarks = preload("res://scripts/enemy_claw_marks.gd")

static var _glint_material: ShaderMaterial

var _batches: Array[Dictionary]
var _element: String = "none"
var _ramp_id: String
var _pixels := Pixel.new()
var _glint := Node2D.new()
var _glint_cells: Dictionary
var _warming_glint: bool
var _clip_enabled: bool
var _clip_rect: Rect2
var submission_revision: int = 0
var drawn_submission_revision: int = -1
var draw_count: int = 0
var instrumentation_owner: Control
var instrumentation_section: String = "effect_overlay"
var measure_trail: bool
var trail_submit_usec: int
var trail_raster_usec: int
var trail_draw_usec: int

func _init() -> void:
	name = "StrikeTrailLight"
	show_behind_parent = true

func _ready() -> void:
	add_child(_pixels)
	_glint.name = "ContactGlint"
	if _glint_material == null:
		_glint_material = ShaderMaterial.new()
		_glint_material.shader = Pixel.TRAIL_COVERAGE
	_glint.material = _glint_material
	_glint.draw.connect(_draw_glint)
	add_child(_glint)
	_ramp_id = Pixel.trail_ramp_id(_element)
	_pixels.reserve_trail_run(instrumentation_section == "effect_overlay")
	if instrumentation_section == "effect_overlay" and DisplayServer.get_name() != "headless":
		_pixels.warm_trail_run(self)
		# Exercise the sibling canvas and the scissor in the existing render
		# frame. The same Bayer-discarded cell used by TrailCells stays invisible.
		_warming_glint = true
		_glint.transform = _pixels.transform
		_glint.queue_redraw()
		var local_view: Rect2 = get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
		_set_knee_clip(local_view.get_center().y)
		RenderingServer.frame_post_draw.connect(_finish_warmup, CONNECT_ONE_SHOT)

func _finish_warmup() -> void:
	_warming_glint = false
	if _glint_cells.is_empty():
		RenderingServer.canvas_item_clear(_glint.get_canvas_item())
	if submission_revision == 0:
		_set_knee_clip(INF)
		_pixels.clear_cell_trail()
		_pixels.clear_trail_run()

func submit(batches: Array[Dictionary], element: String = "none") -> void:
	if batches.is_empty() and _batches.is_empty(): return
	var started: int = Time.get_ticks_usec() if measure_trail else 0
	_batches = batches
	if batches.is_empty():
		_set_knee_clip(INF)
		_glint_cells.clear()
		_glint.queue_redraw()
		_pixels.clear_cell_trail()
		_pixels.clear_trail_run()
	else:
		# The real draw will install its own cutoff. Drop the warm-up rect
		# first if the board submits a strike before that frame has drawn.
		if _warming_glint: _set_knee_clip(INF)
		if _element != element:
			_element = element
			_ramp_id = Pixel.trail_ramp_id(element)
		_submit_pixels()
	if measure_trail: trail_submit_usec += Time.get_ticks_usec() - started

func _draw() -> void:
	# PixelFxLayer requests a redraw if the physical viewport changes.
	if not _batches.is_empty():
		_submit_pixels()

## The raster is clipped beneath the contact glint's sibling canvas.
func _set_knee_clip(cutoff: float) -> void:
	var item: RID = _pixels.get_canvas_item()
	if is_inf(cutoff):
		if not _clip_enabled: return
		_clip_enabled = false
		RenderingServer.canvas_item_set_clip(item, false)
		RenderingServer.canvas_item_set_custom_rect(item, false, Rect2())
		return
	var local_view: Rect2 = get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	var rect: Rect2 = _pixels.transform.affine_inverse() * knee_clip_rect(local_view, cutoff)
	if not _clip_enabled or rect != _clip_rect:
		_clip_rect = rect
		RenderingServer.canvas_item_set_custom_rect(item, true, rect)
	if not _clip_enabled:
		_clip_enabled = true
		RenderingServer.canvas_item_set_clip(item, true)

func _sync_knee_clip(canvas: Node2D, batches: Array[Dictionary]) -> void:
	var knee_y: float = batches[0].get("knee_y", INF)
	if not is_inf(knee_y):
		var screen: Transform2D = get_viewport().get_final_transform() * get_global_transform_with_canvas()
		var knee_px: Vector2 = screen * Vector2(0.0, knee_y)
		knee_px.y = floorf(knee_px.y)
		knee_y = (screen.affine_inverse() * knee_px).y
		var to_cells: Transform2D = canvas.cell_transform
		var knee_cells: float = (to_cells * Vector2(0.0, knee_y)).y
		var profile: Dictionary = canvas.get("_profile") if canvas.direct_cells else {}
		if not has_painted_trail_above(batches, to_cells, knee_cells, profile):
			knee_y = INF
	_set_knee_clip(knee_y)

## Count raster coverage, since a vertex above the knee can still dither away.
## Profiles reuse the very same raster generated during the painter's draw.
static func has_painted_trail_above(batches: Array[Dictionary], to_cells: Transform2D,
		knee: float, cached_profile: Dictionary = {}) -> bool:
	var style: Dictionary = Pixel.style()
	var floor_alpha: float = style["alpha_floor"]
	var thresholds: PackedFloat32Array = Pixel.trail_thresholds()
	var claw_margin: Dictionary
	for batch: Dictionary in batches:
		match batch["shape"]:
			"crescent", "streak":
				var profile: Dictionary = cached_profile if not cached_profile.is_empty() else Lines.trail_profile(
					batch, to_cells, floor_alpha, thresholds, style["trail_shape"])
				for band: Array in profile["bands"]:
					for rect: Rect2i in band:
						if rect.position.y < knee: return true
				var smear: Array[Array] = profile["smear"]
				for index: int in smear.size():
					var field: String = "smear_near_coverage" if index == 0 else "smear_far_coverage"
					var coverage: float = float(batch["alpha"]) * float(style["trail_shape"][field])
					for rect: Rect2i in smear[index]:
						for y: int in range(rect.position.y, mini(rect.end.y, ceili(knee))):
							for x: int in range(rect.position.x, rect.end.x):
								if coverage > float(Pixel.BAYER[(y & 3) * 4 + (x & 3)]) / 16.0: return true
			"claws":
				for lane: Dictionary in ClawMarks.cells(batch, to_cells, floor_alpha, thresholds):
					for cell: Vector2i in lane:
						if cell.y < knee: return true
						for neighbor: Vector2i in ClawMarks.NEIGHBORS: claw_margin[cell + neighbor] = true
			"stroke":
				var spine: Dictionary = Lines.trail_spine(batch["points"], batch["ink"], to_cells, floor_alpha, thresholds)
				for cell: Vector2i in spine["cells"]:
					if cell.y < knee: return true
			"spark":
				var center: Vector2 = to_cells * (batch["point"] as Vector2)
				var cell := Vector2i(center.floor())
				var ink: Color = batch["ink"]
				if not Lines.trail_cell_visible(ink.a, cell, floor_alpha, thresholds): continue
				var radius: float = to_cells.basis_xform(Vector2(batch["radius"], 0.0)).length()
				var stamp := Rect2i(Vector2i((center - Vector2(0.5, 0.5)).floor()), Vector2i(2, 2)) if radius >= 2.0 else Rect2i(cell, Vector2i.ONE)
				if stamp.position.y < knee and not _covers_claw_gap(stamp, claw_margin): return true
	return false

static func _covers_claw_gap(stamp: Rect2i, margin: Dictionary) -> bool:
	for y: int in range(stamp.position.y, stamp.end.y):
		for x: int in range(stamp.position.x, stamp.end.x):
			if margin.has(Vector2i(x, y)): return true
	return false

## Preserve the existing clear space between claw marks. The knee plane has
## no role in the glint's raster or its lifetime.
static func glint_cells(batches: Array[Dictionary], to_cells: Transform2D, ramp: PackedColorArray) -> Dictionary:
	var glint: Dictionary
	for batch: Dictionary in batches:
		if batch["shape"] == "glint":
			glint = batch
			break
	if glint.is_empty(): return {}
	var margin: Dictionary
	for batch: Dictionary in batches:
		if batch["shape"] != "claws": continue
		for lane: Dictionary in ClawMarks.cells(batch, to_cells, Pixel.style()["alpha_floor"], Pixel.trail_thresholds()):
			for cell: Vector2i in lane:
				for neighbor: Vector2i in ClawMarks.NEIGHBORS: margin[cell + neighbor] = true
	var center := Vector2i((to_cells * (glint["point"] as Vector2)).floor())
	var result: Dictionary
	for index: int in Lines.trail_star_cell_count(glint["age"]):
		var star: Vector3i = Lines.TRAIL_STAR_CELLS[index]
		var cell := center + Vector2i(star.x, star.y)
		if margin.has(cell): return {}
		result[cell] = ramp[star.z]
	return result

func _sync_glint() -> void:
	_glint.transform = _pixels.transform
	_glint_cells = glint_cells(_batches, _pixels.transform.affine_inverse(), Pixel.trail_palette(_ramp_id))
	_glint.queue_redraw()

func _draw_glint() -> void:
	if _warming_glint and _glint_cells.is_empty():
		Pixel._draw_cell_warmup(_glint, _batches)
	for cell: Vector2i in _glint_cells:
		_glint.draw_rect(Rect2(Vector2(cell), Vector2.ONE), _glint_cells[cell])

static func knee_clip_rect(local_view: Rect2, knee_y: float) -> Rect2:
	local_view.size.y = clampf(knee_y - local_view.position.y, 0.0, local_view.size.y)
	return local_view

func _submit_pixels() -> void:
	var shape: String = _batches[0]["shape"]
	if shape == "crescent" or shape == "streak":
		if _pixels.submit_cell_trail(self, _ramp_id, _draw_trail, _batches):
			submission_revision += 1
			_sync_glint()
		return
	submission_revision += 1
	_pixels.clear_cell_trail()
	_pixels.begin(self)
	_pixels.submit(_ramp_id, _draw_trail, [_batches], Transform2D.IDENTITY, Trail.bounds(_batches))
	_pixels.finish()
	_sync_glint()

func _draw_trail(canvas: Node2D, batches: Array[Dictionary]) -> void:
	var started: int = Time.get_ticks_usec()
	if measure_trail:
		canvas.measure_trail = true
		canvas.raster_usec = 0
	Trail.draw(canvas, batches, false)
	_sync_knee_clip(canvas, batches)
	drawn_submission_revision = submission_revision
	draw_count += 1
	if measure_trail:
		trail_raster_usec += canvas.raster_usec
		trail_draw_usec += Time.get_ticks_usec() - started - canvas.raster_usec
	if is_instance_valid(instrumentation_owner):
		instrumentation_owner.call("_record_render_section_time", instrumentation_section, started)

func pixel_snapshot() -> Dictionary:
	var sample: Dictionary = _pixels.trail_snapshot()
	if sample.is_empty(): return sample
	sample["ramp"] = sample["element"]
	sample["glow"] = _batches.any(func(batch: Dictionary) -> bool: return batch.get("glow", false))
	return sample
