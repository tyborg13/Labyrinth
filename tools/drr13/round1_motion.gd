extends "res://tools/drr01/fight.gd"
## Exercise the resolved tile callback and compare its submitted pose at arrival.

const BoardGeometry = preload("res://tools/drr05/geometry.gd")
const StrikePoints = preload("res://scripts/enemy_strike_points.gd")
const StrikeLive = preload("res://scripts/enemy_strike_live.gd")
const StrikeTrail = preload("res://scripts/strike_trail_fx.gd")
const Facing = preload("res://scripts/enemy_cutout_facing.gd")
const OLD_ZEKARION_SCALE := 1.92
const OLD_ZEKARION_CYCLE_PX := 100.0
const OLD_ZEKARION_CYCLE_SECONDS := 0.76
const OLD_THAROKH_SCALE := 1.78
const OLD_THAROKH_CYCLE_PX := 60.0 / 0.76
const OLD_THAROKH_CYCLE_SECONDS := 0.66
const ZOOM_FACTOR := 1.2
const CONTACT_EPSILON := 0.001

var _dragon: String
var _walk_finished: bool
var _size_feedback: bool


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dragon = _arg(args, "--dragon")
	_size_feedback = args.has("--size-feedback")
	var fixture: String = _arg(args, "--fixture")
	if _dragon not in ["tharokh", "zekarion"] or fixture.is_empty():
		_fail("Supply --dragon and its verified --fixture")
		return
	_dry = true
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Progression.set_run_storage_path(fixture.path_join("current_run.save"))
	Progression.set_storage_path(fixture.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr13-round1.save")
	Progression.set_storage_path("user://drr13-round1-profile.json")
	if _base.get("dragon_inspection", {}).get("id") != _dragon or not await _mount(_base):
		_fail("Encounter did not mount")
		return
	var board: Control = _scene.get("board_view")
	var state: Dictionary = _scene.get("_combat_state")
	if _dragon == "tharokh" and not _strike_origins(board):
		return
	var directions: Array[Vector2i]
	directions.assign([Vector2i.UP] if _dragon == "tharokh" and not _size_feedback else [Vector2i.DOWN, Vector2i.UP])
	if _dragon == "tharokh" and _size_feedback:
		directions.append(Vector2i.LEFT)
	for delta: Vector2i in directions:
		if not await _compare_walks(board, state, delta):
			return
	print("DRR13 ROUND1 MOTION %s PASS" % _dragon)
	quit()


func _renderer() -> Node:
	var board: Control = _scene.get("board_view")
	var actor: Dictionary = BoardGeometry.unit(board, _dragon)
	return null if actor.is_empty() else board.call("unit_cutout_renderer", actor)


func _strike_origins(board: Control) -> bool:
	var actor: Dictionary = BoardGeometry.unit(board, _dragon)
	var renderer: Node = _renderer()
	for delta: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT]:
		var mode: Dictionary = Facing.direction_for_delta(delta)
		var view: String = mode["facing"]
		var label: String = "mirrored_rear" if mode["mirrored"] else view
		var from: Vector2i = actor["pos"]
		var effect: Dictionary = {"kind": "aoe", "action_type": "aoe", "enemy_type": _dragon,
			"intent_id": "worldspine_claw", "from": from, "to": from + delta}
		var contact: float = StrikePoints.contact(effect)
		var spec: Dictionary = StrikePoints.settings(_dragon, effect)
		renderer.present({"clip": "attack", "action": "claw", "direction": delta,
			"contact": contact, "phase": contact}, false)
		var samples: Array[Dictionary] = StrikePoints.samples(renderer, actor, effect, delta, spec, contact)
		var sample: Dictionary = StrikeTrail.sample_at(samples, contact)
		var body: Rect2 = StrikeLive.body_rect(board, actor, renderer)
		var point: Vector2 = StrikeLive.project_point(sample["tip"], body)
		var rig: Node2D = renderer.rigs[view]
		var swinging: String = "claw_fore_far" if view == "rear" else "claw_fore_near"
		var planted: String = "claw_fore_near" if view == "rear" else "claw_fore_far"
		var swing_distance: float = _paint_distance(rig, view, swinging, body, point)
		var plant_distance: float = _paint_distance(rig, view, planted, body, point)
		var live: Dictionary = StrikePoints.live_sample(renderer, spec, contact)
		var live_error: float = point.distance_to(StrikeLive.project_point(live["tip"], body))
		var passed: bool = swing_distance <= CONTACT_EPSILON and plant_distance > swing_distance and live_error <= CONTACT_EPSILON
		print("DRR13 R1 STRIKE %s contact=%.6f origin_px=(%.6f,%.6f) swinging=%s distance_px=%.6f planted_px=%.6f live_error_px=%.6f %s" %
			[label, contact, point.x, point.y, swinging, swing_distance, plant_distance, live_error, "PASS" if passed else "FAIL"])
		if not passed:
			_fail("Worldspine Claw origin missed its swinging paint")
			return false
	return true


func _paint_distance(rig: Node2D, view: String, name: String, body: Rect2, point: Vector2) -> float:
	var layout: Dictionary = rig.layout
	var bone: Bone2D = rig.bones[name]
	var bone_bind: Array = layout["joints"][name]["position"]
	var projected: Vector2 = (point - body.position) * 255.0 / body.size + Vector2(128, 128)
	var local: Vector2 = bone.to_local(projected) + Vector2(float(bone_bind[0]), float(bone_bind[1]))
	for part: Dictionary in layout["parts"]:
		if part["name"] != name:
			continue
		var origin: Array = part["offset"]
		var image: Image = Image.load_from_file("res://assets/units/tharokh_cutout/" + part["file"])
		var texel: Vector2 = local - Vector2(float(origin[0]), float(origin[1]))
		var distance: float = INF
		for y: int in image.get_height():
			for x: int in image.get_width():
				if image.get_pixel(x, y).a <= 0.0:
					continue
				var corner := Vector2(x, y)
				distance = minf(distance, texel.distance_to(texel.clamp(corner, corner + Vector2.ONE)))
		return distance * body.size.x / 255.0
	return INF


func _compare_walks(board: Control, state: Dictionary, delta: Vector2i) -> bool:
	var normal: Dictionary = await _walk(board, state, delta, 0.0)
	if normal.is_empty():
		_fail("The resolved walk did not submit its arrival pose")
		return false
	var facing: String = normal["facing"]
	var view: String = "mirrored_rear" if normal["mirrored"] and facing == "rear" else facing
	var phase: float = normal["phase"]
	var approved_clock: bool = true
	if _dragon == "zekarion" or _size_feedback:
		approved_clock = normal["frames"] == normal["old_frames"] and normal["usec"] == normal["old_usec"]
		print("DRR13 R1 PACE %s %s frames=%d old_frames=%d duration_s=%.6f old_duration_s=%.6f %s" %
			[_dragon, view, normal["frames"], normal["old_frames"], normal["usec"] / 1000000.0, normal["old_usec"] / 1000000.0,
			"PASS" if approved_clock else "FAIL"])
	var limits: Dictionary = board.call("navigation_snapshot")
	var targets: Array[float]
	targets.assign([limits["min_zoom"], limits["max_zoom"]] if _size_feedback else [float(limits["zoom"]) * ZOOM_FACTOR])
	for target: float in targets:
		var zoomed: Dictionary = await _walk(board, state, delta, target)
		if zoomed.is_empty():
			_fail("The zoomed walk did not submit its arrival pose")
			return false
		var end_ok: bool = absf(phase - float(zoomed["phase"])) <= CONTACT_EPSILON
		var zoom_ok: bool = not is_equal_approx(zoomed["zoom_ratio"], 1.0) and zoomed["zoom_progress"] >= 0.5 and zoomed["zoom_progress"] < 0.6
		var planted: bool = normal["drift"] <= CONTACT_EPSILON and normal["plant_samples"] > 0
		var same_clock: bool = normal["usec"] == zoomed["usec"]
		var finite_cycle: bool = _dragon == "tharokh" or facing == "front"
		var passed: bool = end_ok and zoom_ok and planted and same_clock and approved_clock and (not finite_cycle or phase <= CONTACT_EPSILON)
		print("DRR13 R1 WALK %s %s zoom_at=%.6f zoom_ratio=%.6f arrival=%.6f no_zoom_arrival=%.6f plant_drift_px=%.6f plant_samples=%d %s" %
			[_dragon, view, zoomed["zoom_progress"], zoomed["zoom_ratio"], zoomed["phase"], phase,
			normal["drift"], normal["plant_samples"], "PASS" if passed else "FAIL"])
		if not passed:
			_fail("Resolved walk clock, support or zoom mismatch")
			return false
	return true


func _walk(board: Control, state: Dictionary, delta: Vector2i, zoom_target: float) -> Dictionary:
	board.call("reset_navigation")
	_scene.call("_render_board_state", state, {})
	var actor: Dictionary = BoardGeometry.unit(board, _dragon)
	var origin: Vector2i = actor["pos"]
	var start: Vector2 = board.call("world_position_for_unit_origin", actor, origin)
	var end: Vector2 = board.call("world_position_for_unit_origin", actor, origin + delta)
	var scale: float = board.call("source_pixel_scale_for_type", _dragon)
	var source_distance: float = start.distance_to(end) / scale
	var pacing: Node = _scene.get("_combat_pacing")
	pacing.enemies_active = true
	var actor_key: String = actor["key"]
	var path: Array[Vector2i]
	path.assign([origin, origin + delta])
	_scene.set("_runtime_performance_instrumentation_enabled", true)
	_scene.set("_runtime_animation_clock_stats", {})
	_walk_finished = false
	_drive_stride(state, actor_key, path)
	var initial_zoom: float = board.get("_navigation_zoom")
	var zoom_progress: float = 0.0
	var prior: Dictionary = {}
	var drift: float = 0.0
	var samples: int = 0
	for index: int in WAIT_FRAMES:
		await _frame()
		var snapshot: Dictionary = _snapshot()
		if snapshot.get("clip") == "walk":
			var world: Vector2 = board.presentation["unit_world_positions"][actor_key]
			var progress: float = (world - start).dot(end - start) / (end - start).length_squared()
			if zoom_target > 0.0 and zoom_progress == 0.0 and progress >= 0.5:
				zoom_progress = progress
				board.call("set_navigation_zoom", zoom_target)
			if zoom_target == 0.0:
				drift = maxf(drift, _plant_drift(board, actor, snapshot, prior))
				samples += 1
		if _walk_finished:
			var stats: Dictionary = _scene.get("_runtime_animation_clock_stats")
			var old_frames: Array[int]
			var old_scale: float = OLD_THAROKH_SCALE if _dragon == "tharokh" else OLD_ZEKARION_SCALE
			var old_travel: float = OLD_THAROKH_CYCLE_PX if _dragon == "tharokh" else OLD_ZEKARION_CYCLE_PX
			var old_seconds: float = OLD_THAROKH_CYCLE_SECONDS if _dragon == "tharokh" else OLD_ZEKARION_CYCLE_SECONDS
			var legacy_source_distance: float = source_distance * board.call("_unit_art_scale", actor) / old_scale
			old_frames.assign([roundi(legacy_source_distance / old_travel * old_seconds * FPS)])
			var old_frame_seconds: float = pacing.walk_frame_seconds(actor_key, old_frames, 1.0 / FPS)
			return {"facing": snapshot["facing"], "mirrored": snapshot["mirrored"], "phase": snapshot["phase"], "drift": drift, "plant_samples": samples,
				"zoom_ratio": float(board.get("_navigation_zoom")) / initial_zoom, "zoom_progress": zoom_progress,
				"frames": stats["authored_frames"], "usec": stats["authored_duration_usec"],
				"old_frames": old_frames[0], "old_usec": old_frames[0] * roundi(old_frame_seconds * 1000000.0)} 				if snapshot.get("clip") == "walk" and stats.get("run_count") == 1 else {}
	return {}


func _drive_stride(state: Dictionary, key: String, path: Array[Vector2i]) -> void:
	await _scene.call("_animate_actor_along_path", state, key, path, {})
	_walk_finished = true


func _plant_drift(board: Control, actor: Dictionary, snapshot: Dictionary, prior: Dictionary) -> float:
	var renderer: Node = _renderer()
	var view: String = snapshot["facing"]
	var rig: Node2D = renderer.rigs[view]
	var motion: Script = renderer.get_script().get_script_constant_map()["Motion"]
	var parts: Array = motion.get_script_constant_map()["FEET"] if _dragon == "zekarion" else 		["claw_fore_near", "claw_fore_far", "claw_hind_near", "claw_hind_far"]
	var rect: Rect2 = board.call("_unit_texture_draw_rect", actor, board.call("_unit_center", actor), 1.0, false)
	var maximum: float = 0.0
	for name: String in parts:
		var sample: Dictionary = motion.walk_foot_state(snapshot["phase"], name, rig.layout, view, renderer.get("_front_walk_travel"))
		var position: Vector2 = rect.position + (rig.bones[name] as Bone2D).global_position * rect.size / Vector2(renderer.viewport.size)
		var previous: Dictionary = prior.get(name, {})
		if sample["contact"] and previous.get("contact", false) and sample["cycle_phase"] >= previous["phase"]:
			maximum = maxf(maximum, position.distance_to(previous["position"]))
		prior[name] = {"contact": sample["contact"], "phase": sample["cycle_phase"], "position": position}
	return maximum


func _fail(message: String) -> void:
	push_error("DRR13 ROUND1 MOTION FAIL " + _dragon + " " + message)
	quit(1)
