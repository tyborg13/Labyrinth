extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Art = preload("res://scripts/combat_art_treatment.gd")
const Cache = preload("res://scripts/board_prop_command_cache.gd")
const Sources = preload("res://scripts/board_occlusion_sources.gd")
const Silhouettes = preload("res://scripts/board_occlusion_silhouettes.gd")
const Outcomes = preload("res://tests/suites/combat_outcome_feedback_suite.gd")
const TEST_BOARD_SIZE := Vector2(960, 680)
const TILE := Vector2i(2, 2)
const OUTCROP := {"id": "test_outcrop", "kind": "crag_outcrop", "pos": TILE, "hp": 3, "max_hp": 3}
const FEEDBACK := [{"kind": "terrain_created", "terrain_id": "test_outcrop"}]

var _checks: int
var _failures: int

class Recorder extends Cache:
	func paint(_board: Control, _slot: String, _inputs: Array, build: Callable) -> void:
		commands.clear()
		recording = true
		build.call()
		recording = false

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	Outcomes.run(_expect)
	print("FEL66 OUTCOME FEEDBACK: %s checks=%d failures=%d" % [_verdict(), _checks, _failures])
	var board := Board.new()
	board.size = TEST_BOARD_SIZE
	board._load_loot_and_terrain_assets()
	board._art_treatment = Art.new()
	var recorder := Recorder.new()
	board._prop_command_cache = recorder
	var texture: Texture2D = board._terrain_textures.get("crag_outcrop")
	_expect(texture != null and texture.get_size() == Vector2(255, 255), "Live Outcrop loads the approved canvas")
	if texture != null:
		_test_paint(board, texture, recorder)
		_test_occlusion(board, texture)
		_test_destruction(board, texture, recorder)
	board.free()
	print("FEL66 FOCUSED: %s checks=%d failures=%d" % [_verdict(), _checks, _failures])
	quit(0 if _failures == 0 else 1)

func _test_paint(board: Control, texture: Texture2D, recorder: Recorder) -> void:
	var canvas: Rect2 = board._terrain_rect_for_tile(TILE, texture, "crag_outcrop")
	var scale_per_pixel: float = board._tile_width() / 248.0
	var center: Vector2 = board._tile_center(TILE)
	_expect(canvas.size.is_equal_approx(Vector2(255, 255) * scale_per_pixel), "Canvas uses the authored source-pixel scale")
	_expect((canvas.position + Vector2(128.0, 190.4) * scale_per_pixel).is_equal_approx(center), "Footprint guide is centered on the tile")
	var bars: Array[Dictionary]
	board._append_terrain_health_bar_entry(bars, OUTCROP)
	_expect(bars.size() == 1 and bars[0]["rect"] == canvas, "Terrain Health uses the shared canvas")
	board.presentation = {"surface_feedback_events": FEEDBACK, "surface_feedback_progress": 0.0}
	board._draw_terrain_object(OUTCROP)
	var shadow: Array = recorder.commands.duplicate(true)
	_expect(shadow.size() == 2 and _paint_command(shadow, texture).is_empty(), "The full ground shadow alone is drawn at zero rise")
	board.presentation["surface_feedback_progress"] = 0.425
	board._draw_terrain_object(OUTCROP)
	_expect(recorder.commands.size() == 3 and recorder.commands.slice(0, 2) == shadow, "Shadow is planted during the rise")
	var paint: Array = _paint_command(recorder.commands, texture)
	_test_region_command(paint, canvas, scale_per_pixel, 103.0)
	if not paint.is_empty(): _expect(is_equal_approx((paint[2] as PackedColorArray)[0].a, 1.0), "Rising paint keeps full opacity")
	board.presentation["reduced_motion"] = true
	board._draw_terrain_object(OUTCROP)
	_test_region_command(_paint_command(recorder.commands, texture), canvas, scale_per_pixel, 206.0)
	var tooltip_rows: Array = board.get("_tooltip_regions")
	_expect(not tooltip_rows.is_empty() and tooltip_rows[-1]["rect"] == canvas.grow(4.0), "Outcrop tooltip registers the shared canvas")
	board.presentation = {}

func _test_region_command(paint: Array, canvas: Rect2, scale_per_pixel: float, height: float) -> void:
	_expect(not paint.is_empty(), "Outcrop submits a treated texture quad")
	if paint.is_empty(): return
	var points: PackedVector2Array = paint[1]
	var uvs: PackedVector2Array = paint[3]
	var canvas_bottom: float = canvas.position.y + 246.0 * scale_per_pixel
	_expect(is_equal_approx(points[2].y, canvas_bottom), "Visible texture stays planted at canvas row 246")
	_expect(is_equal_approx(points[2].y - points[0].y, height * scale_per_pixel), "Visible height equals the source rows at hero density")
	_expect(is_equal_approx(uvs[0].x, Art.UV_LANE * Art.PROP), "Paint uses the PROP shader lane")
	_expect(is_equal_approx(uvs[0].y * 255.0, 40.0) and is_equal_approx(uvs[2].y * 255.0, 40.0 + height),
		"Paint samples from the approved art top to the emergence cutoff")

func _test_occlusion(board: Control, texture: Texture2D) -> void:
	var overlay := Silhouettes.new()
	overlay.board = board
	var canvas: Rect2 = board._terrain_rect_for_tile(TILE, texture, "crag_outcrop")
	var source := {"kind": "terrain", "tile": TILE, "data": OUTCROP, "rect": canvas, "mask_texture": texture, "object_xray": true}
	var sources: Array[Dictionary] = [source]
	board.presentation = {"surface_feedback_events": FEEDBACK, "surface_feedback_progress": 0.425}
	var mask: Dictionary = Sources.static_content_geometry(board, source, overlay.alpha_masks)
	var masks: Array[Dictionary] = overlay._fill_sources(sources)
	_expect(mask["mask_region"] == Rect2i(0, 40, 255, 103), "Static alpha uses the same half-rise source rows")
	_expect(not mask["mask"].is_empty() and mask["mask"]["texture"] == texture, "Static mask samples the shipped texture")
	_expect(masks.size() == 1 and masks[0]["rect"] == mask["rect"] and is_equal_approx(masks[0]["min_alpha"], 0.58),
		"Live x-ray atlas uses the clipped rect and the 0.58 foreground reveal floor")
	if masks.size() == 1:
		var atlas: Image = overlay.get("_fill_atlas").get_image()
		var actual: Image = atlas.get_region(masks[0]["region"])
		var expected: Image = texture.get_image().get_region(mask["mask_region"])
		expected.convert(Image.FORMAT_RGBA8)
		_expect(actual.get_data() == expected.get_data(), "Checker atlas copies approved clipped alpha")
		var rim: Dictionary = masks[0]["coverage_source"].get("object_xray_draw", {})
		_expect(rim.get("rect") == mask["rect"] and rim.get("texture") is AtlasTexture
			and rim["texture"].region == Rect2(masks[0]["region"]), "Breakable x-ray subject uses that same cropped texture alpha")
	board.presentation["surface_feedback_progress"] = 0.0
	_expect(overlay._fill_sources(sources).is_empty(), "A fully buried Outcrop contributes no occluder")
	var sinking: Dictionary = source.merged({"data": OUTCROP.merged({"destruction_progress": 0.4 * sqrt(0.5)}, true)}, true)
	var sink: Dictionary = Sources.static_content_geometry(board, sinking, overlay.alpha_masks)
	_expect(sink["rect"] == mask["rect"] and sink["mask_region"] == mask["mask_region"], "Sinking and rising share the same clipped alpha geometry")
	_expect(Sources.procedural_mask(board, {"kind": "crag_outcrop"}).is_empty(), "Outcrop has no procedural mask")
	var spire: Dictionary = Sources.procedural_mask(board, {"kind": "dragon_spire", "tile": TILE, "width": board._tile_width(), "rise": 1.0})
	_expect(not spire.is_empty(), "Dragon spire retains the procedural mask")
	board.presentation = {}
	overlay.free()

func _test_destruction(board: Control, texture: Texture2D, recorder: Recorder) -> void:
	_expect(board._terrain_destruction_texture(OUTCROP) == texture, "Outcrop destruction uses the standing texture")
	var canvas: Rect2 = board._terrain_rect_for_tile(TILE, texture, "crag_outcrop")
	var scale_per_pixel: float = board._tile_width() / 248.0
	var standing_shadow: Array
	var phases := {0.0: 206.0, 0.1: 193.0, 0.2: 155.0, 0.3: 90.0, 0.3999: 1.0, 0.4: 0.0, 0.7: 0.0, 1.0: 0.0}
	var source := {"kind": "terrain", "tile": TILE, "rect": canvas, "mask_texture": texture}
	var alpha := preload("res://scripts/board_occlusion_alpha.gd").new()
	for progress: float in phases:
		var destroying: Dictionary = OUTCROP.merged({"destruction_progress": progress}, true)
		recorder.commands.clear()
		recorder.recording = true
		board._draw_terrain_destruction(destroying)
		recorder.recording = false
		var paint: Array = _paint_command(recorder.commands, texture)
		var height: float = phases[progress]
		var mask: Dictionary = Sources.static_content_geometry(board, source.merged({"data": destroying}), alpha)
		_expect((mask["mask_region"] as Rect2i).size.y == int(height), "Sink mask follows the sampled source rows")
		if height > 0.0:
			_test_region_command(paint, canvas, scale_per_pixel, height)
			if not paint.is_empty(): _expect(is_equal_approx((paint[2] as PackedColorArray)[0].a, 1.0), "Sinking paint has no destruction fade")
			var shadow: Array = recorder.commands.slice(0, 2)
			if progress == 0.0: standing_shadow = shadow
			_expect(shadow.size() == 2 and shadow == standing_shadow, "The full ground shadow persists while the collapse still draws paint")
		else:
			_expect(recorder.commands.is_empty() and mask["mask"].is_empty(), "The zero-height collapse leaves no painted rows, mask or shadow")

func _paint_command(commands: Array, texture: Texture2D) -> Array:
	for command: Array in commands:
		if command[0] == "polygon" and command[4] == texture: return command
	return []

func _expect(ok: bool, message: String) -> void:
	_checks += 1
	if ok: return
	_failures += 1
	printerr("FEL66 FAIL " + message)

func _verdict() -> String:
	return "PASS" if _failures == 0 else "FAIL"
