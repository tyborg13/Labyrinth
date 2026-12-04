extends SceneTree

const Arc = preload("res://scripts/threat_connector_arc.gd")
const Style = preload("res://scripts/threat_connector_style.gd")
const Board = preload("res://scripts/combat_board_view.gd")
const Reference = preload("res://tools/fel86/board_probe.gd")
const Connectors = preload("res://scripts/board_threat_connectors.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const TILE_WIDTH := 184.0
const DEFAULT_ZOOM := 1.0
const DIRECTIONS_DISTANCE := 5
const SHORT_CHORD := 30.0
const MAX_ARC_USEC := 500
const REPORTED_CROPS := 3
const CROP_PADDING := 12.0
const EPSILON := 0.00001
const FITTED_ZOOM_INCREMENT := 0.05
const MAX_P99_USEC := 200

var _failures: int
var _min_clearance: float = INF
var _min_piece_clearance: float = INF
var _max_length: float
var _missing: Array[Dictionary]

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "--fitted-heads" in args:
		_fitted_heads()
		quit(int(_failures != 0))
		return
	var timing: bool = "--timing-only" in args
	var all_times := PackedInt32Array()
	var zooms: Array[float]
	zooms.assign([Board.BOARD_MIN_NAVIGATION_ZOOM, DEFAULT_ZOOM, Board.BOARD_MAX_NAVIGATION_ZOOM])
	for sweep: String in ["round3", "board_1x1", "board_2x2"]:
		var times := PackedInt32Array()
		for zoom: float in zooms:
			var jobs: Array[Array] = _jobs(sweep, zoom)
			if timing: times.append_array(_time_jobs(jobs, zoom))
			else: _geometry(sweep, jobs, zoom)
		if timing:
			_timing_summary(sweep, times)
			all_times.append_array(times)
	if timing: _timing_summary("total", all_times)
	if not timing:
		_special_cases()
		_write_exceptions()
		print("FEL89 E1 TOTAL: minimum_piece_head=%.6fpx minimum_piece_piece=%.6fpx max_normalized_dash=%.6fpx" %
			[_min_clearance, _min_piece_clearance, _max_length])
	print("FEL89 %s: %s (%d failures)" % [
		"D2 TIMING" if timing else "D1 GEOMETRY", "PASS" if _failures == 0 else "FAIL", _failures])
	quit(int(_failures != 0))

func _jobs(sweep: String, zoom: float, base_width: float = TILE_WIDTH) -> Array[Array]:
	var jobs: Array[Array]
	var width: float = base_width * zoom
	if sweep == "round3":
		for u: int in range(-1, 2):
			for v: int in range(-1, 2):
				if u == 0 and v == 0: continue
				for distance: int in range(1, DIRECTIONS_DISTANCE + 1):
					var offset := Vector2i(u, v) * distance
					for footprint: float in [1.0, 2.0]:
						jobs.append([Vector2.ZERO, _project(Vector2(offset), width), footprint, Vector2i.ZERO, offset])
		return jobs
	var size: int = Reference.BOARD_SIZE
	var footprint: int = 2 if sweep == "board_2x2" else 1
	var anchors: int = size - footprint + 1
	for start: int in anchors * anchors:
		var source := Vector2i(start % anchors, start / anchors)
		var center: Vector2 = _project(Vector2(source) + Vector2.ONE * footprint * 0.5, width)
		for end: int in size * size:
			var target := Vector2i(end % size, end / size)
			if _kind(source, target, footprint).is_empty(): continue
			jobs.append([center, _project(Vector2(target) + Vector2.ONE * 0.5, width), float(footprint), source, target])
	return jobs

func _kind(source: Vector2i, target: Vector2i, footprint: int) -> String:
	var bounds := Rect2(Vector2(source), Vector2.ONE * footprint)
	return Connectors.kind_at_target("shot", bounds, Vector2(target) + Vector2.ONE * 0.5)

func _project(tile: Vector2, width: float) -> Vector2:
	return Vector2((tile.x - tile.y) * width * 0.5, (tile.x + tile.y) * width * 0.25)

func _time_jobs(jobs: Array[Array], zoom: float) -> PackedInt32Array:
	var times := PackedInt32Array()
	times.resize(jobs.size())
	var tile_height: float = TILE_WIDTH * zoom * 0.5
	for i: int in jobs.size():
		var job: Array = jobs[i]
		var started: int = Time.get_ticks_usec()
		var shapes: Array[Dictionary] = Arc.build(job[0], job[1], job[2], tile_height, zoom, false)
		times[i] = Time.get_ticks_usec() - started
		if shapes.is_empty(): _expect(false, "Timed arc has no head")
	return times

func _timing_summary(sweep: String, times: PackedInt32Array) -> void:
	times.sort()
	var peak: int = times[-1]
	var p99: int = times[ceili(times.size() * 0.99) - 1]
	print("FEL89 D2 %s: arcs=%d max=%.3fms p99=%.3fms" % [sweep, times.size(), peak / 1000.0, p99 / 1000.0])
	# E8 assesses the raw maximum across three isolated runs.
	if sweep == "total":
		print("FEL89 E8 SAMPLE: max_under_budget=%s p99_under_budget=%s" % [str(peak <= MAX_ARC_USEC), str(p99 <= MAX_P99_USEC)])
		_expect(p99 <= MAX_P99_USEC, sweep + " p99 build limit")

func _geometry(sweep: String, jobs: Array[Array], zoom: float) -> void:
	var misses: int = 0
	var first_misses: int = 0
	var largest_gap: float = 0.0
	var trims: int = 0
	var drops: int = 0
	var rebuilds: int = 0
	var doubled: int = 0
	var head_only: int = 0
	var tile_height: float = TILE_WIDTH * zoom * 0.5
	for job: Array in jobs:
		var diagnostic: Dictionary
		var shapes: Array[Dictionary] = Arc.build(job[0], job[1], job[2], tile_height, zoom, false, diagnostic)
		_check_geometry(shapes, diagnostic["spans"], zoom)
		for fit: String in ["original_fit", "alternate_fit"]:
			if diagnostic.has(fit): _check_geometry(diagnostic[fit]["shapes"], diagnostic[fit]["spans"], zoom)
		head_only += int(shapes.size() == 1)
		var first: float = shapes[0]["arc_from"] if shapes.size() > 1 else -1.0
		var first_miss: bool = not is_equal_approx(first, Style.DASH_START_PX * zoom)
		var gap: float = _largest_gap(shapes)
		var misses_target: bool = first_miss or gap > Style.DASH_MAX_BREAK_PX * zoom
		_expect(misses_target == diagnostic["misses_target"] and is_equal_approx(gap, diagnostic["largest_gap"]), "The measured geometry agrees with the rebuild decision")
		first_misses += int(first_miss)
		largest_gap = maxf(largest_gap, gap)
		trims += int(diagnostic["trimmed"])
		drops += int(diagnostic["dropped"])
		rebuilds += int(diagnostic["rebuilt"])
		doubled += int(diagnostic["doubled"])
		_expect(shapes.size() == 1 or not first_miss, "A fitted arc starts with the reserved stroke")
		if not misses_target: continue
		misses += 1
		var record: Dictionary = {"sweep": sweep, "source": str(job[3]), "target": str(job[4]), "footprint": job[2],
			"zoom": zoom, "gap_px": snappedf(gap, 0.00001), "first_px": snappedf(first, 0.00001) if first >= 0.0 else null,
			"doubled": diagnostic["doubled"], "job": job}
		_missing.append(record)
		print("FEL89 D1 MISSES TARGET: %s" % JSON.stringify(_public_record(record)))
	print("FEL89 E1 %s zoom=%.2f arcs=%d head_only=%d largest_gap=%.3fpx trims=%d drops=%d rebuilds=%d doubled=%d remaining=%d" %
		[sweep, zoom, jobs.size(), head_only, largest_gap, trims, drops, rebuilds, doubled, misses])

func _largest_gap(shapes: Array[Dictionary]) -> float:
	var last_end: float = 0.0
	var gap: float = 0.0
	for shape: Dictionary in shapes:
		gap = maxf(gap, float(shape["arc_from"]) - last_end)
		last_end = shape.get("arc_to", 0.0)
	return gap

func _check_geometry(shapes: Array[Dictionary], spans: PackedFloat64Array, zoom: float) -> void:
	var dash_index: int = 0
	for index: int in spans.size() / 2:
		var from: float = spans[index * 2]
		var to: float = spans[index * 2 + 1]
		if index > 0:
			_expect(absf((from - spans[index * 2 - 1]) / zoom - Style.DASH_GAP_PX) <= Style.DASH_GAP_TOLERANCE_PX + EPSILON, "Nominal dash rhythm")
		if dash_index >= shapes.size() - 1 or float(shapes[dash_index]["arc_from"]) >= to: continue
		var dash: Dictionary = shapes[dash_index]
		var length: float = (float(dash["arc_to"]) - float(dash["arc_from"])) / zoom
		_expect(float(dash["arc_from"]) >= from - EPSILON and float(dash["arc_to"]) <= to + EPSILON, "Trimming stays within each nominal dash")
		_expect(length > 0.0 and length <= Style.DASH_LENGTH_PX + EPSILON, "Dash length")
		if float(dash["arc_from"]) > from + EPSILON or float(dash["arc_to"]) < to - EPSILON:
			_expect(length >= Style.DASH_MIN_TRIMMED_PX - EPSILON, "Minimum trimmed length")
		_max_length = maxf(_max_length, length)
		var clearance: float = Arc.polygon_clearance(dash["polygon"], shapes[-1]["polygon"])
		_expect(clearance >= Style.DASH_HEAD_GAP_PX - EPSILON, "Head polygon clearance")
		_min_clearance = minf(_min_clearance, clearance)
		if dash_index > 0:
			var piece_clearance: float = Arc.polygon_clearance(dash["polygon"], shapes[dash_index - 1]["polygon"])
			_min_piece_clearance = minf(_min_piece_clearance, piece_clearance)
			_expect(piece_clearance >= Style.DASH_POLYGON_CLEARANCE_PX - EPSILON, "Adjacent polygon clearance")
		dash_index += 1
	_expect(dash_index == shapes.size() - 1, "Each rendered dash belongs to a nominal dash")

func _special_cases() -> void:
	var width: float = TILE_WIDTH
	_special("Burrow (7,6) to (2,2)", _project(Vector2(-5.0, -4.0), width))
	var start := Vector2(0.0, -width * 0.5 * Style.ARC_START_TILE_HEIGHT)
	for degree: float in [34.999, 35.0]:
		var angle: float = deg_to_rad(degree)
		_special("rising 30px %.3fdeg" % degree, start + Vector2(sin(angle), -cos(angle)) * SHORT_CHORD)

func _special(label: String, target: Vector2) -> void:
	var diagnostic: Dictionary
	var started: int = Time.get_ticks_usec()
	var shapes: Array[Dictionary] = Arc.build(Vector2.ZERO, target, 1.0, TILE_WIDTH * 0.5, DEFAULT_ZOOM, false, diagnostic)
	var elapsed: int = Time.get_ticks_usec() - started
	_check_geometry(shapes, diagnostic["spans"], DEFAULT_ZOOM)
	var clearance: float = INF
	var piece_clearance: float = INF
	for i: int in range(shapes.size() - 1):
		clearance = minf(clearance, Arc.polygon_clearance(shapes[i]["polygon"], shapes[-1]["polygon"]))
		if i > 0: piece_clearance = minf(piece_clearance, Arc.polygon_clearance(shapes[i]["polygon"], shapes[i - 1]["polygon"]))
	print("FEL89 E1 %s: dashes=%d first=%.3fpx largest_gap=%.3fpx head_clearance=%.6fpx piece_clearance=%.6fpx build=%.3fms" %
		[label, shapes.size() - 1, diagnostic["first"], diagnostic["largest_gap"], clearance, piece_clearance, elapsed / 1000.0])

func _fitted_heads() -> void:
	var input: String = OS.get_environment("FEL89_FITTED_WIDTHS")
	var fits: Variant = JSON.parse_string(FileAccess.get_file_as_string(input))
	_expect(fits is Array and fits.size() == 12, "Expected all twelve board framing fits")
	if not fits is Array: return
	var widths: Array[float]
	widths.append(TILE_WIDTH)
	for fit: Dictionary in fits:
		var width: float = fit["tile_width_px"]
		if not widths.has(width): widths.append(width)
	widths.sort()
	var maximum: float = Board.BOARD_MAX_NAVIGATION_ZOOM
	var minimum: float = Board.BOARD_MIN_NAVIGATION_ZOOM
	var zoom_steps: int = roundi((maximum - minimum) / FITTED_ZOOM_INCREMENT)
	var rows: Array[Dictionary]
	var long_arcs: Array[Dictionary]
	for base_width: float in widths:
		for step: int in zoom_steps + 1:
			var zoom: float = minimum + step * FITTED_ZOOM_INCREMENT
			for footprint: int in [1, 2]:
				rows.append(_fitted_row(base_width, zoom, footprint, long_arcs))
	# The narrow reviewer geometries exercise the reserve and suppressed footprint targets.
	for zoom: float in [minimum, DEFAULT_ZOOM, maximum]:
		var small: Array[Dictionary] = Arc.build(Vector2.ZERO, _project(Vector2(-1.0, -1.0), 48.0 * zoom), 1.0, 24.0 * zoom, zoom, false)
		_expect(small.size() == 1 or is_equal_approx(small[0]["arc_from"], Style.DASH_START_PX * zoom), "48 px reviewer arc reserves its source")
	_expect(_kind(Vector2i(4, 4), Vector2i(4, 4), 2).is_empty(), "Target under 2x2 footprint has no connector")
	var output: String = OS.get_environment("FEL89_GEOMETRY_OUTPUT")
	if not output.is_empty():
		DirAccess.make_dir_recursive_absolute(output)
		var report := FileAccess.open(output.path_join("fitted-heads.json"), FileAccess.WRITE)
		report.store_string(JSON.stringify({"reference_fits": fits, "rows": rows, "beyond_one_tile": long_arcs}, "	"))
	print("FEL89 E2 FITTED HEADS: %s (%d failures) widths=%d zooms=%d table_rows=%d beyond_one_tile=%d under_2x2=none" %
		["PASS" if _failures == 0 else "FAIL", _failures, widths.size(), zoom_steps + 1, rows.size(), long_arcs.size()])

func _fitted_row(base_width: float, zoom: float, footprint: int, long_arcs: Array[Dictionary]) -> Dictionary:
	var sweep: String = "board_2x2" if footprint == 2 else "board_1x1"
	var tile_height: float = base_width * zoom * 0.5
	var cache: Dictionary
	var count: int = 0
	var beyond: int = 0
	var jobs: Array[Array] = _jobs(sweep, zoom, base_width)
	for job: Array in jobs:
		var source: Vector2i = job[3]
		var target: Vector2i = job[4]
		var offset: Vector2i = target - source
		if not cache.has(offset):
			# The curve and clearances translate together. Count every position
			# pair using its relative footprint/target geometry.
			var center := Vector2.ONE * float(footprint) * 0.5
			var point := Vector2(offset) + Vector2.ONE * 0.5 - center
			var target_px: Vector2 = _project(point, base_width * zoom)
			var shapes: Array[Dictionary] = Arc.build(Vector2.ZERO, target_px, float(footprint), tile_height, zoom, false)
			_expect(shapes.size() == 1 or is_equal_approx(shapes[0]["arc_from"], Style.DASH_START_PX * zoom), "No floating dash at fitted width")
			cache[offset] = shapes.size() == 1
		if not cache[offset]: continue
		count += 1
		var nearest: Vector2i = target.clamp(source, source + Vector2i.ONE * (footprint - 1))
		var delta: Vector2i = (target - nearest).abs()
		if maxi(delta.x, delta.y) <= 1: continue
		beyond += 1
		var record: Dictionary = {"tile_width_px": base_width, "zoom": zoom, "footprint": footprint,
			"source": [source.x, source.y], "target": [target.x, target.y]}
		long_arcs.append(record)
		print("FEL89 E2 HEAD ONLY BEYOND ONE TILE: %s" % JSON.stringify(record))
	var row: Dictionary = {"tile_width_px": base_width, "zoom": zoom, "footprint": footprint,
		"arcs": jobs.size(), "head_only": count, "beyond_one_tile": beyond}
	print("FEL89 E2 width=%.6fpx zoom=%.2f footprint=%dx%d arcs=%d head_only=%d beyond_one_tile=%d" %
		[base_width, zoom, footprint, footprint, jobs.size(), count, beyond])
	return row

func _public_record(record: Dictionary) -> Dictionary:
	var public: Dictionary = record.duplicate(false)
	public.erase("job")
	return public

func _write_exceptions() -> void:
	var output: String = OS.get_environment("FEL89_GEOMETRY_OUTPUT")
	if output.is_empty(): return
	DirAccess.make_dir_recursive_absolute(output)
	var result := FileAccess.open(output.path_join("remaining.json"), FileAccess.WRITE)
	result.store_string(JSON.stringify(_missing.map(_public_record), "\t"))
	var path: String = OS.get_environment("FEL89_ROUND0_ARC")
	if _missing.is_empty() or path.is_empty(): return
	var round0: GDScript = load(path)
	_missing.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["gap_px"]) > float(b["gap_px"]))
	for i: int in mini(REPORTED_CROPS, _missing.size()):
		var record: Dictionary = _missing[i]
		var job: Array = record["job"]
		var zoom: float = record["zoom"]
		var tile_height: float = TILE_WIDTH * zoom * 0.5
		var old: Array[Dictionary] = round0.build(job[0], job[1], job[2], tile_height, zoom, false)
		var current: Array[Dictionary] = Arc.build(job[0], job[1], job[2], tile_height, zoom, false)
		var crop: String = output.path_join("worst_%02d.png" % (i + 1))
		var lift: float = tile_height * (Style.ARC_START_TILE_HEIGHT + Style.ARC_FOOTPRINT_LIFT * (float(job[2]) - 1.0))
		var source: Vector2 = job[0] - Vector2(0, lift)
		_expect(_crop(source, old, current, crop), "Write the pair of headless stroke crops")
		print("FEL89 D1 CROP %s %s" % [crop, JSON.stringify(_public_record(record))])

func _crop(source: Vector2, old: Array[Dictionary], current: Array[Dictionary], path: String) -> bool:
	var bounds := Rect2(source, Vector2.ZERO)
	for shapes: Array[Dictionary] in [old, current]:
		for shape: Dictionary in shapes:
			for vertex: Vector2 in shape["polygon"]: bounds = bounds.expand(vertex)
	bounds = bounds.grow(CROP_PADDING)
	var width: int = ceili(bounds.size.x)
	var height: int = ceili(bounds.size.y)
	var svg: String = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">' % [width * 2 + 1, height]
	svg += '<rect width="100%%" height="100%%" fill="#%s"/>' % Palette.THREAT_INK.to_html(false)
	svg += '<path d="M %d 0 v %d" stroke="#%s"/>' % [width, height, Palette.THREAT_RIM.to_html(false)]
	svg += _plot(old, -bounds.position, source)
	svg += _plot(current, Vector2(width + 1, 0) - bounds.position, source)
	var image := Image.new()
	return image.load_svg_from_string(svg + "</svg>") == OK and image.save_png(path) == OK

func _plot(shapes: Array[Dictionary], offset: Vector2, source: Vector2) -> String:
	var svg: String = '<circle cx="%f" cy="%f" r="2" fill="white"/>' % [source.x + offset.x, source.y + offset.y]
	for shape: Dictionary in shapes:
		var points := PackedStringArray()
		for point: Vector2 in shape["polygon"]:
			points.append("%.3f,%.3f" % [point.x + offset.x, point.y + offset.y])
		svg += '<polygon points="%s" fill="#%s"/>' % [" ".join(points), Palette.THREAT_RIM.to_html(false)]
	return svg

func _expect(ok: bool, label: String) -> void:
	if ok: return
	_failures += 1
	push_error(label)
