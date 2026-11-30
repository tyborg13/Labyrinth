extends "res://tools/fel35/review.gd"

const Throw = preload("res://scripts/displacement_throw.gd")
const Readback = preload("res://tools/fel31/pixel_parity.gd")
const REAR_TILE := Vector2i(4, 4)
const COVER_TILE := Vector2i(5, 5)
const THROW_FROM := Vector2i(3, 4)
const THROW_TO := Vector2i(5, 4)
const FLIGHT_SAMPLES := 24
const HELD_FRAMES := 120
const PROBE_CONTACT := 0.42
const POSE_GRID_STEP := 4
const POSE_GRID_RADIUS := 56
const LUNGE_SAMPLES := 16
const PADDING_SHIFT := 0.75
const PADDED_ACTOR := "enemy_3"

func _run() -> void:
	_setup()
	if not await _throw(): return
	if not await _lunge(): return
	if not await _dissolve(): return
	if not await _aim(): return
	if not await _atlas(): return
	quit()

func _rim(key: String = BACK) -> Dictionary:
	return manager.entries.get(key, {})

func _throw() -> bool:
	_fixture([_enemy(1, "crawler", REAR_TILE), _enemy(2, "warden", THROW_FROM)])
	await _frames(SETTLE)
	var flight: Array[Dictionary]
	flight.append({"actor_key": FRONT, "unit": _actor(FRONT), "from": THROW_FROM, "to": THROW_TO})
	var painted: bool = false
	for frame: int in range(1, FLIGHT_SAMPLES):
		var elapsed: float = Throw.LAUNCH_SECONDS + Throw.FLIGHT_SECONDS * float(frame) / FLIGHT_SAMPLES
		_submit(Throw.decorate(board, flight, elapsed, false))
		await _frames(1)
		var front: Vector3i = manager.body_order(FRONT)
		var rear: Vector3i = manager.body_order(BACK)
		var entry: Dictionary = _rim()
		if front.y >= rear.y or front.x <= rear.x or not entry.get("on", false): continue
		if not FRONT in entry.get("body_blockers", []): continue
		var body: CanvasItem = manager.team.bodies[FRONT]
		var rim: Sprite2D = entry["sprite"]
		var above: bool = _z(rim) == _z(body) and manager.get_index() > board._dynamic_render_layer.get_index()
		var dots: bool = not layer.tiles.is_empty() and _z(layer) == _z(rim) and layer.get_index() > manager.get_index()
		for upper: CanvasItem in [board._effects_telegraph_render_layer, board._effects_render_layer, board._hud_render_layer]:
			dots = dots and _z(upper) >= _z(layer) and upper.get_index() > layer.get_index()
		print("FEL35 R2_THROW blocker_order=paint rim_above_airborne=%s dots_above_rim=%s" % [str(above), str(dots)])
		painted = above and dots
		if not _save("r2-throw"): return false
		break
	return _require(painted, "throw missed an earlier-tile airborne blocker over the grounded Crawler")

func _z(item: CanvasItem) -> int:
	var z: int = item.z_index
	while item.z_as_relative and item.get_parent() is CanvasItem:
		item = item.get_parent()
		z += item.z_index
	return z

func _lunge() -> bool:
	_fixture([_enemy(1, "cinder_droplet", REAR_TILE), _enemy(2, "crawler", COVER_TILE)])
	state["player"]["pos"] = Vector2i(COVER_TILE.x, HERO_TILE.y)
	_submit()
	await _frames(SETTLE)
	var front: Dictionary = _actor(FRONT)
	var renderer: Node = board.unit_cutout_renderer(front)
	var facing := Vector2i(0, -1)
	var initial: Dictionary = _lunge_pose(renderer, 0.0, facing)
	var contact: Dictionary = _lunge_pose(renderer, PROBE_CONTACT, facing)
	var final: Dictionary = _lunge_pose(renderer, 0.99, facing)
	var center: Vector2 = board.world_position_for_unit_origin(_actor(BACK), REAR_TILE)
	var base: Dictionary = _cover_source(BACK)
	var resting: Dictionary = _cover_source(FRONT)
	var contact_center: Vector2 = Alpha.opaque_bounds(contact).get_center()
	var rest_center: Vector2 = Alpha.opaque_bounds(base).get_center()
	var scan_origin: Vector2 = center + contact_center - rest_center
	var found: bool = false
	var anchor: Vector2
	var peak: float = 0.0
	for y: int in range(-POSE_GRID_RADIUS, POSE_GRID_RADIUS + 1, POSE_GRID_STEP):
		if found: break
		for x: int in range(-POSE_GRID_RADIUS, POSE_GRID_RADIUS + 1, POSE_GRID_STEP):
			var trial: Vector2 = scan_origin + Vector2(x, y)
			var rect: Rect2 = base["rect"]
			rect.position += trial - center
			var target: Dictionary = base.merged({"rect": rect}, true)
			if _covered(target, initial) >= manager.UNIT_OFF or _covered(target, resting) >= manager.UNIT_OFF: continue
			var at_contact: float = _covered(target, contact)
			peak = maxf(peak, at_contact)
			if at_contact <= manager.UNIT_ON or _covered(target, final) >= manager.UNIT_OFF: continue
			anchor = trial
			found = true
			break
	if not _require(found, "Crawler lunge never crossed both thresholds. Peak %.3f. Masks %d/%d." %
			[peak, initial["mask"]["points"].size(), contact["mask"]["points"].size()]): return false
	var rise: bool = false
	var fall: bool = false
	for phase: float in _lunge_phases():
		_submit({"unit_world_positions": {BACK: anchor}, "unit_draw_tiles": {BACK: REAR_TILE, FRONT: COVER_TILE},
			"crawler_motion": {FRONT: _lunge_motion(phase, facing)}})
		await _frames(2)
		var on: bool = _rim().get("on", false)
		if not rise and on:
			rise = true
			if not _save("r2-lunge-on"): return false
		if rise and not on and phase < 1.0:
			fall = true
			if not _save("r2-lunge-off"): return false
			break
	print("FEL35 R2_LUNGE rise_on=%s fall_off=%s" % [str(rise), str(fall)])
	return _require(rise and fall, "live action failed to cross both rim thresholds")

func _lunge_phases() -> PackedFloat32Array:
	var phases := PackedFloat32Array()
	for frame: int in LUNGE_SAMPLES: phases.append(float(frame) / LUNGE_SAMPLES)
	phases.append(PROBE_CONTACT)
	phases.append(0.99)
	phases.sort()
	return phases

func _lunge_motion(phase: float, facing: Vector2i) -> Dictionary:
	return {"clip": "attack", "variant": "lunge", "phase": phase, "direction": facing, "contact": PROBE_CONTACT}

func _lunge_pose(renderer: Node, phase: float, facing: Vector2i) -> Dictionary:
	renderer.present(_lunge_motion(phase, facing), false, true)
	var front: Dictionary = _cover_source(FRONT)
	var draw: Dictionary = Sources.drawing(board, front)
	return manager.alpha_masks.action_source(front, draw, Sources.BodyAtlas.raster_stamp(draw))

func _cover_source(key: String) -> Dictionary:
	for source: Dictionary in manager.current_sources():
		if source.get("key", "") == key: return source
	return {}

func _covered(subject: Dictionary, blocker: Dictionary) -> float:
	var masks: Array[Dictionary]
	masks.append(blocker)
	return Alpha.coverage(subject, masks)

func _dissolve() -> bool:
	_fixture([_enemy(1, "crawler", REAR_TILE), _enemy(2, "chainbound_gaoler", COVER_TILE)])
	await _frames(SETTLE)
	var settled: Dictionary = state.duplicate(true)
	if not _require(_rim().get("on", false) and FRONT in _rim().get("body_blockers", []), "no initial Gaoler checker"): return false
	var before: int = _checker_pixels()
	if not _require(dry or before > 0, "initial Gaoler checker drew no pixels") or not _save("r2-dissolve-before"): return false
	var dying: Dictionary = _actor(FRONT).merged({"death_progress": 0.0})
	state = state.duplicate(true)
	state["enemies"].pop_back()
	_submit({"death_animation_units": [dying]})
	var start: int = -1
	var retired: int = -1
	for frame: int in SETTLE:
		await _frames(1)
		if start < 0 and is_instance_valid(board._enemy_shadow_dissolve_effects_by_key.get(FRONT)): start = frame
		if retired < 0 and FRONT not in _rim().get("body_blockers", []): retired = frame
		if start >= 0 and retired >= 0: break
	var after: int = _checker_pixels()
	var fading: bool = not _rim().get("on", true) and float(_rim().get("alpha", 0.0)) > 0.0
	if not _save("r2-dissolve-start"): return false
	print("FEL35 R2_DISSOLVE blocker_retired_at_frame=%d dissolve_start=%d checker_px_after=%d evidence=%s" %
		[retired, start, after, "shader-count" if dry else "readback"])
	if not _require(start >= 0 and start == retired and after == 0 and fading, "checker or coverage outlived dissolve start"): return false

	state = settled
	_submit()
	await _frames(SETTLE)
	dying = _actor(BACK).merged({"death_progress": 0.0})
	state = state.duplicate(true)
	state["enemies"].pop_front()
	_submit({"death_animation_units": [dying]})
	await _frames(1)
	var own_fade: bool = is_instance_valid(board._enemy_shadow_dissolve_effects_by_key.get(BACK)) and not _rim().get("on", true)
	await _frames(2)
	own_fade = own_fade and float(_rim().get("alpha", 0.0)) > 0.0 and float(_rim().get("alpha", 1.0)) < 1.0
	await _frames(SETTLE)
	return _require(own_fade and _rim().is_empty(), "dying subject did not use the rim fade time")

func _checker_pixels() -> int:
	var material: ShaderMaterial = _rim()["sprite"].material
	var count: int = material.get_shader_parameter("body_count")
	if dry: return 0 if count == 0 else -1
	var with_ink: Image = Readback._read(root)
	material.set_shader_parameter("body_count", 0)
	var without_ink: Image = Readback._read(root)
	material.set_shader_parameter("body_count", count)
	if with_ink == null or without_ink == null: return -1
	var a: PackedByteArray = with_ink.get_data()
	var b: PackedByteArray = without_ink.get_data()
	var pixels: int = 0
	for index: int in range(0, a.size(), 4):
		if a[index] != b[index] or a[index + 1] != b[index + 1] or a[index + 2] != b[index + 2] or a[index + 3] != b[index + 3]:
			pixels += 1
	return pixels

func _aim() -> bool:
	_fixture([_enemy(1, "crawler", REAR_TILE), _enemy(2, "chainbound_gaoler", COVER_TILE)])
	_submit({"reduced_motion": true})
	await _frames(SETTLE)
	var before: float = _blocker_alpha()
	if not _save("r2-aim-rest"): return false
	var focus: RefCounted = board.get("_aim_focus")
	focus.active = true
	focus.affected_tiles = {REAR_TILE: true}
	focus.changes += 1
	focus._update_canvases()
	await _frames(SETTLE)
	var front_opaque: bool = false
	for record: Dictionary in focus.canvases.values():
		if record.hud or record.unit.get("key", "") != FRONT: continue
		var canvas: Control = record.canvas
		front_opaque = front_opaque or (canvas.self_modulate.r < 1.0 and canvas.self_modulate.a == 1.0 and canvas.modulate.a == 1.0)
	var equal: bool = before == 1.0 and is_equal_approx(before, _blocker_alpha()) and front_opaque
	equal = equal and manager.supplied_alpha_multiplier(FRONT) < 1.0 and manager.supplied_alpha_multiplier(BACK) == 1.0
	print("FEL35 R2_AIM checker_alpha_equal=%s" % str(equal))
	var ok: bool = _require(equal, "aim dim changed the opaque front body's checker") and _save("r2-aim-active")
	focus.finish()
	return ok

func _blocker_alpha() -> float:
	var row: int = _rim().get("body_blockers", []).find(FRONT)
	if row < 0: return -1.0
	return _rim()["body_binding"][row * 12 + 8]

func _atlas() -> bool:
	_fixture([_enemy(1, "crawler", REAR_TILE), _enemy(2, "chainbound_gaoler", COVER_TILE)])
	var worst: int = 0
	for reduced: bool in [false, true]:
		_submit({"reduced_motion": reduced})
		await _frames(SETTLE)
		var atlas: SubViewport = manager._body_atlas
		var renderer: Node = board.unit_cutout_renderer(_actor(FRONT))
		renderer.set_process(false)
		if not _require(atlas.regions.has(FRONT) and FRONT in _rim().get("body_blockers", []), "no live body slot to measure"): return false
		var first: int = atlas.update_requests
		for frame: int in HELD_FRAMES:
			await _frames(1)
			# The dummy renderer does not emit frame_pre_draw.
			if dry: atlas._sample_live()
			if not _require(atlas.render_target_update_mode != SubViewport.UPDATE_ALWAYS, "atlas requested continuous updates"): return false
		worst = maxi(worst, atlas.update_requests - first)
		renderer.set_process(true)
	print("FEL35 R2_ATLAS held_pose_updates_per_120_frames=%d" % worst)
	return _require(worst <= 1, "atlas redrew a held pose") and await _padding()

func _padding() -> bool:
	var close_tile: Vector2i = COVER_TILE + Vector2i.RIGHT
	_fixture([_enemy(1, "crawler", REAR_TILE), _enemy(2, "chainbound_gaoler", COVER_TILE),
		_enemy(3, "crawler", close_tile)])
	await _frames(SETTLE)
	var target_draw: Dictionary = Sources.drawing(board, _cover_source(BACK))
	var other_draw: Dictionary = Sources.drawing(board, _cover_source(PADDED_ACTOR))
	var near: Dictionary = _actor(PADDED_ACTOR)
	var target_rect: Rect2 = target_draw["rect"]
	var other_rect: Rect2 = other_draw["rect"]
	var offset: Vector2 = target_rect.get_center() - other_rect.get_center() + Vector2.DOWN * target_rect.size.y * PADDING_SHIFT
	var anchor: Vector2 = board.world_position_for_unit_origin(near, close_tile) + offset
	_submit({"unit_world_positions": {PADDED_ACTOR: anchor}, "unit_draw_tiles": {PADDED_ACTOR: close_tile}})
	await _frames(2)
	other_draw = Sources.drawing(board, _cover_source(PADDED_ACTOR))
	var padded_overlap: bool = target_rect.intersects(other_draw["rect"])
	var binding: bool = PADDED_ACTOR in _rim().get("body_blockers", [])
	print("FEL35 R2_ATLAS_PADDING overlap=%s binding=%s" % [str(padded_overlap), str(binding)])
	return _require(padded_overlap and not binding and FRONT in _rim().get("body_blockers", []),
		"an intersecting transparent pad consumed a checker slot")
