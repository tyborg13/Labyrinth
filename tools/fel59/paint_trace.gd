extends RefCounted
## Observe the production paint commands in a probe process, including with the dummy renderer.

const BOARD := "res://scripts/combat_board_view.gd"
const OCCLUSION := "res://scripts/board_occlusion_silhouettes.gd"
const TRACE := 'preload("res://tools/fel59/paint_trace.gd")'

static var bars: Dictionary = {}
static var redraws: Dictionary = {}

static func install() -> bool:
	var variant_dir: String = OS.get_environment("FEL59_BASELINE_SOURCES")
	var board: GDScript = load(BOARD)
	var code: String = _source(board, variant_dir)
	code = _hook(code, "\t\tdraw_texture_rect(frame_texture, rect, false, Color(1.0, 1.0, 1.0, bar_alpha))",
		"\t\t" + TRACE + ".bar_frame(unit, bar_alpha, rect, display_hp, ghost)")
	# The unindented draw_string submission after the outline loop is the number's fill.
	code = _hook(code, "\tdraw_string(\n\t\tfont,\n\t\ttext_baseline,\n\t\thp_text,",
		"\t" + TRACE + ".bar_text(unit, hp_text, text_color, alpha)")
	code = _hook(code, "\tvar current_hp: float = float(unit.get(\"hp\", 0))",
		"\t" + TRACE + ".preview(unit)")
	if code.is_empty() or not _reload(board, code): return false
	var overlay: GDScript = load(OCCLUSION)
	code = _source(overlay, variant_dir)
	var alpha_indent: String = "\t" if code.contains("\nfunc _set_rim_alpha(") else "\t\t\t"
	code = _hook(code, alpha_indent + '(entry["sprite"] as Sprite2D).self_modulate.a = alpha',
		alpha_indent + TRACE + ".redraw()")
	code = _hook(code, "\tpose_updates += 1", "\t" + TRACE + ".redraw()")
	code = _hook(code, '\t\t\t(entries[key]["sprite"] as Sprite2D).visible = false', "\t\t\t" + TRACE + ".redraw()")
	code = _hook(code, "\t\tentries.erase(key)", "\t\t" + TRACE + ".redraw()")
	code = _hook(code, "\tfloor_painter.queue_redraw()", "\t" + TRACE + ".redraw()")
	code = _hook(code, '\tpainter.queue_redraw()\n\tvar floor_painter: Control = screen["floor"]',
		"\t" + TRACE + ".redraw()")
	if code.is_empty() or not _reload(overlay, code): return false
	var clock: GDScript = load("res://scripts/presentation_clock.gd")
	var fps: int = int(OS.get_environment("FEL59_FPS"))
	code = clock.source_code.replace("_read_movie_fps() if not Engine.get_write_movie_path().is_empty() else 0", str(fps))
	code = code.replace("if Engine.get_write_movie_path().is_empty():", "if _movie_fps == 0:")
	# Keep the movie clock, rounding each increment to whole microseconds
	# so differing boot lengths cannot move a timestamp across a frame tie.
	code = code.replace("_scaled_usec += delta * scale * 1000000.0", "_scaled_usec += roundf(delta * scale * 1000000.0)")
	code = code.replace("_unscaled_usec += delta * 1000000.0", "_unscaled_usec += roundf(delta * 1000000.0)")
	if not _reload(clock, code): return false
	var pacing: GDScript = load("res://scripts/combat_pacing.gd")
	code = pacing.source_code.replace("if not Engine.get_write_movie_path().is_empty():", "if true:")
	code = code.replace("_clock_usec += _movie_clock.advance(Engine.get_process_frames(), delta, Engine.time_scale, is_inside_tree() and get_tree().paused)",
		"_clock_usec += roundf(_movie_clock.advance(Engine.get_process_frames(), delta, Engine.time_scale, is_inside_tree() and get_tree().paused))")
	return _reload(pacing, code)

static func _source(script: GDScript, variant_dir: String) -> String:
	return script.source_code if variant_dir.is_empty() else FileAccess.get_file_as_string(
		variant_dir.path_join(script.resource_path.get_file()))

static func _hook(source: String, anchor: String, code: String) -> String:
	if source.count(anchor) != 1:
		printerr("FEL59 missing unique instrumentation anchor: ", anchor)
		return ""
	return source.replace(anchor, code + "\n" + anchor)

static func _reload(script: GDScript, code: String) -> bool:
	script.source_code = code
	return script.reload() == OK

static func _bar(unit: Dictionary) -> Dictionary:
	var frame: int = Engine.get_process_frames()
	if not bars.has(frame): bars[frame] = {}
	var id: String = unit["key"]
	if not bars[frame].has(id):
		bars[frame][id] = {"dying": unit.get("death_animation", false), "arrival": unit.get("arrival_animation", false),
			"type": unit["type"], "hp": unit["hp"]}
	return bars[frame][id]

static func bar_frame(unit: Dictionary, alpha: float, rect: Rect2, display_hp: int, ghost: Dictionary) -> void:
	var bar: Dictionary = _bar(unit)
	bar["frame_alpha"] = alpha
	bar["rect"] = str(rect)
	bar["fill_hp"] = display_hp
	bar["ghost"] = [str(ghost.get("ghost_range", Vector2.ZERO)), str(ghost.get("heal_range", Vector2.ZERO)), ghost.get("heal_flash", 0.0)]

static func bar_text(unit: Dictionary, text: String, color: Color, outline_alpha: float) -> void:
	_bar(unit)["text"] = [text, color.to_html(), color.a, outline_alpha]

static func preview(unit: Dictionary) -> void:
	_bar(unit)["preview"] = true

static func redraw() -> void:
	# Count render-dirty frames once when multiple retained canvas items change.
	redraws[Engine.get_process_frames()] = true
