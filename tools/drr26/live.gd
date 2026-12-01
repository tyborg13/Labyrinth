extends "../drr17/live.gd"
## Record production placements, facing transitions and one- and two-tile walks.

const Geometry = preload("res://tools/drr05/geometry.gd")
const Support = preload("res://scripts/vaeloryx_cutout/front_support.gd")
const StepDirections := {"rear_l": Vector2i.UP, "rear_r": Vector2i.LEFT}
const CycleTolerance := 0.001
const PAINTED_FEET: Array[String] = ["claw_fore_near", "claw_hind_near", "claw_hind_far"]
var _walk_done: bool

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dry = true
	_take = "drr27"
	var fixture_dir: String = _arg(args, "--fixture")
	var result: String = _arg(args, "--take-result")
	if fixture_dir.is_empty() or result.is_empty() or DisplayServer.get_name() != "headless":
		_fail("supply a fixture and receipt path to the headless probe")
		return
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	Progression.set_run_storage_path(fixture_dir.path_join("current_run.save"))
	Progression.set_storage_path(fixture_dir.path_join("progression.json"))
	_base = Progression.load_saved_run()
	_profile = Progression.load_data()
	Progression.set_run_storage_path("user://drr27-placement.save")
	Progression.set_storage_path("user://drr27-placement-profile.json")
	if _base.get("dragon_inspection", {}).get("id") != "vaeloryx" or not await _mount(_base.duplicate(true)):
		_fail("could not mount the verified encounter")
		return
	var board: Control = _scene.get("board_view")
	var state: Dictionary = _scene.get("_combat_state").duplicate(true)
	var receipt := {"fight": await _fight(board, state, false), "walk": {}, "turn": {}}
	if receipt["fight"].size() != VIEW_OFFSETS.size():
		_fail("incomplete fight geometry")
		return
	for view: String in StepDirections:
		_submit(board, state, _boss(state), "front_l")
		await _frame()
		var actor: Dictionary = _submit(board, state, _boss(state), view)
		await _frame()
		if not _facing_matches(board, actor, view):
			_fail("could not turn to " + view)
			return
		var renderer: Node = board.call("unit_cutout_renderer", actor)
		receipt["turn"][view] = [Geometry.bones(renderer.rigs["rear"], true)]
		for tiles: int in [1, 2]:
			var take: Dictionary = await _walk(board, state, view, tiles)
			if take.is_empty():
				_fail("incomplete walk %s %d" % [view, tiles])
				return
			receipt["walk"]["%s_%d" % [view, tiles]] = take
	var file := FileAccess.open(result, FileAccess.WRITE)
	if file == null:
		_fail("could not write placement receipt")
		return
	file.store_string(JSON.stringify(receipt, "", true, true))
	file.close()
	print("DRR27 LIVE receipt=" + result)
	quit()

func _walk(board: Control, initial: Dictionary, view: String, tiles: int) -> Dictionary:
	var state: Dictionary = initial.duplicate(true)
	var enemy: Dictionary = _boss(state)
	state["enemies"] = [enemy]
	state["umbra"]["stage"] = "clear"
	var direction: Vector2i = StepDirections[view]
	var origin: Vector2i = enemy["pos"]
	var path: Array[Vector2i]
	for index: int in range(tiles + 1):
		path.append(origin + direction * index)
		if not Combat.new()._enemy_can_occupy_anchor(state, enemy, path[index], {}):
			return {}
	# Keep the hero beside the route, clear of the swept footprint.
	state["player"]["pos"] = origin + (Vector2i(0, 2) if direction.x != 0 else Vector2i(2, 0))
	_scene.set("_combat_state", state)
	_scene.call("_render_board_state", state, {}, true)
	var actor_key := "enemy_%d" % enemy["id"]
	_walk_done = false
	_scene.set("_animation_lock", true)
	_play_walk(state, actor_key, path)
	var planted: Dictionary = {}
	var previous: float = -1.0
	var drift: float = 0.0
	var stance_samples: Dictionary = {}
	var poses: Array[Dictionary]
	var segment_ends: int = 0
	for frame: int in WAIT_FRAMES:
		await _frame()
		var motion: Dictionary = board.presentation.get("vaeloryx_motion", {}).get(actor_key, {})
		if motion.is_empty():
			if _walk_done:
				break
			continue
		var phase: float = motion["phase"]
		if phase == previous:
			continue
		if phase < previous:
			planted.clear()
		previous = phase
		var actor: Dictionary = board.call("_units_by_key", board.call("_visible_units")).get(actor_key, {})
		if actor.is_empty() or not _facing_matches(board, actor, view):
			return {}
		var renderer: Node = board.call("unit_cutout_renderer", actor)
		var transform: Transform2D = board.get_global_transform_with_canvas()
		# The submitted draw rectangle includes render-time pixel alignment.
		var draw: Rect2 = board.call("_unit_texture_draw_rect", actor, board.call("_unit_center", actor))
		var canvas_size := Vector2(renderer.get("viewport").size)
		var rig: Node2D = renderer.rigs[renderer.facing]
		poses.append(Geometry.bones(rig, true))
		for foot: String in PAINTED_FEET:
			var step: Dictionary = VaeloryxMotion.walk_foot_state(fposmod(phase, 1.0), foot, rig.layout, renderer.facing)
			if not step["contact"]:
				planted.erase(foot)
				continue
			var sole: Array = rig.layout["landmarks"]["sole_" + foot]
			var offset := Vector2(sole[0], sole[1]) - Support.point(rig.layout, foot)
			var canvas: Vector2 = (rig.bones[foot] as Bone2D).to_global(offset)
			var world: Vector2 = transform * (draw.position + canvas * draw.size / canvas_size)
			var stance_start: float = phase - float(step["cycle_phase"])
			if planted.has(foot) and absf(stance_start - float(planted[foot]["start"])) <= CycleTolerance:
				drift = maxf(drift, world.distance_to(planted[foot]["world"]))
				stance_samples[foot] = int(stance_samples.get(foot, 0)) + 1
			else:
				planted[foot] = {"start": stance_start, "world": world}
		var center: Vector2 = board.presentation.get("unit_world_positions", {}).get(actor_key, Vector2.INF)
		if segment_ends < tiles and center.distance_to(board.call("world_position_for_unit_origin", actor, path[segment_ends + 1])) < CycleTolerance:
			if absf(phase - roundf(phase)) > CycleTolerance:
				return {}
			segment_ends += 1
	_scene.set("_animation_lock", false)
	if not _walk_done or stance_samples.size() != PAINTED_FEET.size() or segment_ends != tiles:
		print("DRR27 WALK TRACE ", view, " ", tiles, " done=", _walk_done, " stance=", stance_samples, " ends=", segment_ends)
		return {}
	return {"drift": drift, "stance_samples": stance_samples, "whole_segments": segment_ends, "poses": poses}

func _play_walk(state: Dictionary, actor_key: String, path: Array[Vector2i]) -> void:
	await _scene.call("_animate_actor_along_path", state, actor_key, path, {})
	_walk_done = true

func _shadow(board: Control, unit: Dictionary, _baseline: bool) -> Dictionary:
	var rear: Node = board.call("_production_rear_renderer", unit)
	var texture: Texture2D = board.call("_unit_shadow_texture", unit, rear)
	var path: String = ShadowCache.source_path(texture)
	var center: Vector2 = board.call("_unit_center", unit)
	var draw: Rect2 = board.call("_unit_shadow_texture_rect", unit, center, texture, rear)
	var mirrored: bool = rear != null and bool(rear.get("mirrored"))
	var geometry: Array = board.call("_unit_shadow_draw_geometry", texture, draw, unit["type"], mirrored)
	var mesh: ArrayMesh = board.call("_unit_shadow_draw_mesh", texture, draw, unit["type"], geometry, true, mirrored)
	var prebuilt: Dictionary = board.get("_unit_shadow_precomputed_entries")
	var staged: Dictionary = prebuilt.get(path, {}).get("shadow_data", {})
	var data: Dictionary = board.call("_unit_shadow_data_for_texture", texture)
	return {
		"source": path, "rebuilt": not staged.is_empty() and is_same(data, staged),
		"fingerprint": (board.get("_unit_shadow_precomputed_source_sha256") as Dictionary).get(path, ""),
		"file_sha256": FileAccess.get_sha256(path),
		"mesh": var_to_str(mesh.surface_get_arrays(0)).sha256_text() if mesh != null else "",
	}
