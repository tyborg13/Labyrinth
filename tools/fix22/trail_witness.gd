extends RefCounted
## Read the submitted trail and the independently rendered hand socket.

const EnemyTrail = preload("res://scripts/enemy_strike_trail.gd")
const Points = preload("res://scripts/enemy_strike_points.gd")
const Trail = preload("res://scripts/strike_trail_fx.gd")
const SIZE := Vector2i(1920, 1080)
const STAGES := ["window_start", "mid", "contact", "window_end"]
const SCREEN_TOLERANCE_PX := 0.25
const PHASE_EPSILON := 0.000001

var frames: Array[Dictionary]
var selected: Dictionary
var images: Dictionary
var _previous := -1.0

func observe(board: Control, effect: Dictionary, progress: float, native: bool) -> void:
	if is_equal_approx(progress, _previous): return
	_previous = progress
	var painter: Control = board.get("_effects_render_layer")
	var light: Node2D = painter.get("_strike_trail_layer")
	var trail: RefCounted = painter.get("_enemy_strike_trail")
	var resolved: Dictionary = trail.resolved
	if not is_instance_valid(light) or not resolved.has("visual_progress"): return
	var source: Dictionary = EnemyTrail.actor(board, effect)
	var renderer: Node = board.unit_cutout_renderer(source)
	if not is_instance_valid(renderer): return
	var canvas: Transform2D = light.get_global_transform_with_canvas()
	var window: Vector2 = resolved["window"]
	var visual: float = resolved["visual_progress"]
	var row := {"effect_progress": progress, "visual_progress": visual, "window": _xy(window),
		"kind": resolved["kind"], "facing": renderer.facing, "mirrored": renderer.mirrored,
		"resolved_fallback": resolved.get("fallback", false), "sample_builds": trail.sample_build_count,
		"drawn": light.drawn_submission_revision == light.submission_revision}
	var tip: Vector2 = resolved.get("live_tip", Vector2.INF)
	if source["type"] == "veilbound_acolyte" and tip.is_finite():
		_measure_hand(board, effect, source, renderer, canvas, tip, row)
	for batch: Dictionary in light.get("_batches"):
		if batch["shape"] == "crescent":
			var points: PackedVector2Array = batch["points"]
			row["crescent_tip"] = _xy(canvas * points[-1])
			row["crescent_start"] = _xy(canvas * points[0])
			if row.has("expected_tip"):
				row["crescent_tip_error_px"] = (canvas * points[-1]).distance_to(_vector(row["expected_tip"]))
			row["crescent_alpha"] = batch["alpha"]
		elif batch["shape"] == "glint":
			row["glint"] = _xy(canvas * (batch["point"] as Vector2))
	frames.append(row)
	if visual + PHASE_EPSILON < window.x or visual - PHASE_EPSILON > window.y: return
	var midpoint: float = lerpf(window.x, Trail.CONTACT, 0.5)
	var targets := {"window_start": window.x, "mid": midpoint, "contact": Trail.CONTACT, "window_end": window.y}
	for stage: String in STAGES:
		if stage in ["window_start", "mid"] and visual >= Trail.CONTACT - PHASE_EPSILON: continue
		if stage == "contact" and not is_equal_approx(visual, Trail.CONTACT): continue
		if stage == "window_end" and visual <= Trail.CONTACT + PHASE_EPSILON: continue
		var distance: float = absf(visual - float(targets[stage]))
		if selected.has(stage) and distance >= float(selected[stage]["distance"]): continue
		selected[stage] = {"target_visual_progress": targets[stage], "distance": distance, "frame": row}
		if native: images[stage] = board.get_viewport().get_texture().get_image()

func has_all_stages(enemy: String) -> bool:
	for stage: String in STAGES:
		if selected.has(stage): continue
		printerr("FIX22 no matching %s frame for %s" % [stage, enemy])
		return false
	return true

func save_images(directory: String, enemy: String) -> bool:
	var passed: bool = true
	for stage: String in STAGES:
		var image: Image = images.get(stage)
		var path: String = directory.path_join(enemy + "_" + stage + ".png")
		if image != null and image.get_size() == SIZE and image.save_png(path) == OK: continue
		printerr("FIX22 could not save a 1920x1080 frame at " + path)
		passed = false
	return passed

static func _measure_hand(board: Control, effect: Dictionary, source: Dictionary, renderer: Node,
		canvas: Transform2D, tip: Vector2, row: Dictionary) -> void:
	var rig: Node2D = renderer.rigs[renderer.facing]
	var bone: Node2D = rig.bones["strike_hand"]
	var padded: Rect2 = board.call("_unit_texture_draw_rect", source, board.call("_unit_center", source))
	var scale: Vector2 = padded.size / Vector2(renderer.CANVAS_SIZE)
	var hand: Vector2 = canvas * (padded.position + bone.global_position * scale)
	var expected: Vector2 = hand
	var peak: float = Trail.sampled_contact(Points.contact(effect), board.presentation["effect_frame_count"])
	if is_equal_approx(row["visual_progress"], Trail.CONTACT) and row["effect_progress"] > peak + PHASE_EPSILON:
		# When playback skips contact, compare against the authored socket.
		var direction: Vector2i = effect["to"] - effect["from"]
		var socket: Vector2 = renderer.release_source_socket(direction, false)
		expected = canvas * (padded.position + (socket + renderer.SOURCE_OFFSET) * scale)
	row["hand"] = _xy(hand)
	row["expected_tip"] = _xy(expected)
	row["sample_tip"] = _xy(canvas * tip)
	row["sample_on_hand"] = (canvas * tip).distance_to(expected) <= SCREEN_TOLERANCE_PX

static func _xy(point: Vector2) -> Array:
	return [point.x, point.y]

static func _vector(point: Array) -> Vector2:
	return Vector2(point[0], point[1])
